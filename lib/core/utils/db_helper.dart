import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/klien_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_detail_item_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/termin_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/tamu_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_detail_item_model.dart';

class UnifiedDraftItem {
  final int? existingItemId;
  final String itemName;
  final int kuantitas;
  final String? satuan;

  const UnifiedDraftItem({
    this.existingItemId,
    required this.itemName,
    this.kuantitas = 1,
    this.satuan,
  });
}

class UnifiedServiceDraft {
  final int? existingVendorId;
  final String kategori;
  final String? customVendorName;
  final String displayVendorName;
  final int? existingPaketVendorId;
  final String? customPaketName;
  final String displayPaketName;
  final int hargaCollab;
  final int hargaPublish;
  final int kuantitas;
  final String? satuan;
  final String? catatanItem;
  final List<UnifiedDraftItem> draftItems;

  const UnifiedServiceDraft({
    this.existingVendorId,
    required this.kategori,
    this.customVendorName,
    required this.displayVendorName,
    this.existingPaketVendorId,
    this.customPaketName,
    required this.displayPaketName,
    required this.hargaCollab,
    required this.hargaPublish,
    this.kuantitas = 1,
    this.satuan,
    this.catatanItem,
    this.draftItems = const [],
  });

  bool get isCustomPaket => existingPaketVendorId == null;
  int get subtotalCollab => hargaCollab * kuantitas;
  int get subtotalPublish => hargaPublish * kuantitas;
}

class DuplicatePaketVendorInAcaraException implements Exception {
  final int paketVendorId;
  const DuplicatePaketVendorInAcaraException(this.paketVendorId);

  @override
  String toString() =>
      'DuplicatePaketVendorInAcaraException(paketVendorId: $paketVendorId)';
}

class DuplicatePaketWoNameException implements Exception {
  final String namaPaket;
  const DuplicatePaketWoNameException(this.namaPaket);

  @override
  String toString() => 'DuplicatePaketWoNameException(namaPaket: $namaPaket)';
}

class DbHelper {
  static final DbHelper instance = DbHelper._internal();
  static Database? _database;

  DbHelper._internal();

