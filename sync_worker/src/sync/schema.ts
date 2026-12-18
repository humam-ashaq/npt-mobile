export type SqlParam = string | number | null;

export type SyncRow = Record<string, unknown>;

export const TIER_0_TABLES = [
  'pengaturan_wo',
  'master_klien',
  'master_vendor',
  'master_paket',
  'usher_acara',
] as const;

export const TIER_1_TABLES = [
  'master_item',
  'master_paket_vendor',
  'acara',
] as const;

export const TIER_2_TABLES = [
  'paket_vendor_detail',
  'paket_detail_item',
  'paket_detail_paket_vendor',
  'acara_detail_item',
  'riwayat_termin',
  'buku_tamu',
  'usher_tamu',
] as const;

export const SYNC_TABLES_ORDERED = [
  ...TIER_0_TABLES,
  ...TIER_1_TABLES,
  ...TIER_2_TABLES,
] as const;

export type TableName = (typeof SYNC_TABLES_ORDERED)[number];

export interface ColumnDef {
  name: string;
  coerce: (val: unknown) => SqlParam;
}

const strRequired = (fallback = '') => (val: unknown): string => {
  if (val === null || val === undefined) return fallback;
  return String(val);
};

const strNullable = (val: unknown): string | null => {
  if (val === null || val === undefined) return null;
  return String(val);
};

const uuidRequired = (val: unknown): string => {
  if (typeof val !== 'string' || val.trim().length === 0) {
    throw new Error('Missing required UUID foreign key or primary key');
  }
  return val.trim();
};

const uuidNullable = (val: unknown): string | null => {
  if (val === null || val === undefined) return null;
  const trimmed = String(val).trim();
  return trimmed.length > 0 ? trimmed : null;
};

const intRequired = (fallback = 0) => (val: unknown): number => {
  if (typeof val === 'boolean') return val ? 1 : 0;
  if (typeof val === 'number' && Number.isFinite(val)) return Math.trunc(val);
  if (typeof val === 'string' && val.trim().length > 0) {
    const parsed = Number(val);
    if (Number.isFinite(parsed)) return Math.trunc(parsed);
  }
  return fallback;
};

const intNullable = (val: unknown): number | null => {
  if (val === null || val === undefined || val === '') return null;
  if (typeof val === 'boolean') return val ? 1 : 0;
  const parsed = Number(val);
  return Number.isFinite(parsed) ? Math.trunc(parsed) : null;
};

const DEFAULT_KALIMAT_TERIMAKASIH =
  'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.';

/**
 * Business columns per table (excluding `uuid` PK and the 4 sync metadata columns,
 * which are handled uniformly for every synced table).
 */
