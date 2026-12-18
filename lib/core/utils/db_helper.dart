import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:npt_mobile/core/sync/sync_mapper.dart';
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
import 'package:npt_mobile/core/utils/sync_meta.dart';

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

  static const List<String> _syncedTablesTopological = [
    // Tier 0
    'pengaturan_wo',
    'master_klien',
    'master_vendor',
    'master_paket',
    'usher_acara',
    // Tier 1
    'master_item',
    'master_paket_vendor',
    'acara',
    // Tier 2
    'paket_vendor_detail',
    'paket_detail_item',
    'paket_detail_paket_vendor',
    'acara_detail_item',
    'riwayat_termin',
    'buku_tamu',
    'usher_tamu',
  ];

  DbHelper._internal();

  bool _suppressSyncSchedule = false;
  bool get isSyncScheduleSuppressed => _suppressSyncSchedule;
  void Function()? onLocalDataChanged;

  void _notifyLocalMutation() {
    if (!_suppressSyncSchedule && _database != null) {
      onLocalDataChanged?.call();
    }
  }

  Future<Database> initInMemoryForTest() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    _database = await openDatabase(
      inMemoryDatabasePath,
      version: 16,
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
    if (_database != null) return _database!;
    String path = join(await getDatabasesPath(), 'wo_utility.db');
    _database = await openDatabase(
      path,
      version: 16,

      onConfigure: _onConfigure,
      onCreate: _onCreateV2,
      onUpgrade: _onUpgrade,
    );
    return _database!;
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

    // Placed strictly at the end of _onUpgrade so every legacy table creation
    // above has completed before adding Shadow UUID columns & backfilling.
    if (oldVersion < 16) {
      await _migrateToV16(db);
    }
  }

  Future<void> _ensureSyncIndexes(DatabaseExecutor exec) async {
    for (final table in _syncedTablesTopological) {
      await exec.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_${table}_uuid ON $table(uuid)',
      );
      await exec.execute(
        'CREATE INDEX IF NOT EXISTS idx_${table}_unsynced ON $table(is_synced)',
      );
      await exec.execute(
        'CREATE INDEX IF NOT EXISTS idx_${table}_deleted_at ON $table(deleted_at)',
      );
    }
  }

  Future<void> _backfillStandardTableInTxn(
    Transaction txn,
    String table,
    String now,
  ) async {
    final rows = await txn.rawQuery(
      "SELECT id, uuid, updated_at FROM $table WHERE uuid IS NULL OR TRIM(uuid) = '' OR updated_at IS NULL OR TRIM(updated_at) = ''",
    );
    for (final row in rows) {
      final existingUuid = (row['uuid'] as String?)?.trim() ?? '';
      final existingUpdatedAt = (row['updated_at'] as String?)?.trim() ?? '';
      await txn.update(
        table,
        {
          'uuid': existingUuid.isNotEmpty ? existingUuid : newUuidV4(),
          'updated_at': existingUpdatedAt.isNotEmpty ? existingUpdatedAt : now,
          'deleted_at': null,
          'is_synced': 0,
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  Future<void> _backfillJunctionTableInTxn(
    Transaction txn, {
    required String table,
    required String parentTable,
    required String parentFk,
    required String childTable,
    required String childFk,
    required String now,
  }) async {
    final rows = await txn.rawQuery('''
      SELECT j.id, j.uuid, j.updated_at,
             p.uuid AS parent_uuid,
             c.uuid AS child_uuid
      FROM $table j
      LEFT JOIN $parentTable p ON j.$parentFk = p.id
      LEFT JOIN $childTable c ON j.$childFk = c.id
      ORDER BY j.id ASC
    ''');

    final seenUuids = <String>{};
    for (final row in rows) {
      final int rowId = row['id'] as int;
      final String existingUuid = (row['uuid'] as String?)?.trim() ?? '';
      final String existingUpdatedAt =
          (row['updated_at'] as String?)?.trim() ?? '';
      final String parentUuid = (row['parent_uuid'] as String?)?.trim() ?? '';
      final String childUuid = (row['child_uuid'] as String?)?.trim() ?? '';

      final String candidateUuid =
          (parentUuid.isNotEmpty && childUuid.isNotEmpty)
          ? junctionUuid(parentUuid, childUuid)
          : (existingUuid.isNotEmpty ? existingUuid : newUuidV4());

      if (!seenUuids.add(candidateUuid)) {
        // Safely remove duplicate legacy junction pair so unique uuid index never fails
        await txn.delete(table, where: 'id = ?', whereArgs: [rowId]);
        continue;
      }

      if (existingUuid != candidateUuid || existingUpdatedAt.isEmpty) {
        await txn.update(
          table,
          {
            'uuid': candidateUuid,
            'updated_at': existingUpdatedAt.isNotEmpty
                ? existingUpdatedAt
                : now,
            'deleted_at': null,
            'is_synced': 0,
          },
          where: 'id = ?',
          whereArgs: [rowId],
        );
      }
    }
  }

  Future<void> _migrateToV16(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_metadata (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await db.transaction((txn) async {
      // Safeguard legacy <7 -> >=9 ordering quirk on pengaturan_wo.kalimat_terimakasih
      final woColsInfo = await txn.rawQuery('PRAGMA table_info(pengaturan_wo)');
      final woColNames = woColsInfo
          .map((r) => (r['name'] as String).toLowerCase())
          .toSet();
      if (woColNames.isNotEmpty &&
          !woColNames.contains('kalimat_terimakasih')) {
        await txn.execute(
          'ALTER TABLE pengaturan_wo ADD COLUMN kalimat_terimakasih TEXT DEFAULT "Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal."',
        );
      }

      // 1. Idempotently add the 4 Shadow UUID sync columns to every synced table
      for (final table in _syncedTablesTopological) {
        final colInfo = await txn.rawQuery('PRAGMA table_info($table)');
        final existingCols = colInfo
            .map((r) => (r['name'] as String).toLowerCase())
            .toSet();

        if (!existingCols.contains('uuid')) {
          await txn.execute('ALTER TABLE $table ADD COLUMN uuid TEXT');
        }
        if (!existingCols.contains('updated_at')) {
          await txn.execute(
            "ALTER TABLE $table ADD COLUMN updated_at TEXT NOT NULL DEFAULT ''",
          );
        }
        if (!existingCols.contains('deleted_at')) {
          await txn.execute('ALTER TABLE $table ADD COLUMN deleted_at TEXT');
        }
        if (!existingCols.contains('is_synced')) {
          await txn.execute(
            'ALTER TABLE $table ADD COLUMN is_synced INTEGER NOT NULL DEFAULT 0',
          );
        }
      }

      final String now = nowIsoUtc();

      // 2. Backfill Tier 0
      final woRows = await txn.rawQuery(
        'SELECT id, uuid, updated_at FROM pengaturan_wo ORDER BY id ASC',
      );
      bool assignedSingletonWoUuid = false;
      for (final row in woRows) {
        final int rowId = row['id'] as int;
        final String existingUuid = (row['uuid'] as String?)?.trim() ?? '';
        final String existingUpdatedAt =
            (row['updated_at'] as String?)?.trim() ?? '';
        final String targetUuid;
        if (!assignedSingletonWoUuid) {
          targetUuid = kPengaturanWoUuid;
          assignedSingletonWoUuid = true;
        } else {
          targetUuid = (existingUuid.isNotEmpty &&
                  existingUuid != kPengaturanWoUuid)
              ? existingUuid
              : newUuidV4();
        }
        if (existingUuid != targetUuid || existingUpdatedAt.isEmpty) {
          await txn.update(
            'pengaturan_wo',
            {
              'uuid': targetUuid,
              'updated_at': existingUpdatedAt.isNotEmpty
                  ? existingUpdatedAt
                  : now,
              'deleted_at': null,
              'is_synced': 0,
            },
            where: 'id = ?',
            whereArgs: [rowId],
          );
        }
      }

      await _backfillStandardTableInTxn(txn, 'master_klien', now);
      await _backfillStandardTableInTxn(txn, 'master_vendor', now);
      await _backfillStandardTableInTxn(txn, 'master_paket', now);
      await _backfillStandardTableInTxn(txn, 'usher_acara', now);

      // 3. Backfill Tier 1
      await _backfillStandardTableInTxn(txn, 'master_item', now);
      await _backfillStandardTableInTxn(txn, 'master_paket_vendor', now);
      await _backfillStandardTableInTxn(txn, 'acara', now);

      // 4. Backfill Tier 2 (Junction tables deterministic, Event/Child tables UUID v4)
      await _backfillJunctionTableInTxn(
        txn,
        table: 'paket_vendor_detail',
        parentTable: 'master_paket_vendor',
        parentFk: 'paket_vendor_id',
        childTable: 'master_item',
        childFk: 'item_id',
        now: now,
      );
      await _backfillJunctionTableInTxn(
        txn,
        table: 'paket_detail_item',
        parentTable: 'master_paket',
        parentFk: 'paket_id',
        childTable: 'master_item',
        childFk: 'item_id',
        now: now,
      );
      await _backfillJunctionTableInTxn(
        txn,
        table: 'paket_detail_paket_vendor',
        parentTable: 'master_paket',
        parentFk: 'paket_id',
        childTable: 'master_paket_vendor',
        childFk: 'paket_vendor_id',
        now: now,
      );

      await _backfillStandardTableInTxn(txn, 'acara_detail_item', now);
      await _backfillStandardTableInTxn(txn, 'riwayat_termin', now);
      await _backfillStandardTableInTxn(txn, 'buku_tamu', now);
      await _backfillStandardTableInTxn(txn, 'usher_tamu', now);

      // 5. Create UNIQUE(uuid) and sync lookup indexes across all 15 tables
      await _ensureSyncIndexes(txn);
    });
  }

  Future<void> _onCreateV2(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_metadata (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE master_klien (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_pria TEXT NOT NULL,
        nama_wanita TEXT NOT NULL,
        kontak TEXT NOT NULL,
        alamat TEXT,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE master_vendor (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_vendor TEXT NOT NULL,
        kategori TEXT NOT NULL,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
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
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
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
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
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
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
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
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (acara_id) REFERENCES acara (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE buku_tamu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        acara_id INTEGER NOT NULL,
        nama_tamu TEXT NOT NULL,
        waktu_hadir TEXT,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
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
        use_photo INTEGER NOT NULL DEFAULT 1,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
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
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (id_acara) REFERENCES usher_acara (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE master_paket (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_paket TEXT NOT NULL,
        harga_paket INTEGER NOT NULL,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE master_paket_vendor (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vendor_id INTEGER NOT NULL,
        nama_paket_vendor TEXT NOT NULL,
        harga_collab INTEGER NOT NULL DEFAULT 0,
        harga_publish INTEGER NOT NULL DEFAULT 0,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (vendor_id) REFERENCES master_vendor (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE paket_detail_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        paket_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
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
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (paket_id) REFERENCES master_paket (id) ON DELETE CASCADE,
        FOREIGN KEY (paket_vendor_id) REFERENCES master_paket_vendor (id) ON DELETE RESTRICT,
        UNIQUE(paket_id, paket_vendor_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE paket_vendor_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        paket_vendor_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        kuantitas INTEGER NOT NULL DEFAULT 1,
        satuan TEXT,
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (paket_vendor_id) REFERENCES master_paket_vendor (id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES master_item (id) ON DELETE RESTRICT,
        UNIQUE(paket_vendor_id, item_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE pengaturan_wo (
        id INTEGER PRIMARY KEY,
        bank_name TEXT,
        bank_account_number TEXT,
        bank_account_name TEXT,
        syarat_ketentuan TEXT,
        kalimat_terimakasih TEXT DEFAULT "Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.",
        nama_diskon TEXT DEFAULT "Diskon Spesial",
        uuid TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await _ensureSyncIndexes(db);

    final String seedNow = nowIsoUtc();

    // Seed Data
    await db.insert('master_klien', {
      'nama_pria': 'Romeo',
      'nama_wanita': 'Juliet',
      'kontak': '08123456789',
      'uuid': newUuidV4(),
      'updated_at': seedNow,
      'deleted_at': null,
      'is_synced': 0,
    });

    int vendorCateringId = await db.insert('master_vendor', {
      'nama_vendor': 'Berkah Catering',
      'kategori': 'Catering',
      'uuid': newUuidV4(),
      'updated_at': seedNow,
      'deleted_at': null,
      'is_synced': 0,
    });
    int vendorDekorId = await db.insert('master_vendor', {
      'nama_vendor': 'Indah Dekorasi',
      'kategori': 'Dekorasi',
      'uuid': newUuidV4(),
      'updated_at': seedNow,
      'deleted_at': null,
      'is_synced': 0,
    });

    await db.insert('master_item', {
      'vendor_id': vendorCateringId,
      'nama_item': 'Paket Buffet 500 Pax',
      'harga_dasar': 25000000,
      'harga_collab': 25000000,
      'harga_publish': 25000000,
      'uuid': newUuidV4(),
      'updated_at': seedNow,
      'deleted_at': null,
      'is_synced': 0,
    });
    await db.insert('master_item', {
      'vendor_id': vendorDekorId,
      'nama_item': 'Dekorasi Pelaminan Adat Jawa',
      'harga_dasar': 15000000,
      'harga_collab': 15000000,
      'harga_publish': 15000000,
      'uuid': newUuidV4(),
      'updated_at': seedNow,
      'deleted_at': null,
      'is_synced': 0,
    });

    await db.insert('pengaturan_wo', {
      'id': 1,
      'bank_name': '',
      'bank_account_number': '',
      'bank_account_name': '',
      'syarat_ketentuan': '',
      'kalimat_terimakasih':
          'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
      'nama_diskon': 'Diskon Spesial',
      'uuid': kPengaturanWoUuid,
      'updated_at': seedNow,
      'deleted_at': null,
      'is_synced': 0,
    });
  }

  // --- Sync Metadata & Engine Helpers (Phase 3) ---
  Future<String?> getSyncMeta(String key) async {
    final Database db = await instance.database;
    final rows = await db.query(
      'sync_metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSyncMeta(String key, String value) async {
    final Database db = await instance.database;
    await db.rawInsert(
      '''
      INSERT INTO sync_metadata (key, value)
      VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value
      ''',
      [key, value],
    );
  }

  Future<T> runWithSyncSuppressed<T>(
    Future<T> Function(Database db) action,
  ) async {
    final Database db = await instance.database;
    final bool prev = _suppressSyncSchedule;
    _suppressSyncSchedule = true;
    try {
      return await action(db);
    } finally {
      _suppressSyncSchedule = prev;
    }
  }

  Future<int> getUnsyncedCount(List<String> tables) async {
    final Database db = await instance.database;
    int total = 0;
    for (final table in tables) {
      final res = await db.rawQuery(
        'SELECT COUNT(*) FROM $table WHERE is_synced = 0',
      );
      total += Sqflite.firstIntValue(res) ?? 0;
    }
    return total;
  }

  /// Loads `local id -> uuid` maps WITHOUT filtering `deleted_at IS NULL` so
  /// child mutations/deletions whose parent was soft-deleted still push cleanly.
  Future<Map<String, Map<int, String>>> loadIdToUuidMaps(
    Iterable<String> tables,
  ) async {
    final Database db = await instance.database;
    final result = <String, Map<int, String>>{};
    for (final table in tables) {
      final rows = await db.query(
        table,
        columns: ['id', 'uuid'],
        where: "uuid IS NOT NULL AND uuid != ''",
      );
      final map = <int, String>{};
      for (final row in rows) {
        final rawId = row['id'];
        final rawUuid = (row['uuid'] as String?)?.trim() ?? '';
        if (rawId is int && rawUuid.isNotEmpty) {
          map[rawId] = rawUuid;
        }
      }
      result[table] = map;
    }
    return result;
  }

  /// Queries all rows with `is_synced = 0` (including soft-deleted rows).
  Future<List<Map<String, dynamic>>> getUnsyncedRows(String table) async {
    final Database db = await instance.database;
    return await db.query(
      table,
      where: 'is_synced = 0',
      orderBy: 'id ASC',
    );
  }

  Future<void> _recomputeItemJunctionUuidsInTxn(
    Transaction txn, {
    required String junctionTable,
    required String parentTable,
    required String parentCol,
    required int itemId,
    required String canonicalItemUuid,
  }) async {
    final juncRows = await txn.query(
      junctionTable,
      columns: ['id', parentCol],
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
    for (final row in juncRows) {
      final int juncId = row['id'] as int;
      final int parentId = row[parentCol] as int;
      final parentRows = await txn.query(
        parentTable,
        columns: ['uuid'],
        where: 'id = ?',
        whereArgs: [parentId],
        limit: 1,
      );
      if (parentRows.isEmpty) continue;
      final parentUuid = (parentRows.first['uuid'] as String?)?.trim() ?? '';
      if (parentUuid.isEmpty) continue;
      final newDetUuid = junctionUuid(parentUuid, canonicalItemUuid);

      // Guard against rare uuid collision before updating
      final collision = await txn.query(
        junctionTable,
        columns: ['id'],
        where: 'uuid = ? AND id != ?',
        whereArgs: [newDetUuid, juncId],
        limit: 1,
      );
      if (collision.isEmpty) {
        await txn.update(
          junctionTable,
          {'uuid': newDetUuid},
          where: 'id = ?',
          whereArgs: [juncId],
        );
      }
    }
  }

  Future<void> _mergeItemJunctionInTxn(
    Transaction txn, {
    required String junctionTable,
    required String parentTable,
    required String parentCol,
    required int dupItemId,
    required int canonItemId,
    required String canonicalItemUuid,
    bool hasKuantitasSatuan = false,
  }) async {
    final dupRows = await txn.query(
      junctionTable,
      where: 'item_id = ?',
      whereArgs: [dupItemId],
    );
    for (final dupRow in dupRows) {
      final int dupJuncId = dupRow['id'] as int;
      final int parentId = dupRow[parentCol] as int;
      final String? dupDeletedAt = dupRow['deleted_at'] as String?;

      final parentRows = await txn.query(
        parentTable,
        columns: ['uuid'],
        where: 'id = ?',
        whereArgs: [parentId],
        limit: 1,
      );
      final String parentUuid = parentRows.isNotEmpty
          ? ((parentRows.first['uuid'] as String?)?.trim() ?? '')
          : '';
      final String newDetUuid = parentUuid.isNotEmpty
          ? junctionUuid(parentUuid, canonicalItemUuid)
          : '';

      final canonExisting = await txn.query(
        junctionTable,
        where: '$parentCol = ? AND item_id = ?',
        whereArgs: [parentId, canonItemId],
        limit: 1,
      );

      if (canonExisting.isNotEmpty) {
        final canonJunc = canonExisting.first;
        final int canonJuncId = canonJunc['id'] as int;
        final bool dupIsActive =
            dupDeletedAt == null || dupDeletedAt.trim().isEmpty;
        final String? canonDeletedAt = canonJunc['deleted_at'] as String?;
        final bool canonIsDeleted =
            canonDeletedAt != null && canonDeletedAt.trim().isNotEmpty;

        // Delete duplicate row first so unique index on `uuid` cannot collide
        await txn.delete(
          junctionTable,
          where: 'id = ?',
          whereArgs: [dupJuncId],
        );

        if (dupIsActive && canonIsDeleted) {
          final updateCols = <String, dynamic>{
            'deleted_at': null,
            'updated_at': (dupRow['updated_at'] as String?) ?? nowIsoUtc(),
            'is_synced': 0,
            if (newDetUuid.isNotEmpty) 'uuid': newDetUuid,
            if (hasKuantitasSatuan) ...{
              'kuantitas': dupRow['kuantitas'] ?? 1,
              'satuan': dupRow['satuan'],
            },
          };
          await txn.update(
            junctionTable,
            updateCols,
            where: 'id = ?',
            whereArgs: [canonJuncId],
          );
        }
      } else {
        final updateCols = <String, dynamic>{
          'item_id': canonItemId,
        };
        if (newDetUuid.isNotEmpty) {
          final uuidCollision = await txn.query(
            junctionTable,
            columns: ['id'],
            where: 'uuid = ? AND id != ?',
            whereArgs: [newDetUuid, dupJuncId],
            limit: 1,
          );
          if (uuidCollision.isEmpty) {
            updateCols['uuid'] = newDetUuid;
          }
        }
        await txn.update(
          junctionTable,
          updateCols,
          where: 'id = ?',
          whereArgs: [dupJuncId],
        );
      }
    }
  }

  /// Atomically applies `/sync/push` accepted UUIDs and semantic `uuid_remaps`.
  /// Marks `is_synced = 1` strictly with `WHERE uuid = ? AND updated_at = ?`
  /// so concurrent local edits made during the HTTP request stay `is_synced = 0`.
  Future<bool> applyPushChunkResultTransaction({
    required Map<String, Map<String, String>> sentUpdatedAtByTableAndUuid,
    required Map<String, List<String>> acceptedByTable,
    required Map<String, String> vendorRemaps,
    required Map<String, String> itemRemaps,
  }) async {
    return await runWithSyncSuppressed<bool>((db) async {
      return await db.transaction<bool>((txn) async {
        bool hadRemaps = false;

        // 1. Mark accepted rows as synced FIRST (before junction UUIDs change
        // from item remaps if sent in the same push chunk).
        for (final entry in acceptedByTable.entries) {
          final String table = entry.key;
          final sentMap = sentUpdatedAtByTableAndUuid[table];
          if (sentMap == null || sentMap.isEmpty) continue;

          for (final acceptedUuid in entry.value) {
            final sentUpdatedAt = sentMap[acceptedUuid];
            if (sentUpdatedAt == null || sentUpdatedAt.isEmpty) continue;
            await txn.update(
              table,
              {'is_synced': 1},
              where: 'uuid = ? AND updated_at = ?',
              whereArgs: [acceptedUuid, sentUpdatedAt],
            );
          }
        }

        // 2. Apply master_vendor semantic remaps
        for (final remap in vendorRemaps.entries) {
          final String oldUuid = remap.key.trim();
          final String canonicalUuid = remap.value.trim();
          if (oldUuid.isEmpty ||
              canonicalUuid.isEmpty ||
              oldUuid == canonicalUuid) {
            continue;
          }

          final oldRows = await txn.query(
            'master_vendor',
            where: 'uuid = ?',
            whereArgs: [oldUuid],
            limit: 1,
          );
          if (oldRows.isEmpty) continue;

          hadRemaps = true;
          final int dupId = oldRows.first['id'] as int;
          final String localUpdatedAt =
              (oldRows.first['updated_at'] as String?) ?? '';
          final String? sentUpdatedAt =
              sentUpdatedAtByTableAndUuid['master_vendor']?[oldUuid];

          final canonRows = await txn.query(
            'master_vendor',
            where: 'uuid = ?',
            whereArgs: [canonicalUuid],
            limit: 1,
          );

          if (canonRows.isEmpty) {
            await txn.update(
              'master_vendor',
              {
                'uuid': canonicalUuid,
                if (sentUpdatedAt != null && localUpdatedAt == sentUpdatedAt)
                  'is_synced': 1,
              },
              where: 'id = ?',
              whereArgs: [dupId],
            );
          } else {
            final int canonId = canonRows.first['id'] as int;
            if (canonId != dupId) {
              await txn.update(
                'master_item',
                {'vendor_id': canonId},
                where: 'vendor_id = ?',
                whereArgs: [dupId],
              );
              await txn.update(
                'master_paket_vendor',
                {'vendor_id': canonId},
                where: 'vendor_id = ?',
                whereArgs: [dupId],
              );
              await txn.delete(
                'master_vendor',
                where: 'id = ?',
                whereArgs: [dupId],
              );
            }
          }
        }

        // 3. Apply master_item semantic remaps
        for (final remap in itemRemaps.entries) {
          final String oldUuid = remap.key.trim();
          final String canonicalUuid = remap.value.trim();
          if (oldUuid.isEmpty ||
              canonicalUuid.isEmpty ||
              oldUuid == canonicalUuid) {
            continue;
          }

          final oldRows = await txn.query(
            'master_item',
            where: 'uuid = ?',
            whereArgs: [oldUuid],
            limit: 1,
          );
          if (oldRows.isEmpty) continue;

          hadRemaps = true;
          final int dupId = oldRows.first['id'] as int;
          final String localUpdatedAt =
              (oldRows.first['updated_at'] as String?) ?? '';
          final String? sentUpdatedAt =
              sentUpdatedAtByTableAndUuid['master_item']?[oldUuid];

          final canonRows = await txn.query(
            'master_item',
            where: 'uuid = ?',
            whereArgs: [canonicalUuid],
            limit: 1,
          );

          if (canonRows.isEmpty) {
            await txn.update(
              'master_item',
              {
                'uuid': canonicalUuid,
                if (sentUpdatedAt != null && localUpdatedAt == sentUpdatedAt)
                  'is_synced': 1,
              },
              where: 'id = ?',
              whereArgs: [dupId],
            );
            await _recomputeItemJunctionUuidsInTxn(
              txn,
              junctionTable: 'paket_vendor_detail',
              parentTable: 'master_paket_vendor',
              parentCol: 'paket_vendor_id',
              itemId: dupId,
              canonicalItemUuid: canonicalUuid,
            );
            await _recomputeItemJunctionUuidsInTxn(
              txn,
              junctionTable: 'paket_detail_item',
              parentTable: 'master_paket',
              parentCol: 'paket_id',
              itemId: dupId,
              canonicalItemUuid: canonicalUuid,
            );
          } else {
            final int canonId = canonRows.first['id'] as int;
            if (canonId != dupId) {
              await txn.update(
                'acara_detail_item',
                {'item_id': canonId},
                where: 'item_id = ?',
                whereArgs: [dupId],
              );
              await _mergeItemJunctionInTxn(
                txn,
                junctionTable: 'paket_vendor_detail',
                parentTable: 'master_paket_vendor',
                parentCol: 'paket_vendor_id',
                dupItemId: dupId,
                canonItemId: canonId,
                canonicalItemUuid: canonicalUuid,
                hasKuantitasSatuan: true,
              );
              await _mergeItemJunctionInTxn(
                txn,
                junctionTable: 'paket_detail_item',
                parentTable: 'master_paket',
                parentCol: 'paket_id',
                dupItemId: dupId,
                canonItemId: canonId,
                canonicalItemUuid: canonicalUuid,
              );
              await txn.delete(
                'master_item',
                where: 'id = ?',
                whereArgs: [dupId],
              );
            }
          }
        }

        return hadRemaps;
      });
    });
  }

  /// Recomputes cached `total_biaya` and `status_lunas` on `acara` after PULL
  /// WITHOUT altering `updated_at` or `is_synced` (prevents push echo loop).
  Future<void> _recalculateAcaraTotalsSilentlyInTxn(
    Transaction txn,
    int acaraId,
  ) async {
    final acaraRows = await txn.query(
      'acara',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
      limit: 1,
    );
    if (acaraRows.isEmpty) return;
    final acaraMap = acaraRows.first;

    final itemRows = await txn.query(
      'acara_detail_item',
      columns: ['harga_collab', 'kuantitas'],
      where: 'acara_id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
    );
    final int col = itemRows.fold<int>(
      0,
      (sum, r) =>
          sum +
          (((r['harga_collab'] as int?) ?? 0) *
              ((r['kuantitas'] as int?) ?? 1)),
    );
    final int margin = (acaraMap['margin_wo'] as int?) ?? 0;
    final String tipeMargin =
        (acaraMap['tipe_margin'] as String?) ?? 'nominal';
    final int calculatedTotal = tipeMargin == 'persentase'
        ? col + (col * margin ~/ 100)
        : col + margin;

    final paidRes = await txn.rawQuery(
      'SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = ? AND deleted_at IS NULL',
      [acaraId],
    );
    final int totalPaid = Sqflite.firstIntValue(paidRes) ?? 0;
    final int isLunas =
        (totalPaid >= calculatedTotal && calculatedTotal > 0) ? 1 : 0;

    final int prevTotal = (acaraMap['total_biaya'] as int?) ?? 0;
    final int prevLunas = (acaraMap['status_lunas'] as int?) ?? 0;
    if (prevTotal != calculatedTotal || prevLunas != isLunas) {
      await txn.update(
        'acara',
        {
          'total_biaya': calculatedTotal,
          'status_lunas': isLunas,
        },
        where: 'id = ?',
        whereArgs: [acaraId],
      );
    }
  }

  /// Applies `/sync/pull` changes in ONE atomic SQLite transaction in strict
  /// Tier 0 -> 1 -> 2 order with `_suppressSyncSchedule = true`.
  /// Returns `true` if any local table row was inserted or updated.
  Future<bool> applyPulledChangesTransaction({
    required List<String> orderedTables,
    required Map<String, List<Map<String, dynamic>>> remoteChanges,
    required String nextCursor,
    required String syncedAtIso,
  }) async {
    return await runWithSyncSuppressed<bool>((db) async {
      return await db.transaction<bool>((txn) async {
        final referencedTables = SyncMapper.allReferencedTablesFor(
          orderedTables,
        );
        final uuidToIdByTable = <String, Map<String, int>>{};

        for (final table in referencedTables) {
          final rows = await txn.query(
            table,
            columns: ['id', 'uuid'],
            where: "uuid IS NOT NULL AND uuid != ''",
          );
          final map = <String, int>{};
          for (final row in rows) {
            final rawId = row['id'];
            final rawUuid = (row['uuid'] as String?)?.trim() ?? '';
            if (rawId is int && rawUuid.isNotEmpty) {
              map[rawUuid] = rawId;
            }
          }
          uuidToIdByTable[table] = map;
        }

        bool appliedAnyRow = false;
        final Set<int> affectedAcaraIds = <int>{};

        for (final table in orderedTables) {
          final incomingList = remoteChanges[table];
          if (incomingList == null || incomingList.isEmpty) continue;

          final junctionSpec = SyncMapper.junctionSpecFor(table);
          final tableUuidMap = uuidToIdByTable.putIfAbsent(
            table,
            () => <String, int>{},
          );

          for (final remoteRow in incomingList) {
            final mapped = SyncMapper.remoteToLocal(
              table,
              remoteRow,
              uuidToIdByTable,
            );
            if (mapped == null) {
              continue;
            }

            final writeValues = <String, dynamic>{
              ...mapped.columns,
              'uuid': mapped.uuid,
              'updated_at': mapped.updatedAt,
              'deleted_at': mapped.deletedAt,
              'is_synced': 1,
            };

            if (table == 'pengaturan_wo') {
              final existing = await txn.query(
                'pengaturan_wo',
                where: 'id = 1 OR uuid = ?',
                whereArgs: [mapped.uuid],
              );
              if (existing.isEmpty) {
                final int newId = await txn.insert('pengaturan_wo', {
                  'id': 1,
                  ...writeValues,
                });
                tableUuidMap[mapped.uuid] = newId;
                appliedAnyRow = true;
              } else {
                Map<String, dynamic> targetRow = existing.first;
                for (final r in existing) {
                  if (r['id'] == 1) {
                    targetRow = r;
                    break;
                  }
                }
                final int targetId = targetRow['id'] as int;
                for (final extra in existing) {
                  final int extraId = extra['id'] as int;
                  if (extraId != targetId) {
                    await txn.delete(
                      'pengaturan_wo',
                      where: 'id = ?',
                      whereArgs: [extraId],
                    );
                  }
                }
                final int localSynced =
                    (targetRow['is_synced'] as int?) ?? 1;
                final String localUpdatedAt =
                    (targetRow['updated_at'] as String?) ?? '';
                if (localSynced == 0 &&
                    localUpdatedAt.compareTo(mapped.updatedAt) > 0) {
                  continue;
                }
                await txn.update(
                  'pengaturan_wo',
                  writeValues,
                  where: 'id = ?',
                  whereArgs: [targetId],
                );
                tableUuidMap[mapped.uuid] = targetId;
                appliedAnyRow = true;
              }
              continue;
            }

            if (junctionSpec != null) {
              final int parentId =
                  mapped.columns[junctionSpec.parentLocalCol] as int;
              final int childId =
                  mapped.columns[junctionSpec.childLocalCol] as int;

              final existing = await txn.query(
                table,
                where:
                    'uuid = ? OR (${junctionSpec.parentLocalCol} = ? AND ${junctionSpec.childLocalCol} = ?)',
                whereArgs: [mapped.uuid, parentId, childId],
              );

              if (existing.isEmpty) {
                final int newId = await txn.insert(table, writeValues);
                tableUuidMap[mapped.uuid] = newId;
                appliedAnyRow = true;
              } else {
                Map<String, dynamic> targetRow = existing.first;
                for (final r in existing) {
                  if (r[junctionSpec.parentLocalCol] == parentId &&
                      r[junctionSpec.childLocalCol] == childId) {
                    targetRow = r;
                    break;
                  }
                }
                final int targetId = targetRow['id'] as int;

                final int localSynced =
                    (targetRow['is_synced'] as int?) ?? 1;
                final String localUpdatedAt =
                    (targetRow['updated_at'] as String?) ?? '';
                if (localSynced == 0 &&
                    localUpdatedAt.compareTo(mapped.updatedAt) > 0) {
                  continue;
                }

                for (final extra in existing) {
                  final int extraId = extra['id'] as int;
                  if (extraId != targetId) {
                    final String? extraUuid = extra['uuid'] as String?;
                    if (extraUuid != null) {
                      tableUuidMap.remove(extraUuid);
                    }
                    await txn.delete(
                      table,
                      where: 'id = ?',
                      whereArgs: [extraId],
                    );
                  }
                }

                final String? prevUuid = targetRow['uuid'] as String?;
                if (prevUuid != null && prevUuid != mapped.uuid) {
                  tableUuidMap.remove(prevUuid);
                }

                await txn.update(
                  table,
                  writeValues,
                  where: 'id = ?',
                  whereArgs: [targetId],
                );
                tableUuidMap[mapped.uuid] = targetId;
                appliedAnyRow = true;
              }
              continue;
            }

            // Standard non-junction table
            final existing = await txn.query(
              table,
              where: 'uuid = ?',
              whereArgs: [mapped.uuid],
              limit: 1,
            );

            late final int resolvedLocalId;
            if (existing.isEmpty) {
              resolvedLocalId = await txn.insert(table, writeValues);
              tableUuidMap[mapped.uuid] = resolvedLocalId;
              appliedAnyRow = true;
            } else {
              final targetRow = existing.first;
              resolvedLocalId = targetRow['id'] as int;
              final int localSynced = (targetRow['is_synced'] as int?) ?? 1;
              final String localUpdatedAt =
                  (targetRow['updated_at'] as String?) ?? '';
              if (localSynced == 0 &&
                  localUpdatedAt.compareTo(mapped.updatedAt) > 0) {
                continue;
              }
              await txn.update(
                table,
                writeValues,
                where: 'id = ?',
                whereArgs: [resolvedLocalId],
              );
              tableUuidMap[mapped.uuid] = resolvedLocalId;
              appliedAnyRow = true;
            }

            if (table == 'acara') {
              affectedAcaraIds.add(resolvedLocalId);
            } else if (table == 'acara_detail_item' ||
                table == 'riwayat_termin') {
              final int? acaraId = mapped.columns['acara_id'] as int?;
              if (acaraId != null) {
                affectedAcaraIds.add(acaraId);
              }
            }
          }
        }

        for (final acaraId in affectedAcaraIds) {
          await _recalculateAcaraTotalsSilentlyInTxn(txn, acaraId);
        }

        await txn.rawInsert(
          '''
          INSERT INTO sync_metadata (key, value)
          VALUES (?, ?)
          ON CONFLICT(key) DO UPDATE SET value = excluded.value
          ''',
          ['last_pull_cursor', nextCursor],
        );
        await txn.rawInsert(
          '''
          INSERT INTO sync_metadata (key, value)
          VALUES (?, ?)
          ON CONFLICT(key) DO UPDATE SET value = excluded.value
          ''',
          ['last_sync_at', syncedAtIso],
        );
        await txn.rawInsert(
          '''
          INSERT INTO sync_metadata (key, value)
          VALUES (?, ?)
          ON CONFLICT(key) DO UPDATE SET value = excluded.value
          ''',
          ['last_sync_error', ''],
        );

        return appliedAnyRow;
      });
    });
  }

  // --- Internal Shadow UUID & Soft-Delete Helpers ---
  Map<String, dynamic> _prepareStandardInsertMap(
    Map<String, dynamic> raw, {
    String? fixedUuid,
    String? timestamp,
  }) {
    final copy = Map<String, dynamic>.from(raw);
    final rawUuid = (copy['uuid'] as String?)?.trim() ?? '';
    copy['uuid'] = fixedUuid ?? (rawUuid.isNotEmpty ? rawUuid : newUuidV4());
    copy['updated_at'] = timestamp ?? nowIsoUtc();
    copy['deleted_at'] = null;
    copy['is_synced'] = 0;
    _notifyLocalMutation();
    return copy;
  }

  Map<String, dynamic> _prepareUpdateMap(
    Map<String, dynamic> raw, {
    String? timestamp,
  }) {
    final copy = Map<String, dynamic>.from(raw);
    copy.remove('id');
    copy.remove('uuid');
    copy['updated_at'] = timestamp ?? nowIsoUtc();
    copy['is_synced'] = 0;
    _notifyLocalMutation();
    return copy;
  }

  Future<String> _requireRowUuid(
    DatabaseExecutor exec,
    String table,
    int id,
  ) async {
    final rows = await exec.query(
      table,
      columns: ['uuid'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Referenced row $table(id=$id) does not exist');
    }
    final existingUuid = (rows.first['uuid'] as String?)?.trim() ?? '';
    if (existingUuid.isNotEmpty) return existingUuid;

    final generated = table == 'pengaturan_wo' && id == 1
        ? kPengaturanWoUuid
        : newUuidV4();
    await exec.update(
      table,
      {'uuid': generated, 'updated_at': nowIsoUtc(), 'is_synced': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    return generated;
  }

  Future<int> _insertOrReviveJunction(
    DatabaseExecutor exec, {
    required String table,
    required String parentTable,
    required String parentCol,
    required int parentId,
    required String childTable,
    required String childCol,
    required int childId,
    Map<String, dynamic> extraCols = const {},
    bool ignoreIfActive = false,
  }) async {
    final String now = nowIsoUtc();
    final String parentUuid = await _requireRowUuid(
      exec,
      parentTable,
      parentId,
    );
    final String childUuid = await _requireRowUuid(exec, childTable, childId);
    final String detUuid = junctionUuid(parentUuid, childUuid);

    final existing = await exec.query(
      table,
      columns: ['id', 'deleted_at'],
      where: '$parentCol = ? AND $childCol = ?',
      whereArgs: [parentId, childId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final int existingId = existing.first['id'] as int;
      final String? deletedAt = existing.first['deleted_at'] as String?;
      if (deletedAt != null && deletedAt.trim().isNotEmpty) {
        // Soft-deleted pair exists -> revive instead of failing UNIQUE
        final cleanExtra = Map<String, dynamic>.from(extraCols)
          ..remove('id')
          ..remove('uuid');
        await exec.update(
          table,
          {
            ...cleanExtra,
            'uuid': detUuid,
            'updated_at': now,
            'deleted_at': null,
            'is_synced': 0,
          },
          where: 'id = ?',
          whereArgs: [existingId],
        );
        _notifyLocalMutation();
        return existingId;
      }
      if (ignoreIfActive) {
        return existingId;
      }
      // Active pair exists and caller wants standard UNIQUE constraint error
    }

    final cleanExtra = Map<String, dynamic>.from(extraCols)
      ..remove('id')
      ..remove('uuid');
    final insertedId = await exec.insert(table, {
      parentCol: parentId,
      childCol: childId,
      ...cleanExtra,
      'uuid': detUuid,
      'updated_at': now,
      'deleted_at': null,
      'is_synced': 0,
    });
    _notifyLocalMutation();
    return insertedId;
  }

  Future<int> _softDeleteWhere(
    DatabaseExecutor exec,
    String table, {
    required String where,
    required List<Object?> whereArgs,
    String? timestamp,
  }) async {
    final String ts = timestamp ?? nowIsoUtc();
    final int count = await exec.update(
      table,
      {
        'deleted_at': ts,
        'updated_at': ts,
        'is_synced': 0,
      },
      where: '($where) AND deleted_at IS NULL',
      whereArgs: whereArgs,
    );
    if (count > 0) {
      _notifyLocalMutation();
    }
    return count;
  }

  Future<void> _recalculateAcaraTotalsInTxn(
    Transaction txn,
    int acaraId,
    String ts,
  ) async {
    final acaraRows = await txn.query(
      'acara',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
      limit: 1,
    );
    if (acaraRows.isEmpty) return;
    final acaraMap = acaraRows.first;

    final itemRows = await txn.query(
      'acara_detail_item',
      columns: ['harga_collab', 'kuantitas'],
      where: 'acara_id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
    );
    final int col = itemRows.fold<int>(
      0,
      (sum, r) =>
          sum +
          (((r['harga_collab'] as int?) ?? 0) *
              ((r['kuantitas'] as int?) ?? 1)),
    );
    final int margin = (acaraMap['margin_wo'] as int?) ?? 0;
    final String tipeMargin =
        (acaraMap['tipe_margin'] as String?) ?? 'nominal';
    final int calculatedTotal = tipeMargin == 'persentase'
        ? col + (col * margin ~/ 100)
        : col + margin;

    final paidRes = await txn.rawQuery(
      'SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = ? AND deleted_at IS NULL',
      [acaraId],
    );
    final int totalPaid = Sqflite.firstIntValue(paidRes) ?? 0;
    final int isLunas =
        (totalPaid >= calculatedTotal && calculatedTotal > 0) ? 1 : 0;

    await txn.update(
      'acara',
      {
        'total_biaya': calculatedTotal,
        'status_lunas': isLunas,
        'updated_at': ts,
        'is_synced': 0,
      },
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
    );
  }

  Future<int> _softDeleteAcaraInTxn(
    Transaction txn,
    int acaraId,
    String ts,
  ) async {
    await _softDeleteWhere(
      txn,
      'acara_detail_item',
      where: 'acara_id = ?',
      whereArgs: [acaraId],
      timestamp: ts,
    );
    await _softDeleteWhere(
      txn,
      'riwayat_termin',
      where: 'acara_id = ?',
      whereArgs: [acaraId],
      timestamp: ts,
    );
    await _softDeleteWhere(
      txn,
      'buku_tamu',
      where: 'acara_id = ?',
      whereArgs: [acaraId],
      timestamp: ts,
    );
    return await _softDeleteWhere(
      txn,
      'acara',
      where: 'id = ?',
      whereArgs: [acaraId],
      timestamp: ts,
    );
  }

  Future<int> _softDeletePaketVendorInTxn(
    Transaction txn,
    int paketVendorId,
    String ts, {
    Set<int>? affectedAcaraIdsOut,
  }) async {
    final affectedRows = await txn.query(
      'acara_detail_item',
      columns: ['acara_id'],
      where: 'paket_vendor_ref_id = ? AND deleted_at IS NULL',
      whereArgs: [paketVendorId],
    );
    final affectedIds = affectedRows
        .map((r) => r['acara_id'] as int)
        .toSet();

    await _softDeleteWhere(
      txn,
      'paket_vendor_detail',
      where: 'paket_vendor_id = ?',
      whereArgs: [paketVendorId],
      timestamp: ts,
    );
    await _softDeleteWhere(
      txn,
      'paket_detail_paket_vendor',
      where: 'paket_vendor_id = ?',
      whereArgs: [paketVendorId],
      timestamp: ts,
    );
    await _softDeleteWhere(
      txn,
      'acara_detail_item',
      where: 'paket_vendor_ref_id = ?',
      whereArgs: [paketVendorId],
      timestamp: ts,
    );
    final count = await _softDeleteWhere(
      txn,
      'master_paket_vendor',
      where: 'id = ?',
      whereArgs: [paketVendorId],
      timestamp: ts,
    );

    if (affectedAcaraIdsOut != null) {
      affectedAcaraIdsOut.addAll(affectedIds);
    } else {
      for (final acaraId in affectedIds) {
        await _recalculateAcaraTotalsInTxn(txn, acaraId, ts);
      }
    }
    return count;
  }

  Future<int> _softDeleteItemInTxn(
    Transaction txn,
    int itemId,
    String ts, {
    Set<int>? affectedAcaraIdsOut,
  }) async {
    final affectedRows = await txn.query(
      'acara_detail_item',
      columns: ['acara_id'],
      where: 'item_id = ? AND deleted_at IS NULL',
      whereArgs: [itemId],
    );
    final affectedIds = affectedRows
        .map((r) => r['acara_id'] as int)
        .toSet();

    await _softDeleteWhere(
      txn,
      'paket_vendor_detail',
      where: 'item_id = ?',
      whereArgs: [itemId],
      timestamp: ts,
    );
    await _softDeleteWhere(
      txn,
      'paket_detail_item',
      where: 'item_id = ?',
      whereArgs: [itemId],
      timestamp: ts,
    );
    await _softDeleteWhere(
      txn,
      'acara_detail_item',
      where: 'item_id = ?',
      whereArgs: [itemId],
      timestamp: ts,
    );
    final count = await _softDeleteWhere(
      txn,
      'master_item',
      where: 'id = ?',
      whereArgs: [itemId],
      timestamp: ts,
    );

    if (affectedAcaraIdsOut != null) {
      affectedAcaraIdsOut.addAll(affectedIds);
    } else {
      for (final acaraId in affectedIds) {
        await _recalculateAcaraTotalsInTxn(txn, acaraId, ts);
      }
    }
    return count;
  }

  // --- CRUD master_klien ---
  Future<int> insertKlien(KlienModel klien) async {
    Database db = await instance.database;
    return await db.insert(
      'master_klien',
      _prepareStandardInsertMap(klien.toMap()),
    );
  }

  Future<List<KlienModel>> getKlienList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'master_klien',
      where: 'deleted_at IS NULL',
    );
    return List.generate(maps.length, (i) => KlienModel.fromMap(maps[i]));
  }

  Future<int> updateKlien(KlienModel klien) async {
    Database db = await instance.database;
    return await db.update(
      'master_klien',
      _prepareUpdateMap(klien.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [klien.id],
    );
  }

  Future<int> deleteKlien(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>((txn) async {
      final activeAcaraRows = await txn.query(
        'acara',
        columns: ['id'],
        where: 'klien_id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      for (final r in activeAcaraRows) {
        await _softDeleteAcaraInTxn(txn, r['id'] as int, ts);
      }
      return await _softDeleteWhere(
        txn,
        'master_klien',
        where: 'id = ?',
        whereArgs: [id],
        timestamp: ts,
      );
    });
  }

  // --- CRUD master_vendor ---
  Future<int> insertVendor(VendorModel vendor) async {
    Database db = await instance.database;
    return await db.insert(
      'master_vendor',
      _prepareStandardInsertMap(vendor.toMap()),
    );
  }

  Future<List<VendorModel>> getVendorList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'master_vendor',
      where: 'deleted_at IS NULL',
    );
    return List.generate(maps.length, (i) => VendorModel.fromMap(maps[i]));
  }

  Future<int> updateVendor(VendorModel vendor) async {
    Database db = await instance.database;
    return await db.update(
      'master_vendor',
      _prepareUpdateMap(vendor.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [vendor.id],
    );
  }

  Future<int> deleteVendor(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>((txn) async {
      final affectedAcaraIds = <int>{};

      final pvRows = await txn.query(
        'master_paket_vendor',
        columns: ['id'],
        where: 'vendor_id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      for (final pv in pvRows) {
        await _softDeletePaketVendorInTxn(
          txn,
          pv['id'] as int,
          ts,
          affectedAcaraIdsOut: affectedAcaraIds,
        );
      }

      final itemRows = await txn.query(
        'master_item',
        columns: ['id'],
        where: 'vendor_id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      for (final item in itemRows) {
        await _softDeleteItemInTxn(
          txn,
          item['id'] as int,
          ts,
          affectedAcaraIdsOut: affectedAcaraIds,
        );
      }

      final count = await _softDeleteWhere(
        txn,
        'master_vendor',
        where: 'id = ?',
        whereArgs: [id],
        timestamp: ts,
      );

      for (final acaraId in affectedAcaraIds) {
        await _recalculateAcaraTotalsInTxn(txn, acaraId, ts);
      }
      return count;
    });
  }

  // --- CRUD master_paket ---
  Future<int> insertPaket(PaketModel paket) async {
    Database db = await instance.database;
    return await db.insert(
      'master_paket',
      _prepareStandardInsertMap(paket.toMap()),
    );
  }

  Future<List<PaketModel>> getPaketList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'master_paket',
      where: 'deleted_at IS NULL',
    );
    return List.generate(maps.length, (i) => PaketModel.fromMap(maps[i]));
  }

  Future<int> updatePaket(PaketModel paket) async {
    Database db = await instance.database;
    return await db.update(
      'master_paket',
      _prepareUpdateMap(paket.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [paket.id],
    );
  }

  Future<int> deletePaket(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>((txn) async {
      await _softDeleteWhere(
        txn,
        'paket_detail_item',
        where: 'paket_id = ?',
        whereArgs: [id],
        timestamp: ts,
      );
      await _softDeleteWhere(
        txn,
        'paket_detail_paket_vendor',
        where: 'paket_id = ?',
        whereArgs: [id],
        timestamp: ts,
      );
      await txn.update(
        'acara',
        {
          'master_paket_id': null,
          'updated_at': ts,
          'is_synced': 0,
        },
        where: 'master_paket_id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      return await _softDeleteWhere(
        txn,
        'master_paket',
        where: 'id = ?',
        whereArgs: [id],
        timestamp: ts,
      );
    });
  }

  // --- CRUD paket_detail_item ---
  Future<int> insertPaketDetailItem(PaketDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.transaction<int>(
      (txn) => _insertOrReviveJunction(
        txn,
        table: 'paket_detail_item',
        parentTable: 'master_paket',
        parentCol: 'paket_id',
        parentId: detail.paketId,
        childTable: 'master_item',
        childCol: 'item_id',
        childId: detail.itemId,
      ),
    );
  }

  Future<List<PaketDetailItemModel>> getPaketDetailItems(int paketId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'paket_detail_item',
      where: 'paket_id = ? AND deleted_at IS NULL',
      whereArgs: [paketId],
    );
    return List.generate(
      maps.length,
      (i) => PaketDetailItemModel.fromMap(maps[i]),
    );
  }

  Future<int> deletePaketDetailItem(int id) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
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
        AND d.deleted_at IS NULL
        AND i.deleted_at IS NULL
        AND v.deleted_at IS NULL
    ''';
    return await db.rawQuery(query, [paketId]);
  }

  // --- CRUD paket_detail_paket_vendor ---
  Future<int> insertPaketDetailPaketVendor(Map<String, dynamic> detail) async {
    Database db = await instance.database;
    final int paketId = detail['paket_id'] as int;
    final int paketVendorId = detail['paket_vendor_id'] as int;
    return await db.transaction<int>(
      (txn) => _insertOrReviveJunction(
        txn,
        table: 'paket_detail_paket_vendor',
        parentTable: 'master_paket',
        parentCol: 'paket_id',
        parentId: paketId,
        childTable: 'master_paket_vendor',
        childCol: 'paket_vendor_id',
        childId: paketVendorId,
      ),
    );
  }

  Future<int> deletePaketDetailPaketVendor(int id) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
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
        AND d.deleted_at IS NULL
        AND pv.deleted_at IS NULL
        AND v.deleted_at IS NULL
    ''';
    return await db.rawQuery(query, [paketId]);
  }

  // --- CRUD master_item ---
  Future<int> insertItem(ItemModel item) async {
    Database db = await instance.database;
    return await db.insert(
      'master_item',
      _prepareStandardInsertMap(item.toMap()),
    );
  }

  Future<ItemModel?> getItemById(int id) async {
    Database db = await instance.database;
    final maps = await db.query(
      'master_item',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) return ItemModel.fromMap(maps.first);
    return null;
  }

  Future<List<ItemModel>> getItemList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'master_item',
      where: 'deleted_at IS NULL',
    );
    return List.generate(maps.length, (i) => ItemModel.fromMap(maps[i]));
  }

  Future<List<ItemModel>> getItemsByVendor(int vendorId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'master_item',
      where: 'vendor_id = ? AND deleted_at IS NULL',
      whereArgs: [vendorId],
    );
    return List.generate(maps.length, (i) => ItemModel.fromMap(maps[i]));
  }

  Future<int> updateItem(ItemModel item) async {
    Database db = await instance.database;
    return await db.update(
      'master_item',
      _prepareUpdateMap(item.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteItem(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>(
      (txn) => _softDeleteItemInTxn(txn, id, ts),
    );
  }

  // --- CRUD acara ---
  Future<int> insertAcara(AcaraModel acara) async {
    Database db = await instance.database;
    return await db.insert(
      'acara',
      _prepareStandardInsertMap(acara.toMap()),
    );
  }

  Future<List<Map<String, dynamic>>> getAcaraListWithKlien() async {
    Database db = await instance.database;
    final String query = '''
      SELECT a.*, k.nama_pria, k.nama_wanita,
        COALESCE((SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = a.id AND deleted_at IS NULL), 0) AS total_dibayar
      FROM acara a 
      JOIN master_klien k ON a.klien_id = k.id
      WHERE a.deleted_at IS NULL AND k.deleted_at IS NULL
    ''';
    return await db.rawQuery(query);
  }

  /// Lightweight read-only query for Kalender Event (excludes all monetary columns).
  Future<List<Map<String, dynamic>>> getCalendarWoAcaraRows() async {
    final Database db = await instance.database;
    const String query = '''
      SELECT
        a.id,
        a.tanggal_acara,
        a.waktu_acara,
        a.tempat_acara,
        k.nama_pria,
        k.nama_wanita
      FROM acara a
      JOIN master_klien k ON a.klien_id = k.id
      WHERE a.deleted_at IS NULL AND k.deleted_at IS NULL
    ''';
    return await db.rawQuery(query);
  }

  Future<AcaraModel?> getAcaraById(int id) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'acara',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) return AcaraModel.fromMap(maps.first);
    return null;
  }

  Future<int> updateAcara(AcaraModel acara) async {
    Database db = await instance.database;
    return await db.update(
      'acara',
      _prepareUpdateMap(acara.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [acara.id],
    );
  }

  Future<int> deleteAcara(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>(
      (txn) => _softDeleteAcaraInTxn(txn, id, ts),
    );
  }

  // --- CRUD acara_detail_item ---
  Future<int> insertAcaraDetailItem(AcaraDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.insert(
      'acara_detail_item',
      _prepareStandardInsertMap(detail.toMap()),
    );
  }

  Future<List<AcaraDetailItemModel>> getAcaraDetailItems(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'acara_detail_item',
      where: 'acara_id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
    );
    return List.generate(
      maps.length,
      (i) => AcaraDetailItemModel.fromMap(maps[i]),
    );
  }

  Future<int> deleteAcaraDetailItem(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>((txn) async {
      final rows = await txn.query(
        'acara_detail_item',
        columns: ['acara_id', 'paket_vendor_ref_id', 'is_paket_parent'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return 0;

      final row = rows.first;
      final bool isParent = ((row['is_paket_parent'] as int?) ?? 0) == 1;
      final int? paketVendorRefId = row['paket_vendor_ref_id'] as int?;
      final int acaraId = row['acara_id'] as int;

      if (isParent && paketVendorRefId != null) {
        return await _softDeleteWhere(
          txn,
          'acara_detail_item',
          where: 'acara_id = ? AND paket_vendor_ref_id = ?',
          whereArgs: [acaraId, paketVendorRefId],
          timestamp: ts,
        );
      }

      return await _softDeleteWhere(
        txn,
        'acara_detail_item',
        where: 'id = ?',
        whereArgs: [id],
        timestamp: ts,
      );
    });
  }

  Future<int> updateAcaraDetailItem(AcaraDetailItemModel detail) async {
    Database db = await instance.database;
    return await db.update(
      'acara_detail_item',
      _prepareUpdateMap(detail.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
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
      final String ts = nowIsoUtc();
      final existingItems = await txn.rawQuery(
        'SELECT id FROM master_item WHERE vendor_id = ? AND LOWER(TRIM(nama_item)) = ? AND deleted_at IS NULL LIMIT 1',
        [vendorId, trimmedName.toLowerCase()],
      );
      final int resolvedItemId;
      if (existingItems.isNotEmpty) {
        resolvedItemId = existingItems.first['id'] as int;
      } else {
        resolvedItemId = await txn.insert(
          'master_item',
          _prepareStandardInsertMap({
            'vendor_id': vendorId,
            'nama_item': trimmedName,
            'harga_dasar': 0,
            'harga_collab': 0,
            'harga_publish': 0,
          }, timestamp: ts),
        );
      }

      final cleanSatuan = satuan?.trim().isNotEmpty == true
          ? satuan!.trim()
          : null;
      final cleanCatatan = catatanItem?.trim().isNotEmpty == true
          ? catatanItem!.trim()
          : null;

      await txn.update(
        'acara_detail_item',
        _prepareUpdateMap({
          'item_id': resolvedItemId,
          'harga_deal': 0,
          'harga_collab': 0,
          'harga_publish': 0,
          'paket_vendor_ref_id': existingDetail.paketVendorRefId,
          'is_paket_parent': 0,
          'kuantitas': kuantitas,
          'satuan': cleanSatuan,
          'catatan_item': cleanCatatan,
        }, timestamp: ts),
        where: 'id = ? AND deleted_at IS NULL',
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
    final String ts = nowIsoUtc();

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
        'SELECT kategori FROM master_vendor WHERE LOWER(TRIM(kategori)) = ? AND deleted_at IS NULL LIMIT 1',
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
        'SELECT id FROM master_vendor WHERE LOWER(TRIM(nama_vendor)) = ? AND LOWER(TRIM(kategori)) = ? AND deleted_at IS NULL LIMIT 1',
        [trimmedVendor.toLowerCase(), resolvedKategori.toLowerCase()],
      );
      if (existingVendorRows.isNotEmpty) {
        vendorId = existingVendorRows.first['id'] as int;
      } else {
        vendorId = await txn.insert(
          'master_vendor',
          _prepareStandardInsertMap({
            'nama_vendor': trimmedVendor,
            'kategori': resolvedKategori,
          }, timestamp: ts),
        );
      }
    }

    Future<int> resolveOrCreateZeroPriceItem(String rawItemName) async {
      final trimmedItem = rawItemName.trim();
      final existingItems = await txn.rawQuery(
        'SELECT id FROM master_item WHERE vendor_id = ? AND LOWER(TRIM(nama_item)) = ? AND deleted_at IS NULL LIMIT 1',
        [vendorId, trimmedItem.toLowerCase()],
      );
      if (existingItems.isNotEmpty) {
        return existingItems.first['id'] as int;
      }
      return await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vendorId,
          'nama_item': trimmedItem,
          'harga_dasar': 0,
          'harga_collab': 0,
          'harga_publish': 0,
        }, timestamp: ts),
      );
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

      paketVendorId = await txn.insert(
        'master_paket_vendor',
        _prepareStandardInsertMap({
          'vendor_id': vendorId,
          'nama_paket_vendor': trimmedPaket,
          'harga_collab': hargaCollab,
          'harga_publish': hargaPublish,
        }, timestamp: ts),
      );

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
          await _insertOrReviveJunction(
            txn,
            table: 'paket_vendor_detail',
            parentTable: 'master_paket_vendor',
            parentCol: 'paket_vendor_id',
            parentId: paketVendorId,
            childTable: 'master_item',
            childCol: 'item_id',
            childId: resolvedItemId,
            extraCols: {
              'kuantitas': draft.kuantitas,
              'satuan': cleanSatuan,
            },
            ignoreIfActive: true,
          );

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
    final String ts = nowIsoUtc();
    final cleanParentSatuan = satuan?.trim().isNotEmpty == true
        ? satuan!.trim()
        : null;
    final cleanCatatan = catatanItem?.trim().isNotEmpty == true
        ? catatanItem!.trim()
        : null;

    await txn.insert(
      'acara_detail_item',
      _prepareStandardInsertMap({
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
      }, timestamp: ts),
    );

    for (final child in childEntries) {
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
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
        }, timestamp: ts),
      );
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
          where:
              'acara_id = ? AND paket_vendor_ref_id = ? AND deleted_at IS NULL',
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
        'SELECT id FROM master_paket WHERE LOWER(TRIM(nama_paket)) = ? AND deleted_at IS NULL LIMIT 1',
        [trimmedNama.toLowerCase()],
      );
      if (existingPakets.isNotEmpty) {
        throw DuplicatePaketWoNameException(trimmedNama);
      }

      final int hargaPaketWo = drafts.fold(
        0,
        (sum, d) => sum + (d.hargaPublish * d.kuantitas),
      );

      final int paketWoId = await txn.insert(
        'master_paket',
        _prepareStandardInsertMap({
          'nama_paket': trimmedNama,
          'harga_paket': hargaPaketWo,
        }),
      );

      final existingAcaraRows = await txn.query(
        'acara_detail_item',
        columns: ['paket_vendor_ref_id'],
        where:
            'acara_id = ? AND paket_vendor_ref_id IS NOT NULL AND deleted_at IS NULL',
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
          await _insertOrReviveJunction(
            txn,
            table: 'paket_detail_paket_vendor',
            parentTable: 'master_paket',
            parentCol: 'paket_id',
            parentId: paketWoId,
            childTable: 'master_paket_vendor',
            childCol: 'paket_vendor_id',
            childId: resolved.paketVendorId,
            ignoreIfActive: true,
          );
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
      final String ts = nowIsoUtc();
      final currentAcaraRows = await txn.query(
        'acara_detail_item',
        columns: ['item_id', 'paket_vendor_ref_id'],
        where: 'acara_id = ? AND deleted_at IS NULL',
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
          AND d.deleted_at IS NULL
          AND pv.deleted_at IS NULL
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
          where: 'paket_vendor_id = ? AND deleted_at IS NULL',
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
          AND d.deleted_at IS NULL
          AND i.deleted_at IS NULL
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

        await txn.insert(
          'acara_detail_item',
          _prepareStandardInsertMap({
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
          }, timestamp: ts),
        );
        addedCount++;
      }

      return (addedCount: addedCount, skippedCount: skippedCount);
    });
  }

  // --- CRUD riwayat_termin ---
  Future<int> insertTermin(TerminModel termin) async {
    Database db = await instance.database;
    return await db.insert(
      'riwayat_termin',
      _prepareStandardInsertMap(termin.toMap()),
    );
  }

  Future<List<TerminModel>> getTerminList(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'riwayat_termin',
      where: 'acara_id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
    );
    return List.generate(maps.length, (i) => TerminModel.fromMap(maps[i]));
  }

  Future<int> getTotalDibayar(int acaraId) async {
    Database db = await instance.database;
    var result = await db.rawQuery(
      'SELECT SUM(nominal) FROM riwayat_termin WHERE acara_id = ? AND deleted_at IS NULL',
      [acaraId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> updateTermin(TerminModel termin) async {
    Database db = await instance.database;
    return await db.update(
      'riwayat_termin',
      _prepareUpdateMap({
        'nominal': termin.nominal,
        'tanggal_bayar': termin.tanggalBayar.toIso8601String(),
        'keterangan': termin.keterangan,
      }),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [termin.id],
    );
  }

  Future<int> deleteTermin(int id) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
      'riwayat_termin',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD buku_tamu ---
  Future<int> insertTamu(TamuModel tamu) async {
    Database db = await instance.database;
    return await db.insert(
      'buku_tamu',
      _prepareStandardInsertMap(tamu.toMap()),
    );
  }

  Future<List<TamuModel>> getTamuByAcaraId(int acaraId) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'buku_tamu',
      where: 'acara_id = ? AND deleted_at IS NULL',
      whereArgs: [acaraId],
    );
    return List.generate(maps.length, (i) => TamuModel.fromMap(maps[i]));
  }

  Future<List<TamuModel>> searchTamu(int acaraId, String query) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'buku_tamu',
      where: 'acara_id = ? AND nama_tamu LIKE ? AND deleted_at IS NULL',
      whereArgs: [acaraId, '%$query%'],
    );
    return List.generate(maps.length, (i) => TamuModel.fromMap(maps[i]));
  }

  Future<int> updateTamu(TamuModel tamu) async {
    Database db = await instance.database;
    return await db.update(
      'buku_tamu',
      _prepareUpdateMap(tamu.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [tamu.id],
    );
  }

  Future<int> deleteTamu(int id) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
      'buku_tamu',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- CRUD master_paket_vendor ---
  Future<int> insertPaketVendor(Map<String, dynamic> paket) async {
    Database db = await instance.database;
    return await db.insert(
      'master_paket_vendor',
      _prepareStandardInsertMap(paket),
    );
  }

  Future<List<Map<String, dynamic>>> getPaketVendorList() async {
    Database db = await instance.database;
    return await db.query(
      'master_paket_vendor',
      where: 'deleted_at IS NULL',
    );
  }

  Future<List<Map<String, dynamic>>> getPaketVendorsByVendor(
    int vendorId,
  ) async {
    Database db = await instance.database;
    return await db.query(
      'master_paket_vendor',
      where: 'vendor_id = ? AND deleted_at IS NULL',
      whereArgs: [vendorId],
    );
  }

  Future<int> updatePaketVendor(Map<String, dynamic> paket) async {
    Database db = await instance.database;
    return await db.update(
      'master_paket_vendor',
      _prepareUpdateMap(paket),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [paket['id']],
    );
  }

  Future<int> deletePaketVendor(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>(
      (txn) => _softDeletePaketVendorInTxn(txn, id, ts),
    );
  }

  // --- CRUD paket_vendor_detail ---
  Future<int> insertPaketVendorDetail(Map<String, dynamic> detail) async {
    Database db = await instance.database;
    final int paketVendorId = detail['paket_vendor_id'] as int;
    final int itemId = detail['item_id'] as int;
    final extraCols = <String, dynamic>{
      if (detail.containsKey('kuantitas')) 'kuantitas': detail['kuantitas'],
      if (detail.containsKey('satuan')) 'satuan': detail['satuan'],
    };
    return await db.transaction<int>(
      (txn) => _insertOrReviveJunction(
        txn,
        table: 'paket_vendor_detail',
        parentTable: 'master_paket_vendor',
        parentCol: 'paket_vendor_id',
        parentId: paketVendorId,
        childTable: 'master_item',
        childCol: 'item_id',
        childId: itemId,
        extraCols: extraCols,
      ),
    );
  }

  Future<List<Map<String, dynamic>>> getPaketVendorDetails(
    int paketVendorId,
  ) async {
    Database db = await instance.database;
    return await db.query(
      'paket_vendor_detail',
      where: 'paket_vendor_id = ? AND deleted_at IS NULL',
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
        AND pvd.deleted_at IS NULL
        AND i.deleted_at IS NULL
    ''';
    return await db.rawQuery(query, [paketVendorId]);
  }

  Future<int> deletePaketVendorDetail(int id) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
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
      _prepareUpdateMap({'kuantitas': kuantitas, 'satuan': satuan}),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
  }

  // --- CRUD pengaturan_wo ---
  Future<Map<String, dynamic>?> getPengaturanWo() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'pengaturan_wo',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [1],
    );
    if (maps.isNotEmpty) return maps.first;
    return null;
  }

  Future<int> updatePengaturanWo(Map<String, dynamic> data) async {
    Database db = await instance.database;
    return await db.transaction<int>((txn) async {
      final existing = await txn.query(
        'pengaturan_wo',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (existing.isEmpty) {
        return await txn.insert(
          'pengaturan_wo',
          _prepareStandardInsertMap(
            {...data, 'id': 1},
            fixedUuid: kPengaturanWoUuid,
          ),
        );
      }
      final payload = _prepareUpdateMap(data)..['deleted_at'] = null;
      return await txn.update(
        'pengaturan_wo',
        payload,
        where: 'id = ?',
        whereArgs: [1],
      );
    });
  }

  // --- SEEDER ---
  Future<void> seedDummyData() async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();

    await db.transaction((txn) async {
      // 1. Vendors
      int vCatering = await txn.insert(
        'master_vendor',
        _prepareStandardInsertMap({
          'nama_vendor': 'Berkah Catering Tegal',
          'kategori': 'Catering',
        }, timestamp: ts),
      );
      int vMua = await txn.insert(
        'master_vendor',
        _prepareStandardInsertMap({
          'nama_vendor': 'Sanggar Rias Ayu',
          'kategori': 'MUA',
        }, timestamp: ts),
      );
      int vDekor = await txn.insert(
        'master_vendor',
        _prepareStandardInsertMap({
          'nama_vendor': 'Indah Decoration',
          'kategori': 'Dekorasi',
        }, timestamp: ts),
      );
      int vDokter = await txn.insert(
        'master_vendor',
        _prepareStandardInsertMap({
          'nama_vendor': 'Lens Studio',
          'kategori': 'Dokumentasi',
        }, timestamp: ts),
      );
      int vEntertain = await txn.insert(
        'master_vendor',
        _prepareStandardInsertMap({
          'nama_vendor': 'Harmony Entertainment',
          'kategori': 'Entertainment',
        }, timestamp: ts),
      );

      // 2. Items
      int iCatering1 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vCatering,
          'nama_item': 'Paket Buffet 500 Pax',
          'harga_dasar': 22000000,
          'harga_collab': 22000000,
          'harga_publish': 27500000,
        }, timestamp: ts),
      );
      int iCatering2 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vCatering,
          'nama_item': 'Paket Pondohan 300 Pax',
          'harga_dasar': 15000000,
          'harga_collab': 15000000,
          'harga_publish': 18000000,
        }, timestamp: ts),
      );
      int iMua1 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vMua,
          'nama_item': 'Rias Pengantin Adat Jawa',
          'harga_dasar': 5000000,
          'harga_collab': 5000000,
          'harga_publish': 7500000,
        }, timestamp: ts),
      );
      int iMua2 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vMua,
          'nama_item': 'Rias Pengantin Modern',
          'harga_dasar': 4000000,
          'harga_collab': 4000000,
          'harga_publish': 6000000,
        }, timestamp: ts),
      );
      int iDekor1 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vDekor,
          'nama_item': 'Dekorasi Pelaminan Gold',
          'harga_dasar': 12000000,
          'harga_collab': 12000000,
          'harga_publish': 16000000,
        }, timestamp: ts),
      );
      int iDekor2 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vDekor,
          'nama_item': 'Dekorasi Tenda & Kursi',
          'harga_dasar': 8000000,
          'harga_collab': 8000000,
          'harga_publish': 10000000,
        }, timestamp: ts),
      );
      int iDokter1 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vDokter,
          'nama_item': 'Foto + Video Full Day',
          'harga_dasar': 7000000,
          'harga_collab': 7000000,
          'harga_publish': 9500000,
        }, timestamp: ts),
      );
      int iEntertain1 = await txn.insert(
        'master_item',
        _prepareStandardInsertMap({
          'vendor_id': vEntertain,
          'nama_item': 'Sound System + MC',
          'harga_dasar': 5000000,
          'harga_collab': 5000000,
          'harga_publish': 7000000,
        }, timestamp: ts),
      );

      // 3. Klien
      int k1 = await txn.insert(
        'master_klien',
        _prepareStandardInsertMap({
          'nama_pria': 'Ade Firmansyah',
          'nama_wanita': 'Maulidya Zahra',
          'kontak': '081234567890',
          'alamat': 'Jl. Kapten Sudibyo No. 12, Tegal',
        }, timestamp: ts),
      );
      int k2 = await txn.insert(
        'master_klien',
        _prepareStandardInsertMap({
          'nama_pria': 'Rizky Pratama',
          'nama_wanita': 'Siti Nurhaliza',
          'kontak': '085298765432',
          'alamat': 'Jl. Gajah Mada No. 45, Slawi',
        }, timestamp: ts),
      );
      int k3 = await txn.insert(
        'master_klien',
        _prepareStandardInsertMap({
          'nama_pria': 'Budi Santoso',
          'nama_wanita': 'Sita Ramadhani',
          'kontak': '087712345678',
          'alamat': 'Jl. Ahmad Yani No. 78, Brebes',
        }, timestamp: ts),
      );

      // 4. Acara
      int a1 = await txn.insert(
        'acara',
        _prepareStandardInsertMap({
          'klien_id': k1,
          'tanggal_acara': '2026-09-20',
          'waktu_acara': '07.00-14.00 WIB',
          'tempat_acara': 'Gedung Serbaguna Tegal',
          'total_biaya': 0,
          'status_lunas': 0,
          'margin_wo': 10,
          'tipe_margin': 'persentase',
        }, timestamp: ts),
      );
      int a2 = await txn.insert(
        'acara',
        _prepareStandardInsertMap({
          'klien_id': k2,
          'tanggal_acara': '2026-10-15',
          'waktu_acara': '10.00-17.00 WIB',
          'tempat_acara': 'Pendopo Kabupaten Slawi',
          'total_biaya': 0,
          'status_lunas': 0,
          'margin_wo': 5000000,
          'tipe_margin': 'nominal',
        }, timestamp: ts),
      );
      int a3 = await txn.insert(
        'acara',
        _prepareStandardInsertMap({
          'klien_id': k3,
          'tanggal_acara': '2026-11-08',
          'waktu_acara': '15.00-21.00 WIB',
          'tempat_acara': 'Hotel Grand Dian Brebes',
          'total_biaya': 0,
          'status_lunas': 0,
          'margin_wo': 15,
          'tipe_margin': 'persentase',
        }, timestamp: ts),
      );

      // 5. Acara Detail Items
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a1,
          'item_id': iCatering1,
          'harga_deal': 27500000,
          'harga_collab': 22000000,
          'harga_publish': 27500000,
        }, timestamp: ts),
      );
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a1,
          'item_id': iMua1,
          'harga_deal': 7500000,
          'harga_collab': 5000000,
          'harga_publish': 7500000,
        }, timestamp: ts),
      );
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a1,
          'item_id': iDekor1,
          'harga_deal': 16000000,
          'harga_collab': 12000000,
          'harga_publish': 16000000,
        }, timestamp: ts),
      );
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a1,
          'item_id': iDokter1,
          'harga_deal': 9500000,
          'harga_collab': 7000000,
          'harga_publish': 9500000,
        }, timestamp: ts),
      );

      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a2,
          'item_id': iCatering2,
          'harga_deal': 18000000,
          'harga_collab': 15000000,
          'harga_publish': 18000000,
        }, timestamp: ts),
      );
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a2,
          'item_id': iMua2,
          'harga_deal': 6000000,
          'harga_collab': 4000000,
          'harga_publish': 6000000,
        }, timestamp: ts),
      );
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a2,
          'item_id': iDekor2,
          'harga_deal': 10000000,
          'harga_collab': 8000000,
          'harga_publish': 10000000,
        }, timestamp: ts),
      );

      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a3,
          'item_id': iCatering1,
          'harga_deal': 27500000,
          'harga_collab': 22000000,
          'harga_publish': 27500000,
          'kuantitas': 1,
        }, timestamp: ts),
      );
      await txn.insert(
        'acara_detail_item',
        _prepareStandardInsertMap({
          'acara_id': a3,
          'item_id': iEntertain1,
          'harga_deal': 7000000,
          'harga_collab': 5000000,
          'harga_publish': 7000000,
          'kuantitas': 1,
        }, timestamp: ts),
      );

      // 6. Termin
      await txn.insert(
        'riwayat_termin',
        _prepareStandardInsertMap({
          'acara_id': a1,
          'nominal': 10000000,
          'tanggal_bayar': '2026-08-01T10:00:00.000',
          'keterangan': 'DP Awal',
        }, timestamp: ts),
      );
      await txn.insert(
        'riwayat_termin',
        _prepareStandardInsertMap({
          'acara_id': a2,
          'nominal': 15000000,
          'tanggal_bayar': '2026-08-10T11:00:00.000',
          'keterangan': 'DP Awal',
        }, timestamp: ts),
      );
      await txn.insert(
        'riwayat_termin',
        _prepareStandardInsertMap({
          'acara_id': a2,
          'nominal': 5000000,
          'tanggal_bayar': '2026-09-05T12:00:00.000',
          'keterangan': 'Termin 2',
        }, timestamp: ts),
      );

      // 7. Pengaturan WO
      final List<Map<String, dynamic>> maps = await txn.query(
        'pengaturan_wo',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [1],
      );
      if (maps.isNotEmpty) {
        if (maps.first['bank_name'] == null ||
            (maps.first['bank_name'] as String).isEmpty) {
          await txn.update(
            'pengaturan_wo',
            _prepareUpdateMap({
              'bank_name': 'Bank BRI',
              'bank_account_number': '179201013908500',
              'bank_account_name': 'AQILATUN ZULFA',
              'syarat_ketentuan':
                  '1. DP minimal 30% dari total biaya.\n2. Pelunasan paling lambat H-7 sebelum hari H.\n3. Pembatalan sepihak akan dikenakan potongan 50% dari DP.',
            }, timestamp: ts),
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
    return await db.insert(
      'usher_acara',
      _prepareStandardInsertMap(acara.toMap()),
    );
  }

  Future<List<UsherAcaraModel>> getUsherAcaraList() async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usher_acara',
      where: 'deleted_at IS NULL',
    );
    return List.generate(maps.length, (i) => UsherAcaraModel.fromMap(maps[i]));
  }

  Future<UsherAcaraModel?> getUsherAcaraById(int id) async {
    Database db = await instance.database;
    final maps = await db.query(
      'usher_acara',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) return UsherAcaraModel.fromMap(maps.first);
    return null;
  }

  Future<int> updateUsherAcara(UsherAcaraModel acara) async {
    Database db = await instance.database;
    return await db.update(
      'usher_acara',
      _prepareUpdateMap(acara.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [acara.id],
    );
  }

  Future<int> deleteUsherAcara(int id) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    return await db.transaction<int>((txn) async {
      await _softDeleteWhere(
        txn,
        'usher_tamu',
        where: 'id_acara = ?',
        whereArgs: [id],
        timestamp: ts,
      );
      return await _softDeleteWhere(
        txn,
        'usher_acara',
        where: 'id = ?',
        whereArgs: [id],
        timestamp: ts,
      );
    });
  }

  Future<void> updateStatusPdf(int idAcara) async {
    Database db = await instance.database;
    await db.update(
      'usher_acara',
      _prepareUpdateMap({'status_pdf': 1}),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [idAcara],
    );
  }

  // --- CRUD usher_tamu ---
  Future<int> insertUsherTamu(UsherTamuModel tamu) async {
    Database db = await instance.database;
    return await db.insert(
      'usher_tamu',
      _prepareStandardInsertMap(tamu.toMap()),
    );
  }

  Future<List<UsherTamuModel>> getUsherTamuByAcaraId(int idAcara) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usher_tamu',
      where: 'id_acara = ? AND deleted_at IS NULL',
      whereArgs: [idAcara],
    );
    return List.generate(maps.length, (i) => UsherTamuModel.fromMap(maps[i]));
  }

  Future<List<UsherTamuModel>> searchUsherTamu(
    int idAcara,
    String query,
  ) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'usher_tamu',
      where: 'id_acara = ? AND nama LIKE ? AND deleted_at IS NULL',
      whereArgs: [idAcara, '%$query%'],
    );
    return List.generate(maps.length, (i) => UsherTamuModel.fromMap(maps[i]));
  }

  Future<int> updateUsherTamu(UsherTamuModel tamu) async {
    Database db = await instance.database;
    return await db.update(
      'usher_tamu',
      _prepareUpdateMap(tamu.toMap()),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [tamu.id],
    );
  }

  Future<int> deleteUsherTamu(int id) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
      'usher_tamu',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> batchInsertUsherTamu(List<UsherTamuModel> tamuList) async {
    Database db = await instance.database;
    final String ts = nowIsoUtc();
    await db.transaction((txn) async {
      for (final tamu in tamuList) {
        await txn.insert(
          'usher_tamu',
          _prepareStandardInsertMap(tamu.toMap(), timestamp: ts),
        );
      }
    });
  }

  Future<void> replaceUsherTamuByAcara(
    int idAcara,
    List<UsherTamuModel> incomingList,
  ) async {
    final Database db = await instance.database;
    final String ts = nowIsoUtc();

    await db.transaction((txn) async {
      final existingRows = await txn.query(
        'usher_tamu',
        where: 'id_acara = ?',
        whereArgs: [idAcara],
        orderBy: 'CASE WHEN deleted_at IS NULL THEN 0 ELSE 1 END, id ASC',
      );

      final Map<String, List<Map<String, dynamic>>> bucketsByName = {};
      for (final row in existingRows) {
        final normName = ((row['nama'] as String?) ?? '').trim().toLowerCase();
        bucketsByName.putIfAbsent(normName, () => []).add(row);
      }

      final Set<int> retainedIds = {};

      for (final incoming in incomingList) {
        final normName = incoming.nama.trim().toLowerCase();
        final bucket = bucketsByName[normName];
        final matched = (bucket != null && bucket.isNotEmpty)
            ? bucket.removeAt(0)
            : null;

        if (matched != null) {
          final int existingId = matched['id'] as int;
          retainedIds.add(existingId);

          final bool wasDeleted = matched['deleted_at'] != null;
          final String oldNama = (matched['nama'] as String?) ?? '';
          final int oldRombongan = (matched['rombongan'] as int?) ?? 1;
          final String oldCategory =
              (matched['guest_category'] as String?) ?? 'Reguler';

          if (wasDeleted ||
              oldNama != incoming.nama ||
              oldRombongan != incoming.rombongan ||
              oldCategory != incoming.guestCategory) {
            await txn.update(
              'usher_tamu',
              {
                'nama': incoming.nama,
                'rombongan': incoming.rombongan,
                'guest_category': incoming.guestCategory,
                'deleted_at': null,
                'updated_at': ts,
                'is_synced': 0,
              },
              where: 'id = ?',
              whereArgs: [existingId],
            );
            _notifyLocalMutation();
          }
        } else {
          await txn.insert(
            'usher_tamu',
            _prepareStandardInsertMap(incoming.toMap(), timestamp: ts),
          );
        }
      }

      for (final row in existingRows) {
        final int rowId = row['id'] as int;
        if (row['deleted_at'] == null && !retainedIds.contains(rowId)) {
          await _softDeleteWhere(
            txn,
            'usher_tamu',
            where: 'id = ?',
            whereArgs: [rowId],
            timestamp: ts,
          );
        }
      }
    });
  }

  Future<int> deleteSemuaTamuByAcara(int idAcara) async {
    Database db = await instance.database;
    return await _softDeleteWhere(
      db,
      'usher_tamu',
      where: 'id_acara = ?',
      whereArgs: [idAcara],
    );
  }

  Future<int> updateUsherTamuFoto(int id, String fotoPath) async {
    Database db = await instance.database;
    return await db.update(
      'usher_tamu',
      _prepareUpdateMap({'foto_path': fotoPath}),
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
  }
}
