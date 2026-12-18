import type { Context } from 'hono';
import type { AppEnv } from '../index';
import {
  SYNC_TABLES_ORDERED,
  type SyncRow,
  type TableName,
} from './schema';

export async function handleSyncPull(c: Context<AppEnv>): Promise<Response> {
  const rawSince = c.req.query('since');
  let since = 0;

  if (rawSince !== undefined && rawSince.trim().length > 0) {
    const parsed = Number(rawSince);
    if (!Number.isFinite(parsed) || parsed < 0) {
      return c.json(
        { error: "Query parameter 'since' must be a non-negative epoch ms integer" },
        400,
      );
    }
    since = Math.floor(parsed);
  }

  const db = c.env.DB;
  const deviceId = c.get('deviceId');

  const statements = SYNC_TABLES_ORDERED.map((table) =>
    db
      .prepare(
        `SELECT * FROM ${table} WHERE server_updated_at > ? AND (last_device_id != ? OR ? = 0) ORDER BY server_updated_at ASC`,
      )
      .bind(since, deviceId, since),
  );

  const batchResults = await db.batch<SyncRow>(statements);

  const changes: Record<TableName, SyncRow[]> = {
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

  let nextCursor = since;
  let hasChanges = false;

  for (let i = 0; i < SYNC_TABLES_ORDERED.length; i++) {
    const table = SYNC_TABLES_ORDERED[i];
    const result = batchResults[i];
    if (!table || !result) continue;

    const rows = result.results ?? [];
    changes[table] = rows;

    for (const row of rows) {
      hasChanges = true;
      const rowServerTime = row['server_updated_at'];
      if (typeof rowServerTime === 'number' && rowServerTime > nextCursor) {
        nextCursor = rowServerTime;
      }
    }
  }

  return c.json({
    next_cursor: nextCursor,
    has_changes: hasChanges,
    changes,
  });
}
