import type { Context } from 'hono';
import type { AppEnv } from '../index';
import {
  buildLwwUpsertQuery,
  SYNC_TABLES_ORDERED,
  TIER_0_TABLES,
  TIER_1_TABLES,
  TIER_2_TABLES,
  type SyncRow,
  type TableName,
} from './schema';

interface PushRequestBody {
  pushed_at?: string;
  changes?: Record<string, unknown>;
}

const D1_MAX_BATCH_STATEMENTS = 80;

function isDeletedRow(row: SyncRow): boolean {
  const deletedAt = row['deleted_at'];
  return (
    deletedAt !== null &&
    deletedAt !== undefined &&
    String(deletedAt).trim().length > 0
  );
}

function normalizeTextKey(val: unknown): string {
  if (val === null || val === undefined) return '';
  return String(val).trim().toLowerCase();
}

async function executeChunkedBatch(
  db: D1Database,
  statements: D1PreparedStatement[],
): Promise<void> {
  for (let i = 0; i < statements.length; i += D1_MAX_BATCH_STATEMENTS) {
    const chunk = statements.slice(i, i + D1_MAX_BATCH_STATEMENTS);
    if (chunk.length > 0) {
      await db.batch(chunk);
    }
  }
}

export async function handleSyncPush(c: Context<AppEnv>): Promise<Response> {
  let body: PushRequestBody;
  try {
    body = await c.req.json<PushRequestBody>();
  } catch {
    return c.json({ error: 'Invalid JSON payload' }, 400);
  }

  if (
    !body ||
    typeof body !== 'object' ||
    !body.changes ||
    typeof body.changes !== 'object' ||
    Array.isArray(body.changes)
  ) {
    return c.json(
      { error: "Request body must include a 'changes' object map" },
      400,
    );
  }

  const db = c.env.DB;
  const deviceId = c.get('deviceId');
  const serverNow = Date.now();

  // Normalize and shallow-clone incoming rows per known table so FK rewrites are isolated
  const incomingByTable: Record<TableName, SyncRow[]> = {
    pengaturan_wo: [],
    master_klien: [],
    master_vendor: [],
    master_paket: [],
    usher_acara: [],
    master_item: [],
    master_paket_vendor: [],
    acara: [],
    paket_vendor_detail: [],
    paket_detail_item: [],
    paket_detail_paket_vendor: [],
    acara_detail_item: [],
    riwayat_termin: [],
    buku_tamu: [],
    usher_tamu: [],
  };

  const pushedTables = new Set<TableName>();

  for (const table of SYNC_TABLES_ORDERED) {
    const rawRows = body.changes[table];
    if (rawRows === undefined) continue;
    if (!Array.isArray(rawRows)) {
      return c.json(
        { error: `Invalid rows format for table '${table}': expected array` },
        400,
      );
    }
    pushedTables.add(table);
    incomingByTable[table] = rawRows
      .filter(
        (item): item is SyncRow =>
          item !== null && typeof item === 'object' && !Array.isArray(item),
      )
      .map((row) => ({ ...row }));
  }

  const accepted: Partial<Record<TableName, string[]>> = {};
  for (const table of pushedTables) {
    accepted[table] = [];
  }

  const vendorRemaps: Record<string, string> = {};
  const itemRemaps: Record<string, string> = {};

  try {
    // =========================================================================
    // 1. TIER 0 — Semantic Deduplication on `master_vendor` + LWW Upserts
    // =========================================================================
    const incomingVendors = incomingByTable.master_vendor;
    if (incomingVendors.length > 0) {
      const uniqueVendorLookups = new Map<
        string,
        { normNama: string; normKategori: string }
      >();

      for (const row of incomingVendors) {
        if (isDeletedRow(row)) continue;
        const normNama = normalizeTextKey(row['nama_vendor']);
        const normKategori = normalizeTextKey(row['kategori']);
        if (normNama.length === 0 || normKategori.length === 0) continue;
        const compositeKey = `${normNama}\u0000${normKategori}`;
        if (!uniqueVendorLookups.has(compositeKey)) {
          uniqueVendorLookups.set(compositeKey, { normNama, normKategori });
        }
      }

      const vendorCanonicalByKey = new Map<string, string>();
      const vendorLookupEntries = Array.from(uniqueVendorLookups.entries());

      for (
        let i = 0;
        i < vendorLookupEntries.length;
        i += D1_MAX_BATCH_STATEMENTS
      ) {
        const chunk = vendorLookupEntries.slice(
          i,
          i + D1_MAX_BATCH_STATEMENTS,
        );
        const lookupStmts = chunk.map(([, { normNama, normKategori }]) =>
          db
            .prepare(
              `SELECT uuid FROM master_vendor WHERE deleted_at IS NULL AND LOWER(TRIM(nama_vendor)) = ? AND LOWER(TRIM(kategori)) = ? ORDER BY server_updated_at ASC LIMIT 1`,
            )
            .bind(normNama, normKategori),
        );
        const lookupResults = await db.batch<{ uuid: string }>(lookupStmts);
        for (let idx = 0; idx < chunk.length; idx++) {
          const entry = chunk[idx];
          const res = lookupResults[idx];
          const firstRow = res?.results?.[0];
          if (entry && firstRow && typeof firstRow.uuid === 'string') {
            vendorCanonicalByKey.set(entry[0], firstRow.uuid);
          }
        }
      }

      const filteredVendors: SyncRow[] = [];
      for (const row of incomingVendors) {
        const rawUuid = row['uuid'];
        if (typeof rawUuid !== 'string' || rawUuid.trim().length === 0) {
          throw new Error("Invalid or missing 'uuid' in table 'master_vendor'");
        }
        const incomingUuid = rawUuid.trim();

        if (!isDeletedRow(row)) {
          const normNama = normalizeTextKey(row['nama_vendor']);
          const normKategori = normalizeTextKey(row['kategori']);
          if (normNama.length > 0 && normKategori.length > 0) {
            const compositeKey = `${normNama}\u0000${normKategori}`;
            const canonicalUuid = vendorCanonicalByKey.get(compositeKey);
            if (
              canonicalUuid !== undefined &&
              canonicalUuid !== incomingUuid
            ) {
              vendorRemaps[incomingUuid] = canonicalUuid;
              continue;
            }
            if (canonicalUuid === undefined) {
              vendorCanonicalByKey.set(compositeKey, incomingUuid);
            }
          }
        }

        filteredVendors.push(row);
      }

      incomingByTable.master_vendor = filteredVendors;
    }

    const tier0Statements: D1PreparedStatement[] = [];
    for (const table of TIER_0_TABLES) {
      const rows = incomingByTable[table];
      if (rows.length === 0) continue;
      const tableAccepted = accepted[table] ?? (accepted[table] = []);
      for (const row of rows) {
        const { sql, params, uuid } = buildLwwUpsertQuery(
          table,
          row,
          serverNow,
          deviceId,
        );
        tier0Statements.push(db.prepare(sql).bind(...params));
        tableAccepted.push(uuid);
      }
    }
    await executeChunkedBatch(db, tier0Statements);

    // Rewrite `vendor_uuid` references in Tier 1 payload before Tier 1 dedup & upserts
    if (Object.keys(vendorRemaps).length > 0) {
      for (const table of ['master_item', 'master_paket_vendor'] as const) {
        for (const row of incomingByTable[table]) {
          const rawVendorUuid = row['vendor_uuid'];
          if (typeof rawVendorUuid === 'string') {
            const remapped = vendorRemaps[rawVendorUuid.trim()];
            if (remapped !== undefined) {
              row['vendor_uuid'] = remapped;
            }
          }
        }
      }
    }

    // =========================================================================
    // 2. TIER 1 — Semantic Deduplication on `master_item` + LWW Upserts
    // =========================================================================
    const incomingItems = incomingByTable.master_item;
    if (incomingItems.length > 0) {
      const uniqueItemLookups = new Map<
        string,
        { vendorUuid: string; normNamaItem: string }
      >();

      for (const row of incomingItems) {
        if (isDeletedRow(row)) continue;
        const vendorUuid =
          typeof row['vendor_uuid'] === 'string'
            ? row['vendor_uuid'].trim()
            : '';
        const normNamaItem = normalizeTextKey(row['nama_item']);
        if (vendorUuid.length === 0 || normNamaItem.length === 0) continue;
        const compositeKey = `${vendorUuid}\u0000${normNamaItem}`;
        if (!uniqueItemLookups.has(compositeKey)) {
          uniqueItemLookups.set(compositeKey, { vendorUuid, normNamaItem });
        }
      }

      const itemCanonicalByKey = new Map<string, string>();
      const itemLookupEntries = Array.from(uniqueItemLookups.entries());

      for (
        let i = 0;
        i < itemLookupEntries.length;
        i += D1_MAX_BATCH_STATEMENTS
      ) {
        const chunk = itemLookupEntries.slice(i, i + D1_MAX_BATCH_STATEMENTS);
        const lookupStmts = chunk.map(([, { vendorUuid, normNamaItem }]) =>
          db
            .prepare(
              `SELECT uuid FROM master_item WHERE deleted_at IS NULL AND vendor_uuid = ? AND LOWER(TRIM(nama_item)) = ? ORDER BY server_updated_at ASC LIMIT 1`,
            )
            .bind(vendorUuid, normNamaItem),
        );
        const lookupResults = await db.batch<{ uuid: string }>(lookupStmts);
        for (let idx = 0; idx < chunk.length; idx++) {
          const entry = chunk[idx];
          const res = lookupResults[idx];
          const firstRow = res?.results?.[0];
          if (entry && firstRow && typeof firstRow.uuid === 'string') {
            itemCanonicalByKey.set(entry[0], firstRow.uuid);
          }
        }
      }

      const filteredItems: SyncRow[] = [];
      for (const row of incomingItems) {
        const rawUuid = row['uuid'];
        if (typeof rawUuid !== 'string' || rawUuid.trim().length === 0) {
          throw new Error("Invalid or missing 'uuid' in table 'master_item'");
        }
        const incomingUuid = rawUuid.trim();

        if (!isDeletedRow(row)) {
          const vendorUuid =
            typeof row['vendor_uuid'] === 'string'
              ? row['vendor_uuid'].trim()
              : '';
          const normNamaItem = normalizeTextKey(row['nama_item']);
          if (vendorUuid.length > 0 && normNamaItem.length > 0) {
            const compositeKey = `${vendorUuid}\u0000${normNamaItem}`;
            const canonicalUuid = itemCanonicalByKey.get(compositeKey);
            if (
              canonicalUuid !== undefined &&
              canonicalUuid !== incomingUuid
            ) {
              itemRemaps[incomingUuid] = canonicalUuid;
              continue;
            }
            if (canonicalUuid === undefined) {
              itemCanonicalByKey.set(compositeKey, incomingUuid);
            }
          }
        }

        filteredItems.push(row);
      }

      incomingByTable.master_item = filteredItems;
    }

    const tier1Statements: D1PreparedStatement[] = [];
    for (const table of TIER_1_TABLES) {
      const rows = incomingByTable[table];
      if (rows.length === 0) continue;
      const tableAccepted = accepted[table] ?? (accepted[table] = []);
      for (const row of rows) {
        const { sql, params, uuid } = buildLwwUpsertQuery(
          table,
          row,
          serverNow,
          deviceId,
        );
        tier1Statements.push(db.prepare(sql).bind(...params));
        tableAccepted.push(uuid);
      }
    }
    await executeChunkedBatch(db, tier1Statements);

    // Rewrite `item_uuid` references in Tier 2 payload before Tier 2 upserts
    if (Object.keys(itemRemaps).length > 0) {
      for (const table of [
        'paket_vendor_detail',
        'paket_detail_item',
        'acara_detail_item',
      ] as const) {
        for (const row of incomingByTable[table]) {
          const rawItemUuid = row['item_uuid'];
          if (typeof rawItemUuid === 'string') {
            const remapped = itemRemaps[rawItemUuid.trim()];
            if (remapped !== undefined) {
              row['item_uuid'] = remapped;
            }
          }
        }
      }
    }

    // =========================================================================
    // 3. TIER 2 — Detail / Child LWW Upserts + Device `last_sync_at`
    // =========================================================================
    const tier2Statements: D1PreparedStatement[] = [];
    for (const table of TIER_2_TABLES) {
      const rows = incomingByTable[table];
      if (rows.length === 0) continue;
      const tableAccepted = accepted[table] ?? (accepted[table] = []);
      for (const row of rows) {
        const { sql, params, uuid } = buildLwwUpsertQuery(
          table,
          row,
          serverNow,
          deviceId,
        );
        tier2Statements.push(db.prepare(sql).bind(...params));
        tableAccepted.push(uuid);
      }
    }

    tier2Statements.push(
      db
        .prepare('UPDATE sync_devices SET last_sync_at = ? WHERE device_id = ?')
        .bind(serverNow, deviceId),
    );
    await executeChunkedBatch(db, tier2Statements);

    return c.json({
      server_time: serverNow,
      accepted,
      uuid_remaps: {
        master_vendor: vendorRemaps,
        master_item: itemRemaps,
      },
    });
  } catch (err) {
    const message =
      err instanceof Error ? err.message : 'Unexpected error during sync push';
    return c.json({ error: message }, 400);
  }
}
