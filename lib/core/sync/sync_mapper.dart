import 'package:flutter/foundation.dart';
import 'package:npt_mobile/core/utils/sync_meta.dart';

class SyncFkSpec {
  final String localCol;
  final String remoteCol;
  final String referencedTable;
  final bool nullable;

  const SyncFkSpec({
    required this.localCol,
    required this.remoteCol,
    required this.referencedTable,
    this.nullable = false,
  });
}

class SyncJunctionSpec {
  final String parentLocalCol;
  final String childLocalCol;

  const SyncJunctionSpec({
    required this.parentLocalCol,
    required this.childLocalCol,
  });
}

class SyncTableSpec {
  final String table;
  final List<String> businessColumns;
  final List<SyncFkSpec> foreignKeys;
  final Set<String> integerColumns;
  final SyncJunctionSpec? junction;

  const SyncTableSpec({
    required this.table,
    required this.businessColumns,
    this.foreignKeys = const [],
    this.integerColumns = const {},
    this.junction,
  });
}

class MappedLocalRow {
  final String uuid;
  final String updatedAt;
  final String? deletedAt;
  final Map<String, dynamic> columns;

  const MappedLocalRow({
    required this.uuid,
    required this.updatedAt,
    required this.deletedAt,
    required this.columns,
  });
}

/// Explicit 1:1 schema & FK translator between local SQLite (shadow UUID + integer FKs)
/// and Cloudflare D1 (`sync_worker/migrations/0001_init.sql` Pure-UUID schema).
class SyncMapper {
  SyncMapper._();

