import type { Context } from 'hono';
import type { AppEnv } from '../index';

interface AppReleaseRow {
  version_name: string;
  build_number: number;
  min_supported_build: number;
  storage_type: string;
  storage_key: string;
  download_url: string;
  sha256: string;
  file_size_bytes: number;
  changelog: string;
  created_at: string;
}

export async function handleAppVersion(c: Context<AppEnv>): Promise<Response> {
  c.header('Cache-Control', 'no-store');

  const row = await c.env.DB.prepare(
    `SELECT version_name, build_number, min_supported_build, storage_type,
            storage_key, download_url, sha256, file_size_bytes, changelog, created_at
     FROM app_releases
     WHERE is_active = 1
     ORDER BY build_number DESC
     LIMIT 1`,
  ).first<AppReleaseRow>();

  if (!row) {
    return c.json({ has_release: false }, 200);
  }

  return c.json(
    {
      has_release: true,
      version_name: row.version_name,
      build_number: row.build_number,
      min_supported_build: row.min_supported_build,
      storage_type: row.storage_type,
      file_size_bytes: row.file_size_bytes,
      sha256: row.sha256,
      changelog: row.changelog,
      download_url: row.download_url,
      published_at: row.created_at,
    },
    200,
  );
}
