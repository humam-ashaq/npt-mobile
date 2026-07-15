import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/klien_model.dart';
import '../models/vendor_model.dart';
import '../models/item_model.dart';
import '../models/acara_model.dart';
import '../models/acara_detail_item_model.dart';
import '../models/termin_model.dart';
import '../models/tamu_model.dart';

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
      version: 2, // Bump version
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
    }
  }

  Future<void> _onCreateV2(Database db, int version) async {
    await db.execute('''
      CREATE TABLE master_klien (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_pria TEXT NOT NULL,
        nama_wanita TEXT NOT NULL,
        kontak TEXT NOT NULL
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
        FOREIGN KEY (vendor_id) REFERENCES master_vendor (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE acara (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        klien_id INTEGER NOT NULL,
        tanggal_acara TEXT NOT NULL,
        total_biaya INTEGER NOT NULL,
        status_lunas INTEGER NOT NULL,
        FOREIGN KEY (klien_id) REFERENCES master_klien (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE acara_detail_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        acara_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        harga_deal INTEGER NOT NULL,
        FOREIGN KEY (acara_id) REFERENCES acara (id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES master_item (id) ON DELETE RESTRICT,
        UNIQUE(acara_id, item_id)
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
      'harga_dasar': 25000000
    });
    await db.insert('master_item', {
      'vendor_id': vendorDekorId,
      'nama_item': 'Dekorasi Pelaminan Adat Jawa',
      'harga_dasar': 15000000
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

  // --- CRUD master_item ---
  Future<int> insertItem(ItemModel item) async {
    Database db = await instance.database;
    return await db.insert('master_item', item.toMap());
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
}