  static const Map<String, SyncTableSpec> tableSpecs = {
    // ---------------- TIER 0 ----------------
    'pengaturan_wo': SyncTableSpec(
      table: 'pengaturan_wo',
      businessColumns: [
        'bank_name',
        'bank_account_number',
        'bank_account_name',
        'syarat_ketentuan',
        'kalimat_terimakasih',
        'nama_diskon',
      ],
    ),
    'master_klien': SyncTableSpec(
      table: 'master_klien',
      businessColumns: [
        'nama_pria',
        'nama_wanita',
        'kontak',
        'alamat',
      ],
    ),
    'master_vendor': SyncTableSpec(
      table: 'master_vendor',
      businessColumns: [
        'nama_vendor',
        'kategori',
      ],
    ),
    'master_paket': SyncTableSpec(
      table: 'master_paket',
      businessColumns: [
        'nama_paket',
        'harga_paket',
      ],
      integerColumns: {'harga_paket'},
    ),
    'usher_acara': SyncTableSpec(
      table: 'usher_acara',
      businessColumns: [
        'nama_klien',
        'tanggal',
        'tempat',
        'status_pdf',
        'use_photo',
      ],
      integerColumns: {'status_pdf', 'use_photo'},
    ),

    // ---------------- TIER 1 ----------------
    'master_item': SyncTableSpec(
      table: 'master_item',
      businessColumns: [
        'nama_item',
        'harga_dasar',
        'harga_collab',
        'harga_publish',
      ],
      integerColumns: {'harga_dasar', 'harga_collab', 'harga_publish'},
      foreignKeys: [
        SyncFkSpec(
          localCol: 'vendor_id',
          remoteCol: 'vendor_uuid',
          referencedTable: 'master_vendor',
        ),
      ],
    ),
    'master_paket_vendor': SyncTableSpec(
      table: 'master_paket_vendor',
      businessColumns: [
        'nama_paket_vendor',
        'harga_collab',
        'harga_publish',
      ],
      integerColumns: {'harga_collab', 'harga_publish'},
      foreignKeys: [
        SyncFkSpec(
          localCol: 'vendor_id',
          remoteCol: 'vendor_uuid',
          referencedTable: 'master_vendor',
        ),
      ],
    ),
    'acara': SyncTableSpec(
      table: 'acara',
      businessColumns: [
        'tanggal_acara',
        'waktu_acara',
        'tempat_acara',
        'total_biaya',
        'status_lunas',
        'margin_wo',
        'tipe_margin',
      ],
      integerColumns: {'total_biaya', 'status_lunas', 'margin_wo'},
      foreignKeys: [
        SyncFkSpec(
          localCol: 'klien_id',
          remoteCol: 'klien_uuid',
          referencedTable: 'master_klien',
        ),
        SyncFkSpec(
          localCol: 'master_paket_id',
          remoteCol: 'master_paket_uuid',
          referencedTable: 'master_paket',
          nullable: true,
        ),
      ],
    ),

    // ---------------- TIER 2 ----------------
    'paket_vendor_detail': SyncTableSpec(
      table: 'paket_vendor_detail',
      businessColumns: [
        'kuantitas',
        'satuan',
      ],
      integerColumns: {'kuantitas'},
      foreignKeys: [
        SyncFkSpec(
          localCol: 'paket_vendor_id',
          remoteCol: 'paket_vendor_uuid',
          referencedTable: 'master_paket_vendor',
        ),
        SyncFkSpec(
          localCol: 'item_id',
          remoteCol: 'item_uuid',
          referencedTable: 'master_item',
        ),
      ],
      junction: SyncJunctionSpec(
        parentLocalCol: 'paket_vendor_id',
        childLocalCol: 'item_id',
      ),
    ),
    'paket_detail_item': SyncTableSpec(
      table: 'paket_detail_item',
      businessColumns: [],
      foreignKeys: [
        SyncFkSpec(
          localCol: 'paket_id',
          remoteCol: 'paket_uuid',
          referencedTable: 'master_paket',
        ),
        SyncFkSpec(
          localCol: 'item_id',
          remoteCol: 'item_uuid',
          referencedTable: 'master_item',
        ),
      ],
      junction: SyncJunctionSpec(
        parentLocalCol: 'paket_id',
        childLocalCol: 'item_id',
      ),
    ),
    'paket_detail_paket_vendor': SyncTableSpec(
      table: 'paket_detail_paket_vendor',
      businessColumns: [],
      foreignKeys: [
        SyncFkSpec(
          localCol: 'paket_id',
          remoteCol: 'paket_uuid',
          referencedTable: 'master_paket',
        ),
        SyncFkSpec(
          localCol: 'paket_vendor_id',
          remoteCol: 'paket_vendor_uuid',
          referencedTable: 'master_paket_vendor',
        ),
      ],
      junction: SyncJunctionSpec(
        parentLocalCol: 'paket_id',
        childLocalCol: 'paket_vendor_id',
      ),
    ),
    'acara_detail_item': SyncTableSpec(
      table: 'acara_detail_item',
      businessColumns: [
        'harga_deal',
        'harga_collab',
        'harga_publish',
        'is_paket_parent',
        'kuantitas',
        'satuan',
        'catatan_item',
      ],
      integerColumns: {
        'harga_deal',
        'harga_collab',
        'harga_publish',
        'is_paket_parent',
        'kuantitas',
      },
      foreignKeys: [
        SyncFkSpec(
          localCol: 'acara_id',
          remoteCol: 'acara_uuid',
          referencedTable: 'acara',
        ),
        SyncFkSpec(
          localCol: 'item_id',
          remoteCol: 'item_uuid',
          referencedTable: 'master_item',
          nullable: true,
        ),
        SyncFkSpec(
          localCol: 'paket_vendor_ref_id',
          remoteCol: 'paket_vendor_ref_uuid',
          referencedTable: 'master_paket_vendor',
          nullable: true,
        ),
      ],
    ),
    'riwayat_termin': SyncTableSpec(
      table: 'riwayat_termin',
      businessColumns: [
        'nominal',
        'tanggal_bayar',
        'keterangan',
      ],
      integerColumns: {'nominal'},
      foreignKeys: [
        SyncFkSpec(
          localCol: 'acara_id',
          remoteCol: 'acara_uuid',
          referencedTable: 'acara',
        ),
      ],
    ),
    'buku_tamu': SyncTableSpec(
      table: 'buku_tamu',
      businessColumns: [
        'nama_tamu',
        'waktu_hadir',
      ],
      foreignKeys: [
        SyncFkSpec(
          localCol: 'acara_id',
          remoteCol: 'acara_uuid',
          referencedTable: 'acara',
        ),
      ],
    ),
    'usher_tamu': SyncTableSpec(
      table: 'usher_tamu',
      businessColumns: [
        'nama',
        'rombongan',
        'foto_path',
        'is_hadir',
        'waktu_kehadiran',
        'guest_category',
      ],
      integerColumns: {'rombongan', 'is_hadir'},
      foreignKeys: [
        SyncFkSpec(
          localCol: 'id_acara',
          remoteCol: 'usher_acara_uuid',
          referencedTable: 'usher_acara',
        ),
      ],
    ),
  };

  static SyncJunctionSpec? junctionSpecFor(String table) =>
      tableSpecs[table]?.junction;

  static Set<String> allReferencedTablesFor(List<String> activeTables) {
    final tables = <String>{...activeTables};
    for (final t in activeTables) {
      final spec = tableSpecs[t];
      if (spec == null) continue;
      for (final fk in spec.foreignKeys) {
        tables.add(fk.referencedTable);
      }
    }
    return tables;
  }

