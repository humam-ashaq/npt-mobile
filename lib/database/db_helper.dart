import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/klien_model.dart';
import '../models/vendor_model.dart';
import '../models/item_model.dart';
import '../models/acara_model.dart';
import '../models/acara_detail_item_model.dart';
import '../models/termin_model.dart';
import '../models/tamu_model.dart';
import '../models/paket_model.dart';
import '../models/paket_detail_item_model.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._internal();
  static Database? _database;

  DbHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDb();
    return _database!;
  }

  Future<Database> initDb() async {
    String path = join(await getDatabasesPath(), 'wo_utility.db');
    return await openDatabase(
      path,
      version: 7, // Bump version for pengaturan_wo and waktu_acara

      onConfigure: _onConfigure,
      onCreate: _onCreateV2,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    // Enable foreign keys on every connection
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Destructive migration for dev
      await db.execute('DROP TABLE IF EXISTS buku_tamu');
      await db.execute('DROP TABLE IF EXISTS acara_invoice');
      await db.execute('DROP TABLE IF EXISTS master_paket');
      
      // Drop any potentially partially created tables from v2 just in case
      await db.execute('DROP TABLE IF EXISTS riwayat_termin');
      await db.execute('DROP TABLE IF EXISTS acara_detail_item');
      await db.execute('DROP TABLE IF EXISTS acara');
      await db.execute('DROP TABLE IF EXISTS master_item');
      await db.execute('DROP TABLE IF EXISTS master_vendor');
      await db.execute('DROP TABLE IF EXISTS master_klien');

      await _onCreateV2(db, newVersion);
      return; // Important: _onCreateV2 creates the latest schema, so skip subsequent incremental migrations.
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE master_paket (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_paket TEXT NOT NULL,
          harga_paket INTEGER NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE paket_detail_item (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          paket_id INTEGER NOT NULL,
          item_id INTEGER NOT NULL,
          FOREIGN KEY (paket_id) REFERENCES master_paket (id) ON DELETE CASCADE,
          FOREIGN KEY (item_id) REFERENCES master_item (id) ON DELETE RESTRICT,
          UNIQUE(paket_id, item_id)
        )
      ''');
    }
    if (oldVersion < 4) {
      try { await db.execute('ALTER TABLE master_klien ADD COLUMN alamat TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE acara ADD COLUMN tempat_acara TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE acara ADD COLUMN master_paket_id INTEGER'); } catch (_) {}
    }
    if (oldVersion < 5) {
      try { 
        await db.execute('ALTER TABLE master_item ADD COLUMN harga_collab INTEGER NOT NULL DEFAULT 0'); 
        await db.execute('ALTER TABLE master_item ADD COLUMN harga_publish INTEGER NOT NULL DEFAULT 0'); 
        await db.execute('UPDATE master_item SET harga_collab = harga_dasar, harga_publish = harga_dasar'); 
      } catch (_) {}
      try { 
        await db.execute('ALTER TABLE acara_detail_item ADD COLUMN harga_collab INTEGER NOT NULL DEFAULT 0'); 
        await db.execute('ALTER TABLE acara_detail_item ADD COLUMN harga_publish INTEGER NOT NULL DEFAULT 0'); 
        await db.execute('UPDATE acara_detail_item SET harga_collab = harga_deal, harga_publish = harga_deal'); 
      } catch (_) {}
      try { 
        await db.execute('ALTER TABLE acara ADD COLUMN margin_wo INTEGER'); 
        await db.execute('ALTER TABLE acara ADD COLUMN tipe_margin TEXT DEFAULT "nominal"'); 
      } catch (_) {}
    }
    if (oldVersion < 6) {
      // 1. Create Paket Vendor tables
      await db.execute('''
        CREATE TABLE master_paket_vendor (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          vendor_id INTEGER NOT NULL,
          nama_paket_vendor TEXT NOT NULL,
          harga_collab INTEGER NOT NULL DEFAULT 0,
          harga_publish INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (vendor_id) REFERENCES master_vendor (id) ON DELETE RESTRICT
        )
      ''');

      await db.execute('''
        CREATE TABLE paket_vendor_detail (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          paket_vendor_id INTEGER NOT NULL,
          item_id INTEGER NOT NULL,
          FOREIGN KEY (paket_vendor_id) REFERENCES master_paket_vendor (id) ON DELETE CASCADE,
          FOREIGN KEY (item_id) REFERENCES master_item (id) ON DELETE RESTRICT,
          UNIQUE(paket_vendor_id, item_id)
        )
      ''');

      // 2. Migrate acara_detail_item to remove UNIQUE constraint and make item_id nullable
      await db.execute('''
        CREATE TABLE acara_detail_item_v6 (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          acara_id INTEGER NOT NULL,
          item_id INTEGER,
          harga_deal INTEGER NOT NULL,
          harga_collab INTEGER NOT NULL DEFAULT 0,
          harga_publish INTEGER NOT NULL DEFAULT 0,
          paket_vendor_ref_id INTEGER,
          is_paket_parent INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (acara_id) REFERENCES acara (id) ON DELETE CASCADE
        )
      ''');
      
      // Copy old data
      await db.execute('''
        INSERT INTO acara_detail_item_v6 (id, acara_id, item_id, harga_deal, harga_collab, harga_publish)
        SELECT id, acara_id, item_id, harga_deal, harga_collab, harga_publish FROM acara_detail_item
      ''');
      
      // Drop old and rename
      await db.execute('DROP TABLE acara_detail_item');
      await db.execute('ALTER TABLE acara_detail_item_v6 RENAME TO acara_detail_item');
    }
    if (oldVersion < 7) {
      // 1. Create singleton WO Settings table
      await db.execute('''
        CREATE TABLE pengaturan_wo (
          id INTEGER PRIMARY KEY,
          bank_name TEXT,
          bank_account_number TEXT,
          bank_account_name TEXT,
          syarat_ketentuan TEXT
        )
      ''');
      await db.insert('pengaturan_wo', {
        'id': 1,
        'bank_name': '',
        'bank_account_number': '',
        'bank_account_name': '',
        'syarat_ketentuan': '',
      });

      // 2. Add waktu_acara to acara table
      try {
        await db.execute('ALTER TABLE acara ADD COLUMN waktu_acara TEXT');
      } catch (_) {}
    }
  }

  Future<void> _onCreateV2(Database db, int version) async {
    await db.execute('''
      CREATE TABLE master_klien (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_pria TEXT NOT NULL,
        nama_wanita TEXT NOT NULL,
        kontak TEXT NOT NULL,
        alamat TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE master_vendor (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_vendor TEXT NOT NULL,
        kategori TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE master_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vendor_id INTEGER NOT NULL,
        nama_item TEXT NOT NULL,
        harga_dasar INTEGER NOT NULL,
        harga_collab INTEGER NOT NULL,
        harga_publish INTEGER NOT NULL,
        FOREIGN KEY (vendor_id) REFERENCES master_vendor (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE acara (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        klien_id INTEGER NOT NULL,
        tanggal_acara TEXT NOT NULL,
        waktu_acara TEXT,
        tempat_acara TEXT,
        master_paket_id INTEGER,
        total_biaya INTEGER NOT NULL,
        status_lunas INTEGER NOT NULL,
        margin_wo INTEGER,
        tipe_margin TEXT DEFAULT 'nominal',
        FOREIGN KEY (klien_id) REFERENCES master_klien (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE acara_detail_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        acara_id INTEGER NOT NULL,
        item_id INTEGER,
        harga_deal INTEGER NOT NULL,
        harga_collab INTEGER NOT NULL DEFAULT 0,
        harga_publish INTEGER NOT NULL DEFAULT 0,
        paket_vendor_ref_id INTEGER,
        is_paket_parent INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (acara_id) REFERENCES acara (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE riwayat_termin (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        acara_id INTEGER NOT NULL,
        nominal INTEGER NOT NULL,
        tanggal_bayar TEXT NOT NULL,
        keterangan TEXT NOT NULL,
        FOREIGN KEY (acara_id) REFERENCES acara (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE buku_tamu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        acara_id INTEGER NOT NULL,
        nama_tamu TEXT NOT NULL,
        waktu_hadir TEXT,
        FOREIGN KEY (acara_id) REFERENCES acara (id) ON DELETE CASCADE
      )
    ''');

    // Seed Data
    // Klien
    await db.insert('master_klien', {
      'nama_pria': 'Romeo',
      'nama_wanita': 'Juliet',
      'kontak': '08123456789'
    });

    // Vendor
    int vendorCateringId = await db.insert('master_vendor', {
      'nama_vendor': 'Berkah Catering',
      'kategori': 'Catering'
    });
    int vendorDekorId = await db.insert('master_vendor', {
      'nama_vendor': 'Indah Dekorasi',
      'kategori': 'Dekorasi'
    });

    // Item
    await db.insert('master_item', {
      'vendor_id': vendorCateringId,
      'nama_item': 'Paket Buffet 500 Pax',
      'harga_dasar': 25000000,
      'harga_collab': 25000000,
      'harga_publish': 25000000
    });
    await db.insert('master_item', {
      'vendor_id': vendorDekorId,
      'nama_item': 'Dekorasi Pelaminan Adat Jawa',
      'harga_dasar': 15000000,
      'harga_collab': 15000000,
      'harga_publish': 15000000
    });

    // Create v3 tables for fresh install
    await db.execute('''
      CREATE TABLE master_paket (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_paket TEXT NOT NULL,
        harga_paket INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE paket_detail_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        paket_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        FOREIGN KEY (paket_id) REFERENCES master_paket (id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES master_item (id) ON DELETE RESTRICT,
        UNIQUE(paket_id, item_id)
      )
    ''');

    // Create v6 tables for fresh install
    await db.execute('''
      CREATE TABLE master_paket_vendor (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vendor_id INTEGER NOT NULL,
        nama_paket_vendor TEXT NOT NULL,
        harga_collab INTEGER NOT NULL DEFAULT 0,
        harga_publish INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (vendor_id) REFERENCES master_vendor (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE paket_vendor_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        paket_vendor_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        FOREIGN KEY (paket_vendor_id) REFERENCES master_paket_vendor (id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES master_item (id) ON DELETE RESTRICT,
        UNIQUE(paket_vendor_id, item_id)
      )
    ''');

    // Create v7 tables for fresh install
    await db.execute('''
      CREATE TABLE pengaturan_wo (
        id INTEGER PRIMARY KEY,
        bank_name TEXT,
        bank_account_number TEXT,
        bank_account_name TEXT,
        syarat_ketentuan TEXT
      )
    ''');
    await db.insert('pengaturan_wo', {
      'id': 1,
      'bank_name': '',
      'bank_account_number': '',
      'bank_account_name': '',
      'syarat_ketentuan': '',
    });
  }

  // --- CRUD master_klien ---
  Future<int> insertKlien(KlienModel klien) async {
    Database db = await instance.database;
    return await db.insert('master_klien', klien.toMap());
  }

  Future<List<KlienModel>> getKlienList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('master_klien');
    return List.generate(maps.length, (i) => KlienModel.fromMap(maps[i]));
  }

  Future<int> updateKlien(KlienModel klien) async {
    Database db = await instance.database;
    return await db.update('master_klien', klien.toMap(), where: 'id = ?', whereArgs: [klien.id]);
  }

  Future<int> deleteKlien(int id) async {
    Database db = await instance.database;
    return await db.delete('master_klien', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD master_vendor ---
  Future<int> insertVendor(VendorModel vendor) async {
    Database db = await instance.database;
    return await db.insert('master_vendor', vendor.toMap());
  }

  Future<List<VendorModel>> getVendorList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('master_vendor');
    return List.generate(maps.length, (i) => VendorModel.fromMap(maps[i]));
  }

  Future<int> updateVendor(VendorModel vendor) async {
    Database db = await instance.database;
    return await db.update('master_vendor', vendor.toMap(), where: 'id = ?', whereArgs: [vendor.id]);
  }

  Future<int> deleteVendor(int id) async {
    Database db = await instance.database;
    return await db.delete('master_vendor', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD master_paket ---
  Future<int> insertPaket(PaketModel paket) async {
    Database db = await instance.database;
    return await db.insert('master_paket', paket.toMap());
  }

  Future<List<PaketModel>> getPaketList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('master_paket');
    return List.generate(maps.length, (i) => PaketModel.fromMap(maps[i]));
  }

  Future<int> updatePaket(PaketModel paket) async {
    Database db = await instance.database;
    return await db.update('master_paket', paket.toMap(), where: 'id = ?', whereArgs: [paket.id]);
  }

  Future<int> deletePaket(int id) async {
    Database db = await instance.database;
    return await db.delete('master_paket', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD paket_detail_item ---
  Future<int> insertPaketDetailItem(PaketDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.insert('paket_detail_item', detail.toMap());
  }

  Future<List<PaketDetailItemModel>> getPaketDetailItems(int paketId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('paket_detail_item', where: 'paket_id = ?', whereArgs: [paketId]);
    return List.generate(maps.length, (i) => PaketDetailItemModel.fromMap(maps[i]));
  }

  Future<int> deletePaketDetailItem(int id) async {
    Database db = await instance.database;
    return await db.delete('paket_detail_item', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getPaketItemsJoined(int paketId) async {
    Database db = await instance.database;
    final String query = '''
      SELECT pdi.id as detail_id, pdi.item_id, i.nama_item, i.harga_dasar, i.harga_collab, i.harga_publish
      FROM paket_detail_item pdi
      JOIN master_item i ON pdi.item_id = i.id
      WHERE pdi.paket_id = ?
    ''';
    return await db.rawQuery(query, [paketId]);
  }

  // --- CRUD master_item ---
  Future<int> insertItem(ItemModel item) async {
    Database db = await instance.database;
    return await db.insert('master_item', item.toMap());
  }

  Future<ItemModel?> getItemById(int id) async {
    Database db = await instance.database;
    final maps = await db.query('master_item', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) return ItemModel.fromMap(maps.first);
    return null;
  }

  Future<List<ItemModel>> getItemList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('master_item');
    return List.generate(maps.length, (i) => ItemModel.fromMap(maps[i]));
  }
  
  Future<List<ItemModel>> getItemsByVendor(int vendorId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('master_item', where: 'vendor_id = ?', whereArgs: [vendorId]);
    return List.generate(maps.length, (i) => ItemModel.fromMap(maps[i]));
  }

  Future<int> updateItem(ItemModel item) async {
    Database db = await instance.database;
    return await db.update('master_item', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<int> deleteItem(int id) async {
    Database db = await instance.database;
    return await db.delete('master_item', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD acara ---
  Future<int> insertAcara(AcaraModel acara) async {
    Database db = await instance.database;
    return await db.insert('acara', acara.toMap());
  }

  Future<List<Map<String, dynamic>>> getAcaraListWithKlien() async {
    Database db = await instance.database;
    final String query = '''
      SELECT a.*, k.nama_pria, k.nama_wanita 
      FROM acara a 
      JOIN master_klien k ON a.klien_id = k.id
    ''';
    return await db.rawQuery(query);
  }
  
  Future<AcaraModel?> getAcaraById(int id) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('acara', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) return AcaraModel.fromMap(maps.first);
    return null;
  }

  Future<int> updateAcara(AcaraModel acara) async {
    Database db = await instance.database;
    return await db.update('acara', acara.toMap(), where: 'id = ?', whereArgs: [acara.id]);
  }

  Future<int> deleteAcara(int id) async {
    Database db = await instance.database;
    return await db.delete('acara', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD acara_detail_item ---
  Future<int> insertAcaraDetailItem(AcaraDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.insert('acara_detail_item', detail.toMap());
  }

  Future<List<AcaraDetailItemModel>> getAcaraDetailItems(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('acara_detail_item', where: 'acara_id = ?', whereArgs: [acaraId]);
    return List.generate(maps.length, (i) => AcaraDetailItemModel.fromMap(maps[i]));
  }

  Future<int> deleteAcaraDetailItem(int id) async {
    Database db = await instance.database;
    return await db.delete('acara_detail_item', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateAcaraDetailItem(AcaraDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.update('acara_detail_item', detail.toMap(), where: 'id = ?', whereArgs: [detail.id]);
  }

  // --- CRUD riwayat_termin ---
  Future<int> insertTermin(TerminModel termin) async {
    Database db = await instance.database;
    return await db.insert('riwayat_termin', termin.toMap());
  }

  Future<List<TerminModel>> getTerminList(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('riwayat_termin', where: 'acara_id = ?', whereArgs: [acaraId]);
    return List.generate(maps.length, (i) => TerminModel.fromMap(maps[i]));
  }
  
  Future<int> getTotalDibayar(int acaraId) async {
    Database db = await instance.database;
    var result = await db.rawQuery('SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = ?', [acaraId]);
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> deleteTermin(int id) async {
    Database db = await instance.database;
    return await db.delete('riwayat_termin', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD buku_tamu ---
  Future<int> insertTamu(TamuModel tamu) async {
    Database db = await instance.database;
    return await db.insert('buku_tamu', tamu.toMap());
  }

  Future<List<TamuModel>> getTamuByAcaraId(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('buku_tamu', where: 'acara_id = ?', whereArgs: [acaraId]);
    return List.generate(maps.length, (i) => TamuModel.fromMap(maps[i]));
  }
  
  Future<List<TamuModel>> searchTamu(int acaraId, String query) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'buku_tamu', 
      where: 'acara_id = ? AND nama_tamu LIKE ?', 
      whereArgs: [acaraId, '%$query%']
    );
    return List.generate(maps.length, (i) => TamuModel.fromMap(maps[i]));
  }

  Future<int> updateTamu(TamuModel tamu) async {
    Database db = await instance.database;
    return await db.update('buku_tamu', tamu.toMap(), where: 'id = ?', whereArgs: [tamu.id]);
  }

  Future<int> deleteTamu(int id) async {
    Database db = await instance.database;
    return await db.delete('buku_tamu', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD master_paket_vendor ---
  Future<int> insertPaketVendor(Map<String, dynamic> paket) async {
    Database db = await instance.database;
    return await db.insert('master_paket_vendor', paket);
  }

  Future<List<Map<String, dynamic>>> getPaketVendorList() async {
    Database db = await instance.database;
    return await db.query('master_paket_vendor');
  }

  Future<List<Map<String, dynamic>>> getPaketVendorsByVendor(int vendorId) async {
    Database db = await instance.database;
    return await db.query('master_paket_vendor', where: 'vendor_id = ?', whereArgs: [vendorId]);
  }

  Future<int> updatePaketVendor(Map<String, dynamic> paket) async {
    Database db = await instance.database;
    return await db.update('master_paket_vendor', paket, where: 'id = ?', whereArgs: [paket['id']]);
  }

  Future<int> deletePaketVendor(int id) async {
    Database db = await instance.database;
    return await db.delete('master_paket_vendor', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD paket_vendor_detail ---
  Future<int> insertPaketVendorDetail(Map<String, dynamic> detail) async {
    Database db = await instance.database;
    return await db.insert('paket_vendor_detail', detail);
  }

  Future<List<Map<String, dynamic>>> getPaketVendorDetails(int paketVendorId) async {
    Database db = await instance.database;
    return await db.query('paket_vendor_detail', where: 'paket_vendor_id = ?', whereArgs: [paketVendorId]);
  }

  Future<List<Map<String, dynamic>>> getPaketVendorItemsJoined(int paketVendorId) async {
    Database db = await instance.database;
    final String query = '''
      SELECT pvd.id as detail_id, pvd.item_id, i.nama_item, i.harga_dasar, i.harga_collab, i.harga_publish, i.vendor_id
      FROM paket_vendor_detail pvd
      JOIN master_item i ON pvd.item_id = i.id
      WHERE pvd.paket_vendor_id = ?
    ''';
    return await db.rawQuery(query, [paketVendorId]);
  }

  Future<int> deletePaketVendorDetail(int id) async {
    Database db = await instance.database;
    return await db.delete('paket_vendor_detail', where: 'id = ?', whereArgs: [id]);
  }

  // --- CRUD pengaturan_wo ---
  Future<Map<String, dynamic>?> getPengaturanWo() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('pengaturan_wo', where: 'id = ?', whereArgs: [1]);
    if (maps.isNotEmpty) return maps.first;
    return null;
  }

  Future<int> updatePengaturanWo(Map<String, dynamic> data) async {
    Database db = await instance.database;
    return await db.update('pengaturan_wo', data, where: 'id = ?', whereArgs: [1]);
  }
}