export const TABLE_BUSINESS_COLUMNS: Record<TableName, readonly ColumnDef[]> = {
  pengaturan_wo: [
    { name: 'bank_name', coerce: strNullable },
    { name: 'bank_account_number', coerce: strNullable },
    { name: 'bank_account_name', coerce: strNullable },
    { name: 'syarat_ketentuan', coerce: strNullable },
    {
      name: 'kalimat_terimakasih',
      coerce: (v) =>
        v === null || v === undefined ? DEFAULT_KALIMAT_TERIMAKASIH : String(v),
    },
    {
      name: 'nama_diskon',
      coerce: (v) =>
        v === null || v === undefined ? 'Diskon Spesial' : String(v),
    },
  ],
  master_klien: [
    { name: 'nama_pria', coerce: strRequired('') },
    { name: 'nama_wanita', coerce: strRequired('') },
    { name: 'kontak', coerce: strRequired('') },
    { name: 'alamat', coerce: strNullable },
  ],
  master_vendor: [
    { name: 'nama_vendor', coerce: strRequired('') },
    { name: 'kategori', coerce: strRequired('') },
  ],
  master_paket: [
    { name: 'nama_paket', coerce: strRequired('') },
    { name: 'harga_paket', coerce: intRequired(0) },
  ],
  usher_acara: [
    { name: 'nama_klien', coerce: strRequired('') },
    { name: 'tanggal', coerce: strRequired('') },
    { name: 'tempat', coerce: strRequired('') },
    { name: 'status_pdf', coerce: intRequired(0) },
    { name: 'use_photo', coerce: intRequired(1) },
  ],
  master_item: [
    { name: 'vendor_uuid', coerce: uuidRequired },
    { name: 'nama_item', coerce: strRequired('') },
    { name: 'harga_dasar', coerce: intRequired(0) },
    { name: 'harga_collab', coerce: intRequired(0) },
    { name: 'harga_publish', coerce: intRequired(0) },
  ],
  master_paket_vendor: [
    { name: 'vendor_uuid', coerce: uuidRequired },
    { name: 'nama_paket_vendor', coerce: strRequired('') },
    { name: 'harga_collab', coerce: intRequired(0) },
    { name: 'harga_publish', coerce: intRequired(0) },
  ],
  acara: [
    { name: 'klien_uuid', coerce: uuidRequired },
    { name: 'tanggal_acara', coerce: strRequired('') },
    { name: 'waktu_acara', coerce: strNullable },
    { name: 'tempat_acara', coerce: strNullable },
    { name: 'master_paket_uuid', coerce: uuidNullable },
    { name: 'total_biaya', coerce: intRequired(0) },
    { name: 'status_lunas', coerce: intRequired(0) },
    { name: 'margin_wo', coerce: intNullable },
    {
      name: 'tipe_margin',
      coerce: (v) => (v === null || v === undefined ? 'nominal' : String(v)),
    },
  ],
  paket_vendor_detail: [
    { name: 'paket_vendor_uuid', coerce: uuidRequired },
    { name: 'item_uuid', coerce: uuidRequired },
    { name: 'kuantitas', coerce: intRequired(1) },
    { name: 'satuan', coerce: strNullable },
  ],
  paket_detail_item: [
    { name: 'paket_uuid', coerce: uuidRequired },
    { name: 'item_uuid', coerce: uuidRequired },
  ],
  paket_detail_paket_vendor: [
    { name: 'paket_uuid', coerce: uuidRequired },
    { name: 'paket_vendor_uuid', coerce: uuidRequired },
  ],
  acara_detail_item: [
    { name: 'acara_uuid', coerce: uuidRequired },
    { name: 'item_uuid', coerce: uuidNullable },
    { name: 'harga_deal', coerce: intRequired(0) },
    { name: 'harga_collab', coerce: intRequired(0) },
    { name: 'harga_publish', coerce: intRequired(0) },
    { name: 'paket_vendor_ref_uuid', coerce: uuidNullable },
    { name: 'is_paket_parent', coerce: intRequired(0) },
    { name: 'kuantitas', coerce: intRequired(1) },
    { name: 'satuan', coerce: strNullable },
    { name: 'catatan_item', coerce: strNullable },
  ],
  riwayat_termin: [
    { name: 'acara_uuid', coerce: uuidRequired },
    { name: 'nominal', coerce: intRequired(0) },
    { name: 'tanggal_bayar', coerce: strRequired('') },
    { name: 'keterangan', coerce: strRequired('') },
  ],
  buku_tamu: [
    { name: 'acara_uuid', coerce: uuidRequired },
    { name: 'nama_tamu', coerce: strRequired('') },
    { name: 'waktu_hadir', coerce: strNullable },
  ],
  usher_tamu: [
    { name: 'usher_acara_uuid', coerce: uuidRequired },
    { name: 'nama', coerce: strRequired('') },
    { name: 'rombongan', coerce: intRequired(1) },
    { name: 'foto_path', coerce: strNullable },
    { name: 'is_hadir', coerce: intRequired(0) },
    { name: 'waktu_kehadiran', coerce: strNullable },
    {
      name: 'guest_category',
      coerce: (v) => (v === null || v === undefined ? 'Reguler' : String(v)),
    },
  ],
};

/**
 * Builds the parameterized LWW UPSERT SQL string and bound values for a single row.
 */
export function buildLwwUpsertQuery(
  table: TableName,
  row: SyncRow,
  serverNow: number,
  deviceId: string,
): { sql: string; params: SqlParam[]; uuid: string } {
  const rawUuid = row['uuid'];
  if (typeof rawUuid !== 'string' || rawUuid.trim().length === 0) {
    throw new Error(`Invalid or missing 'uuid' in table '${table}'`);
  }
  const uuid = rawUuid.trim();

  const rawUpdatedAt = row['updated_at'];
  if (typeof rawUpdatedAt !== 'string' || rawUpdatedAt.trim().length === 0) {
    throw new Error(`Invalid or missing 'updated_at' for ${table}:${uuid}`);
  }
  const updatedAt = rawUpdatedAt.trim();

  const rawDeletedAt = row['deleted_at'];
  const deletedAt =
    rawDeletedAt === null ||
    rawDeletedAt === undefined ||
    String(rawDeletedAt).trim().length === 0
      ? null
      : String(rawDeletedAt).trim();

  const businessCols = TABLE_BUSINESS_COLUMNS[table];
  const allColNames = [
    'uuid',
    ...businessCols.map((c) => c.name),
    'updated_at',
    'deleted_at',
    'server_updated_at',
    'last_device_id',
  ];

  const placeholders = allColNames.map(() => '?').join(', ');
  const updateAssignments = allColNames
    .filter((col) => col !== 'uuid')
    .map((col) => `${col} = excluded.${col}`)
    .join(', ');

  const sql = `INSERT INTO ${table} (${allColNames.join(', ')}) VALUES (${placeholders}) ON CONFLICT(uuid) DO UPDATE SET ${updateAssignments} WHERE excluded.updated_at >= ${table}.updated_at`;

  const params: SqlParam[] = [
    uuid,
    ...businessCols.map((col) => col.coerce(row[col.name])),
    updatedAt,
    deletedAt,
    serverNow,
    deviceId,
  ];

  return { sql, params, uuid };
}
