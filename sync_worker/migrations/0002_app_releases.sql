CREATE TABLE IF NOT EXISTS app_releases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  version_name TEXT NOT NULL,
  build_number INTEGER NOT NULL UNIQUE,
  min_supported_build INTEGER NOT NULL DEFAULT 1,
  storage_type TEXT NOT NULL DEFAULT 'github_public',
  storage_key TEXT NOT NULL,
  download_url TEXT NOT NULL,
  sha256 TEXT NOT NULL,
  file_size_bytes INTEGER NOT NULL,
  changelog TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_app_releases_active_build
  ON app_releases (is_active, build_number DESC);