  Future<Database> initInMemoryForTest() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    _database = await openDatabase(
      inMemoryDatabasePath,
      version: 15,
      onConfigure: _onConfigure,
      onCreate: _onCreateV2,
    );
    return _database!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDb();
    return _database!;
  }

  Future<Database> initDb() async {
    String path = join(await getDatabasesPath(), 'wo_utility.db');
    return await openDatabase(
      path,
      version: 15,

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
      try {
        await db.execute('ALTER TABLE master_klien ADD COLUMN alamat TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE acara ADD COLUMN tempat_acara TEXT');
      } catch (_) {}
      try {
        await db.execute(
          'ALTER TABLE acara ADD COLUMN master_paket_id INTEGER',
        );
      } catch (_) {}
    }
    if (oldVersion < 5) {
      try {
        await db.execute(
          'ALTER TABLE master_item ADD COLUMN harga_collab INTEGER NOT NULL DEFAULT 0',
        );
        await db.execute(
          'ALTER TABLE master_item ADD COLUMN harga_publish INTEGER NOT NULL DEFAULT 0',
        );
        await db.execute(
          'UPDATE master_item SET harga_collab = harga_dasar, harga_publish = harga_dasar',
        );
      } catch (_) {}
      try {
        await db.execute(
          'ALTER TABLE acara_detail_item ADD COLUMN harga_collab INTEGER NOT NULL DEFAULT 0',
        );
        await db.execute(
          'ALTER TABLE acara_detail_item ADD COLUMN harga_publish INTEGER NOT NULL DEFAULT 0',
        );
        await db.execute(
          'UPDATE acara_detail_item SET harga_collab = harga_deal, harga_publish = harga_deal',
        );
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE acara ADD COLUMN margin_wo INTEGER');
        await db.execute(
          'ALTER TABLE acara ADD COLUMN tipe_margin TEXT DEFAULT "nominal"',
        );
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
      await db.execute(
        'ALTER TABLE acara_detail_item_v6 RENAME TO acara_detail_item',
      );
    }
    if (oldVersion < 9) {
      try {
        await db.execute(
          'ALTER TABLE pengaturan_wo ADD COLUMN kalimat_terimakasih TEXT DEFAULT "Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal."',
        );
      } catch (_) {}
    }
    if (oldVersion < 10) {
      try {
        await db.execute(
          'ALTER TABLE acara_detail_item ADD COLUMN kuantitas INTEGER NOT NULL DEFAULT 1',
        );
        await db.execute(
          'ALTER TABLE acara_detail_item ADD COLUMN satuan TEXT',
        );
        await db.execute(
          'ALTER TABLE acara_detail_item ADD COLUMN catatan_item TEXT',
        );
      } catch (_) {}
    }
    if (oldVersion < 11) {
      try {
        await db.execute(
          'ALTER TABLE paket_vendor_detail ADD COLUMN kuantitas INTEGER NOT NULL DEFAULT 1',
        );
        await db.execute(
          'ALTER TABLE paket_vendor_detail ADD COLUMN satuan TEXT',
        );
      } catch (_) {}
    }
    if (oldVersion < 12) {
      try {
        await db.execute(
          'ALTER TABLE pengaturan_wo ADD COLUMN nama_diskon TEXT DEFAULT "Diskon Spesial"',
        );
      } catch (_) {}
    }
    if (oldVersion < 13) {
      await db.execute('''
        CREATE TABLE usher_acara (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_klien TEXT NOT NULL,
          tanggal TEXT NOT NULL,
          tempat TEXT NOT NULL,
          status_pdf INTEGER NOT NULL DEFAULT 0,
          use_photo INTEGER NOT NULL DEFAULT 1
        )
      ''');

      await db.execute('''
        CREATE TABLE usher_tamu (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          id_acara INTEGER NOT NULL,
          nama TEXT NOT NULL,
          rombongan INTEGER NOT NULL DEFAULT 1,
          foto_path TEXT,
          is_hadir INTEGER NOT NULL DEFAULT 0,
          waktu_kehadiran TEXT,
          guest_category TEXT NOT NULL DEFAULT 'Reguler',
          FOREIGN KEY (id_acara) REFERENCES usher_acara (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 14) {
      try {
        await db.execute(
          'ALTER TABLE usher_tamu ADD COLUMN guest_category TEXT NOT NULL DEFAULT "Reguler"',
        );
      } catch (_) {}
    }
    if (oldVersion < 15) {
      try {
        await db.execute(
          'ALTER TABLE usher_acara ADD COLUMN use_photo INTEGER NOT NULL DEFAULT 1',
        );
      } catch (_) {}
    }
    if (oldVersion < 8) {
      await db.execute('''
        CREATE TABLE paket_detail_paket_vendor (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          paket_id INTEGER NOT NULL,
          paket_vendor_id INTEGER NOT NULL,
          FOREIGN KEY (paket_id) REFERENCES master_paket (id) ON DELETE CASCADE,
          FOREIGN KEY (paket_vendor_id) REFERENCES master_paket_vendor (id) ON DELETE RESTRICT,
          UNIQUE(paket_id, paket_vendor_id)
        )
      ''');
    }
    if (oldVersion < 7) {
      // 1. Create singleton WO Settings table
      await db.execute('''
        CREATE TABLE pengaturan_wo (
          id INTEGER PRIMARY KEY,
          bank_name TEXT,
          bank_account_number TEXT,
          bank_account_name TEXT,
          syarat_ketentuan TEXT,
          nama_diskon TEXT DEFAULT "Diskon Spesial"
        )
      ''');
      await db.insert('pengaturan_wo', {
        'id': 1,
        'bank_name': '',
        'bank_account_number': '',
        'bank_account_name': '',
        'syarat_ketentuan': '',
        'nama_diskon': 'Diskon Spesial',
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
        kuantitas INTEGER NOT NULL DEFAULT 1,
        satuan TEXT,
        catatan_item TEXT,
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

    await db.execute('''
      CREATE TABLE usher_acara (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_klien TEXT NOT NULL,
        tanggal TEXT NOT NULL,
        tempat TEXT NOT NULL,
        status_pdf INTEGER NOT NULL DEFAULT 0,
        use_photo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE usher_tamu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_acara INTEGER NOT NULL,
        nama TEXT NOT NULL,
        rombongan INTEGER NOT NULL DEFAULT 1,
        foto_path TEXT,
        is_hadir INTEGER NOT NULL DEFAULT 0,
        waktu_kehadiran TEXT,
        guest_category TEXT NOT NULL DEFAULT 'Reguler',
        FOREIGN KEY (id_acara) REFERENCES usher_acara (id) ON DELETE CASCADE
      )
    ''');

    // Seed Data
    // Klien
    await db.insert('master_klien', {
      'nama_pria': 'Romeo',
      'nama_wanita': 'Juliet',
      'kontak': '08123456789',
    });

    // Vendor
    int vendorCateringId = await db.insert('master_vendor', {
      'nama_vendor': 'Berkah Catering',
      'kategori': 'Catering',
    });
    int vendorDekorId = await db.insert('master_vendor', {
      'nama_vendor': 'Indah Dekorasi',
      'kategori': 'Dekorasi',
    });

    // Item
    await db.insert('master_item', {
      'vendor_id': vendorCateringId,
      'nama_item': 'Paket Buffet 500 Pax',
      'harga_dasar': 25000000,
      'harga_collab': 25000000,
      'harga_publish': 25000000,
    });
    await db.insert('master_item', {
      'vendor_id': vendorDekorId,
      'nama_item': 'Dekorasi Pelaminan Adat Jawa',
      'harga_dasar': 15000000,
      'harga_collab': 15000000,
      'harga_publish': 15000000,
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

    await db.execute('''
      CREATE TABLE paket_detail_paket_vendor (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        paket_id INTEGER NOT NULL,
        paket_vendor_id INTEGER NOT NULL,
        FOREIGN KEY (paket_id) REFERENCES master_paket (id) ON DELETE CASCADE,
        FOREIGN KEY (paket_vendor_id) REFERENCES master_paket_vendor (id) ON DELETE RESTRICT,
        UNIQUE(paket_id, paket_vendor_id)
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
        kuantitas INTEGER NOT NULL DEFAULT 1,
        satuan TEXT,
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
        syarat_ketentuan TEXT,
        kalimat_terimakasih TEXT DEFAULT "Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.",
        nama_diskon TEXT DEFAULT "Diskon Spesial"
      )
    ''');
    await db.insert('pengaturan_wo', {
      'id': 1,
      'bank_name': '',
      'bank_account_number': '',
      'bank_account_name': '',
      'syarat_ketentuan': '',
      'kalimat_terimakasih':
          'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
      'nama_diskon': 'Diskon Spesial',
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
    return await db.update(
      'master_klien',
      klien.toMap(),
      where: 'id = ?',
      whereArgs: [klien.id],
    );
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
    return await db.update(
      'master_vendor',
      vendor.toMap(),
      where: 'id = ?',
      whereArgs: [vendor.id],
    );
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
    return await db.update(
      'master_paket',
      paket.toMap(),
      where: 'id = ?',
      whereArgs: [paket.id],
    );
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
    final List<Map<String, dynamic>> maps = await db.query(
      'paket_detail_item',
      where: 'paket_id = ?',
      whereArgs: [paketId],
    );
    return List.generate(
      maps.length,
      (i) => PaketDetailItemModel.fromMap(maps[i]),
    );
  }

  Future<int> deletePaketDetailItem(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'paket_detail_item',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getPaketItemsJoined(int paketId) async {
    Database db = await instance.database;
    final query = '''
      SELECT 
        d.id as detail_id, 
        d.item_id, 
        i.nama_item, 
        i.harga_collab, 
        i.harga_publish,
        v.nama_vendor as vendor_name
      FROM paket_detail_item d
      JOIN master_item i ON d.item_id = i.id
      JOIN master_vendor v ON i.vendor_id = v.id
      WHERE d.paket_id = ?
    ''';
    return await db.rawQuery(query, [paketId]);
  }

  // --- CRUD paket_detail_paket_vendor ---
  Future<int> insertPaketDetailPaketVendor(Map<String, dynamic> detail) async {
    Database db = await instance.database;
    return await db.insert('paket_detail_paket_vendor', detail);
  }

  Future<int> deletePaketDetailPaketVendor(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'paket_detail_paket_vendor',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getPaketVendorJoined(int paketId) async {
    Database db = await instance.database;
    final query = '''
      SELECT 
        d.id as detail_id, 
        d.paket_vendor_id, 
        pv.nama_paket_vendor, 
        pv.harga_collab, 
        pv.harga_publish,
        v.nama_vendor as vendor_name,
        v.kategori as vendor_kategori
      FROM paket_detail_paket_vendor d
      JOIN master_paket_vendor pv ON d.paket_vendor_id = pv.id
      JOIN master_vendor v ON pv.vendor_id = v.id
      WHERE d.paket_id = ?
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
    final maps = await db.query(
      'master_item',
      where: 'id = ?',
      whereArgs: [id],
    );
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
    final List<Map<String, dynamic>> maps = await db.query(
      'master_item',
      where: 'vendor_id = ?',
      whereArgs: [vendorId],
    );
    return List.generate(maps.length, (i) => ItemModel.fromMap(maps[i]));
  }

  Future<int> updateItem(ItemModel item) async {
    Database db = await instance.database;
    return await db.update(
      'master_item',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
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
      SELECT a.*, k.nama_pria, k.nama_wanita,
        COALESCE((SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = a.id), 0) AS total_dibayar
      FROM acara a 
      JOIN master_klien k ON a.klien_id = k.id
    ''';
    return await db.rawQuery(query);
  }

  Future<AcaraModel?> getAcaraById(int id) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'acara',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) return AcaraModel.fromMap(maps.first);
    return null;
  }

  Future<int> updateAcara(AcaraModel acara) async {
    Database db = await instance.database;
    return await db.update(
      'acara',
      acara.toMap(),
      where: 'id = ?',
      whereArgs: [acara.id],
    );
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
    final List<Map<String, dynamic>> maps = await db.query(
      'acara_detail_item',
      where: 'acara_id = ?',
      whereArgs: [acaraId],
    );
    return List.generate(
      maps.length,
      (i) => AcaraDetailItemModel.fromMap(maps[i]),
    );
  }

  Future<int> deleteAcaraDetailItem(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'acara_detail_item',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateAcaraDetailItem(AcaraDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.update(
      'acara_detail_item',
      detail.toMap(),
      where: 'id = ?',
      whereArgs: [detail.id],
    );
  }

  Future<int> updateAcaraChildItemTransaction({
    required AcaraDetailItemModel existingDetail,
    required int vendorId,
    required String newItemName,
    required int kuantitas,
    String? satuan,
    String? catatanItem,
  }) async {
    final trimmedName = newItemName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama item tidak boleh kosong');
    }
    if (kuantitas <= 0) {
      throw ArgumentError('Kuantitas harus lebih dari 0');
    }

    final Database db = await instance.database;
    return await db.transaction<int>((txn) async {
      final existingItems = await txn.rawQuery(
        'SELECT id FROM master_item WHERE vendor_id = ? AND LOWER(TRIM(nama_item)) = ? LIMIT 1',
        [vendorId, trimmedName.toLowerCase()],
      );
      final int resolvedItemId;
      if (existingItems.isNotEmpty) {
        resolvedItemId = existingItems.first['id'] as int;
      } else {
        resolvedItemId = await txn.insert('master_item', {
          'vendor_id': vendorId,
          'nama_item': trimmedName,
          'harga_dasar': 0,
          'harga_collab': 0,
          'harga_publish': 0,
        });
      }

      final cleanSatuan = satuan?.trim().isNotEmpty == true
          ? satuan!.trim()
          : null;
      final cleanCatatan = catatanItem?.trim().isNotEmpty == true
          ? catatanItem!.trim()
          : null;

      await txn.update(
        'acara_detail_item',
        {
          'item_id': resolvedItemId,
          'harga_deal': 0,
          'harga_collab': 0,
          'harga_publish': 0,
          'paket_vendor_ref_id': existingDetail.paketVendorRefId,
          'is_paket_parent': 0,
          'kuantitas': kuantitas,
          'satuan': cleanSatuan,
          'catatan_item': cleanCatatan,
        },
        where: 'id = ?',
        whereArgs: [existingDetail.id],
      );

      return resolvedItemId;
    });
  }

  Future<
    ({
      int paketVendorId,
      List<({int itemId, int kuantitas, String? satuan})> childEntries,
    })
  >
  _resolveAndSaveMasterServiceInTxn(
    Transaction txn, {
    int? existingVendorId,
    required String kategori,
    String? customVendorName,
    int? existingPaketVendorId,
    String? customPaketName,
    required int hargaCollab,
    required int hargaPublish,
    List<UnifiedDraftItem> draftItems = const [],
  }) async {
    // 1. Normalize category against canonical static & existing DB categories
    const staticCats = [
      'MUA',
      'FG/VG',
      'Entertainment',
      'Decoration',
      'Catering',
      'Tent',
      'Effect',
    ];
    final trimmedKategori = kategori.trim();
    if (trimmedKategori.isEmpty) {
      throw ArgumentError('Kategori vendor tidak boleh kosong');
    }

    String resolvedKategori = trimmedKategori;
    final staticMatch = staticCats.where(
      (c) => c.toLowerCase() == trimmedKategori.toLowerCase(),
    );
    if (staticMatch.isNotEmpty) {
      resolvedKategori = staticMatch.first;
    } else {
      final existingCatRows = await txn.rawQuery(
        'SELECT kategori FROM master_vendor WHERE LOWER(TRIM(kategori)) = ? LIMIT 1',
        [trimmedKategori.toLowerCase()],
      );
      if (existingCatRows.isNotEmpty) {
        final dbCat = (existingCatRows.first['kategori'] as String?)?.trim();
        if (dbCat != null && dbCat.isNotEmpty) {
          resolvedKategori = dbCat;
        }
      }
    }

    // 2. Resolve or auto-save Vendor (case-insensitive dedup on (nama_vendor, kategori))
    late final int vendorId;
    if (existingVendorId != null) {
      vendorId = existingVendorId;
    } else {
      final trimmedVendor = (customVendorName ?? '').trim();
      if (trimmedVendor.isEmpty) {
        throw ArgumentError('Nama vendor tidak boleh kosong');
      }
      final existingVendorRows = await txn.rawQuery(
        'SELECT id FROM master_vendor WHERE LOWER(TRIM(nama_vendor)) = ? AND LOWER(TRIM(kategori)) = ? LIMIT 1',
        [trimmedVendor.toLowerCase(), resolvedKategori.toLowerCase()],
      );
      if (existingVendorRows.isNotEmpty) {
        vendorId = existingVendorRows.first['id'] as int;
      } else {
        vendorId = await txn.insert('master_vendor', {
          'nama_vendor': trimmedVendor,
          'kategori': resolvedKategori,
        });
      }
    }

    Future<int> resolveOrCreateZeroPriceItem(String rawItemName) async {
      final trimmedItem = rawItemName.trim();
      final existingItems = await txn.rawQuery(
        'SELECT id FROM master_item WHERE vendor_id = ? AND LOWER(TRIM(nama_item)) = ? LIMIT 1',
        [vendorId, trimmedItem.toLowerCase()],
      );
      if (existingItems.isNotEmpty) {
        return existingItems.first['id'] as int;
      }
      return await txn.insert('master_item', {
        'vendor_id': vendorId,
        'nama_item': trimmedItem,
        'harga_dasar': 0,
        'harga_collab': 0,
        'harga_publish': 0,
      });
    }

    // 3. Resolve or auto-save PaketVendor + child items
    late final int paketVendorId;
    final childEntries = <({int itemId, int kuantitas, String? satuan})>[];

    if (existingPaketVendorId != null) {
      paketVendorId = existingPaketVendorId;

      // Existing Paket: NEVER mutate master_paket_vendor or paket_vendor_detail.
      for (final draft in draftItems) {
        if (draft.existingItemId != null) {
          childEntries.add((
            itemId: draft.existingItemId!,
            kuantitas: draft.kuantitas,
            satuan: draft.satuan?.trim().isNotEmpty == true
                ? draft.satuan!.trim()
                : null,
          ));
        } else if (draft.itemName.trim().isNotEmpty) {
          final extraItemId = await resolveOrCreateZeroPriceItem(
            draft.itemName,
          );
          childEntries.add((
            itemId: extraItemId,
            kuantitas: draft.kuantitas,
            satuan: draft.satuan?.trim().isNotEmpty == true
                ? draft.satuan!.trim()
                : null,
          ));
        }
      }
    } else {
      final trimmedPaket = (customPaketName ?? '').trim();
      if (trimmedPaket.isEmpty) {
        throw ArgumentError('Nama paket tidak boleh kosong');
      }

      paketVendorId = await txn.insert('master_paket_vendor', {
        'vendor_id': vendorId,
        'nama_paket_vendor': trimmedPaket,
        'harga_collab': hargaCollab,
        'harga_publish': hargaPublish,
      });

      final seenItemIds = <int>{};
      for (final draft in draftItems) {
        if (draft.existingItemId == null && draft.itemName.trim().isEmpty) {
          continue;
        }
        final resolvedItemId =
            draft.existingItemId ??
            await resolveOrCreateZeroPriceItem(draft.itemName);

        final cleanSatuan = draft.satuan?.trim().isNotEmpty == true
            ? draft.satuan!.trim()
            : null;

        if (seenItemIds.add(resolvedItemId)) {
          await txn.insert('paket_vendor_detail', {
            'paket_vendor_id': paketVendorId,
            'item_id': resolvedItemId,
            'kuantitas': draft.kuantitas,
            'satuan': cleanSatuan,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);

          childEntries.add((
            itemId: resolvedItemId,
            kuantitas: draft.kuantitas,
            satuan: cleanSatuan,
          ));
        }
      }
    }

    return (paketVendorId: paketVendorId, childEntries: childEntries);
  }

  Future<void> _insertServiceToAcaraInTxn(
    Transaction txn, {
    required int acaraId,
    required int paketVendorId,
    required int hargaCollab,
    required int hargaPublish,
    int kuantitas = 1,
    String? satuan,
    String? catatanItem,
    required List<({int itemId, int kuantitas, String? satuan})> childEntries,
  }) async {
    final cleanParentSatuan = satuan?.trim().isNotEmpty == true
        ? satuan!.trim()
        : null;
    final cleanCatatan = catatanItem?.trim().isNotEmpty == true
        ? catatanItem!.trim()
        : null;

    await txn.insert('acara_detail_item', {
      'acara_id': acaraId,
      'item_id': null,
      'harga_deal': hargaPublish,
      'harga_collab': hargaCollab,
      'harga_publish': hargaPublish,
      'paket_vendor_ref_id': paketVendorId,
      'is_paket_parent': 1,
      'kuantitas': kuantitas,
      'satuan': cleanParentSatuan,
      'catatan_item': cleanCatatan,
    });

    for (final child in childEntries) {
      await txn.insert('acara_detail_item', {
        'acara_id': acaraId,
        'item_id': child.itemId,
        'harga_deal': 0,
        'harga_collab': 0,
        'harga_publish': 0,
        'paket_vendor_ref_id': paketVendorId,
        'is_paket_parent': 0,
        'kuantitas': child.kuantitas,
        'satuan': child.satuan,
        'catatan_item': null,
      });
    }
  }

  Future<int> saveUnifiedServiceTransaction({
    required int acaraId,
    int? existingVendorId,
    required String kategori,
    String? customVendorName,
    int? existingPaketVendorId,
    String? customPaketName,
    required int hargaCollab,
    required int hargaPublish,
    int kuantitas = 1,
    String? satuan,
    String? catatanItem,
    List<UnifiedDraftItem> draftItems = const [],
  }) async {
    final Database db = await instance.database;

    return await db.transaction<int>((txn) async {
      if (existingPaketVendorId != null) {
        final duplicateRows = await txn.query(
          'acara_detail_item',
          columns: ['id'],
          where: 'acara_id = ? AND paket_vendor_ref_id = ?',
          whereArgs: [acaraId, existingPaketVendorId],
          limit: 1,
        );
        if (duplicateRows.isNotEmpty) {
          throw DuplicatePaketVendorInAcaraException(existingPaketVendorId);
        }
      }

      final resolved = await _resolveAndSaveMasterServiceInTxn(
        txn,
        existingVendorId: existingVendorId,
        kategori: kategori,
        customVendorName: customVendorName,
        existingPaketVendorId: existingPaketVendorId,
        customPaketName: customPaketName,
        hargaCollab: hargaCollab,
        hargaPublish: hargaPublish,
        draftItems: draftItems,
      );

      await _insertServiceToAcaraInTxn(
        txn,
        acaraId: acaraId,
        paketVendorId: resolved.paketVendorId,
        hargaCollab: hargaCollab,
        hargaPublish: hargaPublish,
        kuantitas: kuantitas,
        satuan: satuan,
        catatanItem: catatanItem,
        childEntries: resolved.childEntries,
      );

      return resolved.paketVendorId;
    });
  }

  Future<({int paketWoId, int appliedCount, int skippedCount})>
  createCustomPaketWoAndApplyTransaction({
    required int acaraId,
    required String namaPaketWo,
    required List<UnifiedServiceDraft> drafts,
  }) async {
    final trimmedNama = namaPaketWo.trim();
    if (trimmedNama.isEmpty) {
      throw ArgumentError('Nama Paket WO tidak boleh kosong');
    }
    if (drafts.isEmpty) {
      throw ArgumentError('Minimal tambahkan 1 Paket Vendor ke dalam Paket WO');
    }

    final Database db = await instance.database;

    return await db.transaction((txn) async {
      final existingPakets = await txn.rawQuery(
        'SELECT id FROM master_paket WHERE LOWER(TRIM(nama_paket)) = ? LIMIT 1',
        [trimmedNama.toLowerCase()],
      );
      if (existingPakets.isNotEmpty) {
        throw DuplicatePaketWoNameException(trimmedNama);
      }

      final int hargaPaketWo = drafts.fold(
        0,
        (sum, d) => sum + (d.hargaPublish * d.kuantitas),
      );

      final int paketWoId = await txn.insert('master_paket', {
        'nama_paket': trimmedNama,
        'harga_paket': hargaPaketWo,
      });

      final existingAcaraRows = await txn.query(
        'acara_detail_item',
        columns: ['paket_vendor_ref_id'],
        where: 'acara_id = ? AND paket_vendor_ref_id IS NOT NULL',
        whereArgs: [acaraId],
      );
      final existingEventPvIds = existingAcaraRows
          .map((r) => r['paket_vendor_ref_id'] as int)
          .toSet();

      final linkedPvIds = <int>{};
      int appliedCount = 0;
      int skippedCount = 0;

      for (final draft in drafts) {
        final resolved = await _resolveAndSaveMasterServiceInTxn(
          txn,
          existingVendorId: draft.existingVendorId,
          kategori: draft.kategori,
          customVendorName: draft.customVendorName,
          existingPaketVendorId: draft.existingPaketVendorId,
          customPaketName: draft.customPaketName,
          hargaCollab: draft.hargaCollab,
          hargaPublish: draft.hargaPublish,
          draftItems: draft.draftItems,
        );

        if (linkedPvIds.add(resolved.paketVendorId)) {
          await txn.insert('paket_detail_paket_vendor', {
            'paket_id': paketWoId,
            'paket_vendor_id': resolved.paketVendorId,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }

        if (existingEventPvIds.contains(resolved.paketVendorId)) {
          skippedCount++;
        } else {
          existingEventPvIds.add(resolved.paketVendorId);
          await _insertServiceToAcaraInTxn(
            txn,
            acaraId: acaraId,
            paketVendorId: resolved.paketVendorId,
            hargaCollab: draft.hargaCollab,
            hargaPublish: draft.hargaPublish,
            kuantitas: draft.kuantitas,
            satuan: draft.satuan,
            catatanItem: draft.catatanItem,
            childEntries: resolved.childEntries,
          );
          appliedCount++;
        }
      }

      return (
        paketWoId: paketWoId,
        appliedCount: appliedCount,
        skippedCount: skippedCount,
      );
    });
  }

  Future<({int addedCount, int skippedCount})> explodePaketWoToAcaraTransaction({
    required int acaraId,
    required int paketId,
  }) async {
    final Database db = await instance.database;

    return await db.transaction((txn) async {
      final currentAcaraRows = await txn.query(
        'acara_detail_item',
        columns: ['item_id', 'paket_vendor_ref_id'],
        where: 'acara_id = ?',
        whereArgs: [acaraId],
      );

      final existingPvIds = <int>{};
      final existingStandaloneItemIds = <int>{};
      for (final row in currentAcaraRows) {
        final pvRef = row['paket_vendor_ref_id'] as int?;
        final itemId = row['item_id'] as int?;
        if (pvRef != null) {
          existingPvIds.add(pvRef);
        } else if (itemId != null) {
          existingStandaloneItemIds.add(itemId);
        }
      }

      int addedCount = 0;
      int skippedCount = 0;

      // 1. Explode paket_detail_paket_vendor
      final pvRows = await txn.rawQuery(
        '''
        SELECT pv.id, pv.harga_collab, pv.harga_publish
        FROM paket_detail_paket_vendor d
        JOIN master_paket_vendor pv ON d.paket_vendor_id = pv.id
        WHERE d.paket_id = ?
        ''',
        [paketId],
      );

      for (final pv in pvRows) {
        final pvId = pv['id'] as int;
        if (existingPvIds.contains(pvId)) {
          skippedCount++;
          continue;
        }
        existingPvIds.add(pvId);

        final detailRows = await txn.query(
          'paket_vendor_detail',
          where: 'paket_vendor_id = ?',
          whereArgs: [pvId],
        );
        final childEntries = detailRows
            .map(
              (d) => (
                itemId: d['item_id'] as int,
                kuantitas: (d['kuantitas'] as int?) ?? 1,
                satuan: d['satuan'] as String?,
              ),
            )
            .toList();

        await _insertServiceToAcaraInTxn(
          txn,
          acaraId: acaraId,
          paketVendorId: pvId,
          hargaCollab: (pv['harga_collab'] as int?) ?? 0,
          hargaPublish: (pv['harga_publish'] as int?) ?? 0,
          kuantitas: 1,
          satuan: null,
          catatanItem: null,
          childEntries: childEntries,
        );
        addedCount++;
      }

      // 2. Explode legacy paket_detail_item
      final legacyItemRows = await txn.rawQuery(
        '''
        SELECT i.id, i.harga_collab, i.harga_publish
        FROM paket_detail_item d
        JOIN master_item i ON d.item_id = i.id
        WHERE d.paket_id = ?
        ''',
        [paketId],
      );

      for (final itemRow in legacyItemRows) {
        final itemId = itemRow['id'] as int;
        if (existingStandaloneItemIds.contains(itemId)) {
          skippedCount++;
          continue;
        }
        existingStandaloneItemIds.add(itemId);

        final int hCollab = (itemRow['harga_collab'] as int?) ?? 0;
        final int hPublish = (itemRow['harga_publish'] as int?) ?? 0;

        await txn.insert('acara_detail_item', {
          'acara_id': acaraId,
          'item_id': itemId,
          'harga_deal': hPublish,
          'harga_collab': hCollab,
          'harga_publish': hPublish,
          'paket_vendor_ref_id': null,
          'is_paket_parent': 0,
          'kuantitas': 1,
          'satuan': null,
          'catatan_item': null,
        });
        addedCount++;
      }

      return (addedCount: addedCount, skippedCount: skippedCount);
    });
  }

  // --- CRUD riwayat_termin ---
  Future<int> insertTermin(TerminModel termin) async {
    Database db = await instance.database;
    return await db.insert('riwayat_termin', termin.toMap());
  }

  Future<List<TerminModel>> getTerminList(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'riwayat_termin',
      where: 'acara_id = ?',
      whereArgs: [acaraId],
    );
    return List.generate(maps.length, (i) => TerminModel.fromMap(maps[i]));
  }

  Future<int> getTotalDibayar(int acaraId) async {
    Database db = await instance.database;
    var result = await db.rawQuery(
      'SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = ?',
      [acaraId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> updateTermin(TerminModel termin) async {
    Database db = await instance.database;
    return await db.update(
      'riwayat_termin',
      {
        'nominal': termin.nominal,
        'tanggal_bayar': termin.tanggalBayar.toIso8601String(),
        'keterangan': termin.keterangan,
      },
      where: 'id = ?',
      whereArgs: [termin.id],
    );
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
    final List<Map<String, dynamic>> maps = await db.query(
      'buku_tamu',
      where: 'acara_id = ?',
      whereArgs: [acaraId],
    );
    return List.generate(maps.length, (i) => TamuModel.fromMap(maps[i]));
  }

  Future<List<TamuModel>> searchTamu(int acaraId, String query) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'buku_tamu',
      where: 'acara_id = ? AND nama_tamu LIKE ?',
      whereArgs: [acaraId, '%$query%'],
    );
    return List.generate(maps.length, (i) => TamuModel.fromMap(maps[i]));
  }

  Future<int> updateTamu(TamuModel tamu) async {
    Database db = await instance.database;
    return await db.update(
      'buku_tamu',
      tamu.toMap(),
      where: 'id = ?',
      whereArgs: [tamu.id],
    );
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

  Future<List<Map<String, dynamic>>> getPaketVendorsByVendor(
    int vendorId,
  ) async {
    Database db = await instance.database;
    return await db.query(
      'master_paket_vendor',
      where: 'vendor_id = ?',
      whereArgs: [vendorId],
    );
  }

  Future<int> updatePaketVendor(Map<String, dynamic> paket) async {
    Database db = await instance.database;
    return await db.update(
      'master_paket_vendor',
      paket,
      where: 'id = ?',
      whereArgs: [paket['id']],
    );
  }

  Future<int> deletePaketVendor(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'master_paket_vendor',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD paket_vendor_detail ---
  Future<int> insertPaketVendorDetail(Map<String, dynamic> detail) async {
    Database db = await instance.database;
    return await db.insert('paket_vendor_detail', detail);
  }

  Future<List<Map<String, dynamic>>> getPaketVendorDetails(
    int paketVendorId,
  ) async {
    Database db = await instance.database;
    return await db.query(
      'paket_vendor_detail',
      where: 'paket_vendor_id = ?',
      whereArgs: [paketVendorId],
    );
  }

  Future<List<Map<String, dynamic>>> getPaketVendorItemsJoined(
    int paketVendorId,
  ) async {
    Database db = await instance.database;
    final String query = '''
      SELECT pvd.id as detail_id, pvd.item_id, pvd.kuantitas, pvd.satuan, i.nama_item, i.harga_dasar, i.harga_collab, i.harga_publish, i.vendor_id
      FROM paket_vendor_detail pvd
      JOIN master_item i ON pvd.item_id = i.id
      WHERE pvd.paket_vendor_id = ?
    ''';
    return await db.rawQuery(query, [paketVendorId]);
  }

  Future<int> deletePaketVendorDetail(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'paket_vendor_detail',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updatePaketVendorDetail(
    int id,
    int kuantitas,
    String? satuan,
  ) async {
    Database db = await instance.database;
    return await db.update(
      'paket_vendor_detail',
      {'kuantitas': kuantitas, 'satuan': satuan},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD pengaturan_wo ---
  Future<Map<String, dynamic>?> getPengaturanWo() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'pengaturan_wo',
      where: 'id = ?',
      whereArgs: [1],
    );
    if (maps.isNotEmpty) return maps.first;
    return null;
  }

  Future<int> updatePengaturanWo(Map<String, dynamic> data) async {
    Database db = await instance.database;
    return await db.update(
      'pengaturan_wo',
      data,
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // --- SEEDER ---
  Future<void> seedDummyData() async {
    Database db = await instance.database;

    await db.transaction((txn) async {
      // 1. Vendors
      int vCatering = await txn.insert('master_vendor', {
        'nama_vendor': 'Berkah Catering Tegal',
        'kategori': 'Catering',
      });
      int vMua = await txn.insert('master_vendor', {
        'nama_vendor': 'Sanggar Rias Ayu',
        'kategori': 'MUA',
      });
      int vDekor = await txn.insert('master_vendor', {
        'nama_vendor': 'Indah Decoration',
        'kategori': 'Dekorasi',
      });
      int vDokter = await txn.insert('master_vendor', {
        'nama_vendor': 'Lens Studio',
        'kategori': 'Dokumentasi',
      });
      int vEntertain = await txn.insert('master_vendor', {
        'nama_vendor': 'Harmony Entertainment',
        'kategori': 'Entertainment',
      });

      // 2. Items
      int iCatering1 = await txn.insert('master_item', {
        'vendor_id': vCatering,
        'nama_item': 'Paket Buffet 500 Pax',
        'harga_dasar': 22000000,
        'harga_collab': 22000000,
        'harga_publish': 27500000,
      });
      int iCatering2 = await txn.insert('master_item', {
        'vendor_id': vCatering,
        'nama_item': 'Paket Pondohan 300 Pax',
        'harga_dasar': 15000000,
        'harga_collab': 15000000,
        'harga_publish': 18000000,
      });
      int iMua1 = await txn.insert('master_item', {
        'vendor_id': vMua,
        'nama_item': 'Rias Pengantin Adat Jawa',
        'harga_dasar': 5000000,
        'harga_collab': 5000000,
        'harga_publish': 7500000,
      });
      int iMua2 = await txn.insert('master_item', {
        'vendor_id': vMua,
        'nama_item': 'Rias Pengantin Modern',
        'harga_dasar': 4000000,
        'harga_collab': 4000000,
        'harga_publish': 6000000,
      });
      int iDekor1 = await txn.insert('master_item', {
        'vendor_id': vDekor,
        'nama_item': 'Dekorasi Pelaminan Gold',
        'harga_dasar': 12000000,
        'harga_collab': 12000000,
        'harga_publish': 16000000,
      });
      int iDekor2 = await txn.insert('master_item', {
        'vendor_id': vDekor,
        'nama_item': 'Dekorasi Tenda & Kursi',
        'harga_dasar': 8000000,
        'harga_collab': 8000000,
        'harga_publish': 10000000,
      });
      int iDokter1 = await txn.insert('master_item', {
        'vendor_id': vDokter,
        'nama_item': 'Foto + Video Full Day',
        'harga_dasar': 7000000,
        'harga_collab': 7000000,
        'harga_publish': 9500000,
      });
      int iEntertain1 = await txn.insert('master_item', {
        'vendor_id': vEntertain,
        'nama_item': 'Sound System + MC',
        'harga_dasar': 5000000,
        'harga_collab': 5000000,
        'harga_publish': 7000000,
      });

      // 3. Klien
      int k1 = await txn.insert('master_klien', {
        'nama_pria': 'Ade Firmansyah',
        'nama_wanita': 'Maulidya Zahra',
        'kontak': '081234567890',
        'alamat': 'Jl. Kapten Sudibyo No. 12, Tegal',
      });
      int k2 = await txn.insert('master_klien', {
        'nama_pria': 'Rizky Pratama',
        'nama_wanita': 'Siti Nurhaliza',
        'kontak': '085298765432',
        'alamat': 'Jl. Gajah Mada No. 45, Slawi',
      });
      int k3 = await txn.insert('master_klien', {
        'nama_pria': 'Budi Santoso',
        'nama_wanita': 'Sita Ramadhani',
        'kontak': '087712345678',
        'alamat': 'Jl. Ahmad Yani No. 78, Brebes',
      });

      // 4. Acara
      int a1 = await txn.insert('acara', {
        'klien_id': k1,
        'tanggal_acara': '2026-09-20',
        'waktu_acara': '07.00-14.00 WIB',
        'tempat_acara': 'Gedung Serbaguna Tegal',
        'total_biaya': 0,
        'status_lunas': 0,
        'margin_wo': 10,
        'tipe_margin': 'persentase',
      });
      int a2 = await txn.insert('acara', {
        'klien_id': k2,
        'tanggal_acara': '2026-10-15',
        'waktu_acara': '10.00-17.00 WIB',
        'tempat_acara': 'Pendopo Kabupaten Slawi',
        'total_biaya': 0,
        'status_lunas': 0,
        'margin_wo': 5000000,
        'tipe_margin': 'nominal',
      });
      int a3 = await txn.insert('acara', {
        'klien_id': k3,
        'tanggal_acara': '2026-11-08',
        'waktu_acara': '15.00-21.00 WIB',
        'tempat_acara': 'Hotel Grand Dian Brebes',
        'total_biaya': 0,
        'status_lunas': 0,
        'margin_wo': 15,
        'tipe_margin': 'persentase',
      });

      // 5. Acara Detail Items
      // Acara 1
      await txn.insert('acara_detail_item', {
        'acara_id': a1,
        'item_id': iCatering1,
        'harga_deal': 27500000,
        'harga_collab': 22000000,
        'harga_publish': 27500000,
      });
      await txn.insert('acara_detail_item', {
        'acara_id': a1,
        'item_id': iMua1,
        'harga_deal': 7500000,
        'harga_collab': 5000000,
        'harga_publish': 7500000,
      });
      await txn.insert('acara_detail_item', {
        'acara_id': a1,
        'item_id': iDekor1,
        'harga_deal': 16000000,
        'harga_collab': 12000000,
        'harga_publish': 16000000,
      });
      await txn.insert('acara_detail_item', {
        'acara_id': a1,
        'item_id': iDokter1,
        'harga_deal': 9500000,
        'harga_collab': 7000000,
        'harga_publish': 9500000,
      });

      // Acara 2
      await txn.insert('acara_detail_item', {
        'acara_id': a2,
        'item_id': iCatering2,
        'harga_deal': 18000000,
        'harga_collab': 15000000,
        'harga_publish': 18000000,
      });
      await txn.insert('acara_detail_item', {
        'acara_id': a2,
        'item_id': iMua2,
        'harga_deal': 6000000,
        'harga_collab': 4000000,
        'harga_publish': 6000000,
      });
      await txn.insert('acara_detail_item', {
        'acara_id': a2,
        'item_id': iDekor2,
        'harga_deal': 10000000,
        'harga_collab': 8000000,
        'harga_publish': 10000000,
      });

      // Acara 3
      await txn.insert('acara_detail_item', {
        'acara_id': a3,
        'item_id': iCatering1,
        'harga_deal': 27500000,
        'harga_collab': 22000000,
        'harga_publish': 27500000,
        'kuantitas': 1,
      });
      await txn.insert('acara_detail_item', {
        'acara_id': a3,
        'item_id': iEntertain1,
        'harga_deal': 7000000,
        'harga_collab': 5000000,
        'harga_publish': 7000000,
        'kuantitas': 1,
      });

      // 6. Termin
      // Acara 1
      await txn.insert('riwayat_termin', {
        'acara_id': a1,
        'nominal': 10000000,
        'tanggal_bayar': '2026-08-01T10:00:00.000',
        'keterangan': 'DP Awal',
      });
      // Acara 2
      await txn.insert('riwayat_termin', {
        'acara_id': a2,
        'nominal': 15000000,
        'tanggal_bayar': '2026-08-10T11:00:00.000',
        'keterangan': 'DP Awal',
      });
      await txn.insert('riwayat_termin', {
        'acara_id': a2,
        'nominal': 5000000,
        'tanggal_bayar': '2026-09-05T12:00:00.000',
        'keterangan': 'Termin 2',
      });

      // 7. Pengaturan WO
      final List<Map<String, dynamic>> maps = await txn.query(
        'pengaturan_wo',
        where: 'id = ?',
        whereArgs: [1],
      );
      if (maps.isNotEmpty) {
        if (maps.first['bank_name'] == null ||
            (maps.first['bank_name'] as String).isEmpty) {
          await txn.update(
            'pengaturan_wo',
            {
              'bank_name': 'Bank BRI',
              'bank_account_number': '179201013908500',
              'bank_account_name': 'AQILATUN ZULFA',
              'syarat_ketentuan':
                  '1. DP minimal 30% dari total biaya.\n2. Pelunasan paling lambat H-7 sebelum hari H.\n3. Pembatalan sepihak akan dikenakan potongan 50% dari DP.',
            },
            where: 'id = ?',
            whereArgs: [1],
          );
        }
      }
    });
  }
  // --- CRUD usher_acara ---
  Future<int> insertUsherAcara(UsherAcaraModel acara) async {
    Database db = await instance.database;
    return await db.insert('usher_acara', acara.toMap());
  }

  Future<List<UsherAcaraModel>> getUsherAcaraList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('usher_acara');
    return List.generate(maps.length, (i) => UsherAcaraModel.fromMap(maps[i]));
  }

  Future<UsherAcaraModel?> getUsherAcaraById(int id) async {
    Database db = await instance.database;
    final maps = await db.query(
      'usher_acara',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) return UsherAcaraModel.fromMap(maps.first);
    return null;
  }

  Future<int> updateUsherAcara(UsherAcaraModel acara) async {
    Database db = await instance.database;
    return await db.update(
      'usher_acara',
      acara.toMap(),
      where: 'id = ?',
      whereArgs: [acara.id],
    );
  }

  Future<int> deleteUsherAcara(int id) async {
    Database db = await instance.database;
    return await db.delete('usher_acara', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateStatusPdf(int idAcara) async {
    Database db = await instance.database;
    await db.update(
      'usher_acara',
      {'status_pdf': 1},
      where: 'id = ?',
      whereArgs: [idAcara],
    );
  }

  // --- CRUD usher_tamu ---
  Future<int> insertUsherTamu(UsherTamuModel tamu) async {
    Database db = await instance.database;
    return await db.insert('usher_tamu', tamu.toMap());
  }

  Future<List<UsherTamuModel>> getUsherTamuByAcaraId(int idAcara) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usher_tamu',
      where: 'id_acara = ?',
      whereArgs: [idAcara],
    );
    return List.generate(maps.length, (i) => UsherTamuModel.fromMap(maps[i]));
  }

  Future<List<UsherTamuModel>> searchUsherTamu(int idAcara, String query) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usher_tamu',
      where: 'id_acara = ? AND nama LIKE ?',
      whereArgs: [idAcara, '%$query%'],
    );
    return List.generate(maps.length, (i) => UsherTamuModel.fromMap(maps[i]));
  }

  Future<int> updateUsherTamu(UsherTamuModel tamu) async {
    Database db = await instance.database;
    return await db.update(
      'usher_tamu',
      tamu.toMap(),
      where: 'id = ?',
      whereArgs: [tamu.id],
    );
  }

  Future<int> deleteUsherTamu(int id) async {
    Database db = await instance.database;
    return await db.delete('usher_tamu', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> batchInsertUsherTamu(List<UsherTamuModel> tamuList) async {
    Database db = await instance.database;
    await db.transaction((txn) async {
      for (var tamu in tamuList) {
        await txn.insert('usher_tamu', tamu.toMap());
      }
    });
  }

  Future<int> deleteSemuaTamuByAcara(int idAcara) async {
    Database db = await instance.database;
    return await db.delete('usher_tamu', where: 'id_acara = ?', whereArgs: [idAcara]);
  }

  Future<int> updateUsherTamuFoto(int id, String fotoPath) async {
    Database db = await instance.database;
    return await db.update(
      'usher_tamu',
      {'foto_path': fotoPath},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