  /// Translates a local SQLite row into a D1 Pure-UUID JSON payload for `/sync/push`.
  /// `idToUuidByTable` MUST include soft-deleted rows so child rows of deleted parents still push.
  static Map<String, dynamic>? localToRemote(
    String table,
    Map<String, dynamic> localRow,
    Map<String, Map<int, String>> idToUuidByTable,
  ) {
    final spec = tableSpecs[table];
    if (spec == null) return null;

    final rawUuid = (localRow['uuid'] as String?)?.trim() ?? '';
    if (rawUuid.isEmpty) {
      debugPrint('[SyncMapper] Skipping $table row id=${localRow['id']}: empty uuid');
      return null;
    }

    final rawUpdatedAt = (localRow['updated_at'] as String?)?.trim() ?? '';
    final updatedAt = rawUpdatedAt.isNotEmpty ? rawUpdatedAt : nowIsoUtc();

    final rawDeletedAt = (localRow['deleted_at'] as String?)?.trim();
    final String? deletedAt =
        (rawDeletedAt != null && rawDeletedAt.isNotEmpty) ? rawDeletedAt : null;

    final payload = <String, dynamic>{
      'uuid': rawUuid,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
    };

    for (final col in spec.businessColumns) {
      payload[col] = localRow[col];
    }

    for (final fk in spec.foreignKeys) {
      final rawFkVal = localRow[fk.localCol];
      final int? localFkId = rawFkVal is int
          ? rawFkVal
          : (rawFkVal is num ? rawFkVal.toInt() : null);

      if (localFkId == null) {
        if (fk.nullable) {
          payload[fk.remoteCol] = null;
          continue;
        }
        debugPrint(
          '[SyncMapper] Skipping push for $table($rawUuid): missing required ${fk.localCol}',
        );
        return null;
      }

      final refUuid = idToUuidByTable[fk.referencedTable]?[localFkId];
      if (refUuid == null || refUuid.isEmpty) {
        if (fk.nullable) {
          payload[fk.remoteCol] = null;
          continue;
        }
        debugPrint(
          '[SyncMapper] Skipping push for $table($rawUuid): unresolved ${fk.localCol}=$localFkId -> ${fk.referencedTable}',
        );
        return null;
      }

      payload[fk.remoteCol] = refUuid;
    }

    return payload;
  }

  /// Translates a D1 Pure-UUID row from `/sync/pull` into local SQLite columns.
  /// Returns `null` if a mandatory parent UUID cannot be resolved locally.
  static MappedLocalRow? remoteToLocal(
    String table,
    Map<String, dynamic> remoteRow,
    Map<String, Map<String, int>> uuidToIdByTable,
  ) {
    final spec = tableSpecs[table];
    if (spec == null) return null;

    final rawUuid = (remoteRow['uuid'] as String?)?.trim() ?? '';
    if (rawUuid.isEmpty) return null;

    final rawUpdatedAt = (remoteRow['updated_at'] as String?)?.trim() ?? '';
    final updatedAt = rawUpdatedAt.isNotEmpty ? rawUpdatedAt : nowIsoUtc();

    final rawDeletedAt = (remoteRow['deleted_at'] as String?)?.trim();
    final String? deletedAt =
        (rawDeletedAt != null && rawDeletedAt.isNotEmpty) ? rawDeletedAt : null;

    final cols = <String, dynamic>{};

    for (final col in spec.businessColumns) {
      final val = remoteRow[col];
      if (spec.integerColumns.contains(col)) {
        if (val == null) {
          cols[col] = null;
        } else if (val is bool) {
          cols[col] = val ? 1 : 0;
        } else if (val is int) {
          cols[col] = val;
        } else if (val is num) {
          cols[col] = val.toInt();
        } else {
          cols[col] = int.tryParse(val.toString());
        }
      } else {
        cols[col] = val;
      }
    }

    for (final fk in spec.foreignKeys) {
      final rawRemoteUuid = (remoteRow[fk.remoteCol] as String?)?.trim();
      if (rawRemoteUuid == null || rawRemoteUuid.isEmpty) {
        if (fk.nullable) {
          cols[fk.localCol] = null;
          continue;
        }
        debugPrint(
          '[SyncMapper] Skipping pull for $table($rawUuid): empty mandatory ${fk.remoteCol}',
        );
        return null;
      }

      final localFkId = uuidToIdByTable[fk.referencedTable]?[rawRemoteUuid];
      if (localFkId == null) {
        if (fk.nullable) {
          cols[fk.localCol] = null;
          continue;
        }
        debugPrint(
          '[SyncMapper] Skipping pull for $table($rawUuid): missing local parent ${fk.referencedTable}($rawRemoteUuid)',
        );
        return null;
      }

      cols[fk.localCol] = localFkId;
    }

    return MappedLocalRow(
      uuid: rawUuid,
      updatedAt: updatedAt,
      deletedAt: deletedAt,
      columns: cols,
    );
  }
}
