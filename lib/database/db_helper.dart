import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/paket_model.dart';
import '../models/invoice_model.dart';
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
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE master_paket (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_paket TEXT,
        harga_dasar INTEGER,
        deskripsi TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE acara_invoice (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_pengantin TEXT,
        tanggal_acara TEXT,
        paket_id INTEGER,
        total_biaya INTEGER,
        nominal_dp INTEGER,
        sisa_tagihan INTEGER,
        status_pembayaran TEXT,
        FOREIGN KEY (paket_id) REFERENCES master_paket (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE buku_tamu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        acara_id INTEGER,
        nama_tamu TEXT,
        waktu_kehadiran TEXT,
        FOREIGN KEY (acara_id) REFERENCES acara_invoice (id)
      )
    ''');

    // Seed data master_paket
    await db.insert('master_paket', {
      'nama_paket': 'Paket Intimate',
      'harga_dasar': 15000000,
      'deskripsi': 'Cocok untuk 100 tamu undangan dengan dekorasi minimalis.'
    });
    await db.insert('master_paket', {
      'nama_paket': 'Paket Gold',
      'harga_dasar': 35000000,
      'deskripsi': 'Fasilitas lengkap untuk 300 tamu undangan, termasuk katering.'
    });
    await db.insert('master_paket', {
      'nama_paket': 'Paket Platinum',
      'harga_dasar': 75000000,
      'deskripsi': 'Paket mewah all-in untuk 500 tamu undangan.'
    });
  }

  // --- CRUD for master_paket ---
  Future<List<PaketModel>> getPaketList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('master_paket');
    return List.generate(maps.length, (i) {
      return PaketModel.fromMap(maps[i]);
    });
  }

  Future<PaketModel?> getPaketById(int id) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'master_paket',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return PaketModel.fromMap(maps.first);
    }
    return null;
  }

  // --- CRUD for acara_invoice ---
  Future<int> insertInvoice(InvoiceModel invoice) async {
    Database db = await instance.database;
    return await db.insert('acara_invoice', invoice.toMap());
  }

  Future<List<InvoiceModel>> getInvoiceList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('acara_invoice');
    return List.generate(maps.length, (i) {
      return InvoiceModel.fromMap(maps[i]);
    });
  }

  Future<InvoiceModel?> getInvoiceById(int id) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'acara_invoice',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return InvoiceModel.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateInvoice(InvoiceModel invoice) async {
    Database db = await instance.database;
    return await db.update(
      'acara_invoice',
      invoice.toMap(),
      where: 'id = ?',
      whereArgs: [invoice.id],
    );
  }

  Future<int> deleteInvoice(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'acara_invoice',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD for buku_tamu ---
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
    return List.generate(maps.length, (i) {
      return TamuModel.fromMap(maps[i]);
    });
  }

  Future<int> deleteTamu(int id) async {
    Database db = await instance.database;
    return await db.delete(
      'buku_tamu',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getTamuCount(int acaraId) async {
    Database db = await instance.database;
    var result = await db.rawQuery(
      'SELECT COUNT(*) FROM buku_tamu WHERE acara_id = ?',
      [acaraId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
