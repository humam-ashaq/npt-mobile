-- ============================================================================
-- NPT Mobile — Cloudflare D1 Pure-UUID Offline-First Sync Schema
-- Migration: 0001_init.sql
-- Source of Truth: lib/core/utils/db_helper.dart (SQLite v15)
-- ============================================================================

PRAGMA foreign_keys = ON;

-- ----------------------------------------------------------------------------
-- 0. Device Authentication Table
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sync_devices (
  device_id TEXT PRIMARY KEY,
  device_name TEXT NOT NULL,
  token_hash TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1,
  last_sync_at INTEGER,
  created_at TEXT NOT NULL
);

-- ============================================================================
-- TIER 0: Root Tables (No Foreign Key Dependencies)
-- ============================================================================

-- 1. pengaturan_wo
CREATE TABLE IF NOT EXISTS pengaturan_wo (
  uuid TEXT PRIMARY KEY,
  bank_name TEXT,
  bank_account_number TEXT,
  bank_account_name TEXT,
  syarat_ketentuan TEXT,
  kalimat_terimakasih TEXT DEFAULT 'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
  nama_diskon TEXT DEFAULT 'Diskon Spesial',
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pengaturan_wo_sync
  ON pengaturan_wo (server_updated_at);

-- 2. master_klien
CREATE TABLE IF NOT EXISTS master_klien (
  uuid TEXT PRIMARY KEY,
  nama_pria TEXT NOT NULL,
  nama_wanita TEXT NOT NULL,
  kontak TEXT NOT NULL,
  alamat TEXT,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_master_klien_sync
  ON master_klien (server_updated_at);

-- 3. master_vendor
CREATE TABLE IF NOT EXISTS master_vendor (
  uuid TEXT PRIMARY KEY,
  nama_vendor TEXT NOT NULL,
  kategori TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_master_vendor_sync
  ON master_vendor (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_master_vendor_dedup
  ON master_vendor (LOWER(TRIM(nama_vendor)), LOWER(TRIM(kategori)));

-- 4. master_paket
CREATE TABLE IF NOT EXISTS master_paket (
  uuid TEXT PRIMARY KEY,
  nama_paket TEXT NOT NULL,
  harga_paket INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_master_paket_sync
  ON master_paket (server_updated_at);

-- 5. usher_acara
CREATE TABLE IF NOT EXISTS usher_acara (
  uuid TEXT PRIMARY KEY,
  nama_klien TEXT NOT NULL,
  tanggal TEXT NOT NULL,
  tempat TEXT NOT NULL,
  status_pdf INTEGER NOT NULL DEFAULT 0,
  use_photo INTEGER NOT NULL DEFAULT 1,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_usher_acara_sync
  ON usher_acara (server_updated_at);

-- ============================================================================
-- TIER 1: Intermediate Tables (Depend on Tier 0)
-- ============================================================================

-- 6. master_item
CREATE TABLE IF NOT EXISTS master_item (
  uuid TEXT PRIMARY KEY,
  vendor_uuid TEXT NOT NULL REFERENCES master_vendor(uuid),
  nama_item TEXT NOT NULL,
  harga_dasar INTEGER NOT NULL DEFAULT 0,
  harga_collab INTEGER NOT NULL DEFAULT 0,
  harga_publish INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_master_item_sync
  ON master_item (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_master_item_dedup
  ON master_item (vendor_uuid, LOWER(TRIM(nama_item)));

-- 7. master_paket_vendor
CREATE TABLE IF NOT EXISTS master_paket_vendor (
  uuid TEXT PRIMARY KEY,
  vendor_uuid TEXT NOT NULL REFERENCES master_vendor(uuid),
  nama_paket_vendor TEXT NOT NULL,
  harga_collab INTEGER NOT NULL DEFAULT 0,
  harga_publish INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_master_paket_vendor_sync
  ON master_paket_vendor (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_master_paket_vendor_vendor
  ON master_paket_vendor (vendor_uuid);

-- 8. acara
CREATE TABLE IF NOT EXISTS acara (
  uuid TEXT PRIMARY KEY,
  klien_uuid TEXT NOT NULL REFERENCES master_klien(uuid),
  tanggal_acara TEXT NOT NULL,
  waktu_acara TEXT,
  tempat_acara TEXT,
  master_paket_uuid TEXT REFERENCES master_paket(uuid),
  total_biaya INTEGER NOT NULL DEFAULT 0,
  status_lunas INTEGER NOT NULL DEFAULT 0,
  margin_wo INTEGER,
  tipe_margin TEXT DEFAULT 'nominal',
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_acara_sync
  ON acara (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_acara_klien
  ON acara (klien_uuid);

-- ============================================================================
-- TIER 2: Detail / Child Tables (Depend on Tier 0 & Tier 1)
-- ============================================================================

-- 9. paket_vendor_detail
CREATE TABLE IF NOT EXISTS paket_vendor_detail (
  uuid TEXT PRIMARY KEY,
  paket_vendor_uuid TEXT NOT NULL REFERENCES master_paket_vendor(uuid),
  item_uuid TEXT NOT NULL REFERENCES master_item(uuid),
  kuantitas INTEGER NOT NULL DEFAULT 1,
  satuan TEXT,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_paket_vendor_detail_sync
  ON paket_vendor_detail (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_paket_vendor_detail_pair
  ON paket_vendor_detail (paket_vendor_uuid, item_uuid);

-- 10. paket_detail_item
CREATE TABLE IF NOT EXISTS paket_detail_item (
  uuid TEXT PRIMARY KEY,
  paket_uuid TEXT NOT NULL REFERENCES master_paket(uuid),
  item_uuid TEXT NOT NULL REFERENCES master_item(uuid),
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_paket_detail_item_sync
  ON paket_detail_item (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_paket_detail_item_pair
  ON paket_detail_item (paket_uuid, item_uuid);

-- 11. paket_detail_paket_vendor
CREATE TABLE IF NOT EXISTS paket_detail_paket_vendor (
  uuid TEXT PRIMARY KEY,
  paket_uuid TEXT NOT NULL REFERENCES master_paket(uuid),
  paket_vendor_uuid TEXT NOT NULL REFERENCES master_paket_vendor(uuid),
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_paket_detail_paket_vendor_sync
  ON paket_detail_paket_vendor (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_paket_detail_paket_vendor_pair
  ON paket_detail_paket_vendor (paket_uuid, paket_vendor_uuid);

-- 12. acara_detail_item
CREATE TABLE IF NOT EXISTS acara_detail_item (
  uuid TEXT PRIMARY KEY,
  acara_uuid TEXT NOT NULL REFERENCES acara(uuid),
  item_uuid TEXT REFERENCES master_item(uuid),
  harga_deal INTEGER NOT NULL DEFAULT 0,
  harga_collab INTEGER NOT NULL DEFAULT 0,
  harga_publish INTEGER NOT NULL DEFAULT 0,
  paket_vendor_ref_uuid TEXT REFERENCES master_paket_vendor(uuid),
  is_paket_parent INTEGER NOT NULL DEFAULT 0,
  kuantitas INTEGER NOT NULL DEFAULT 1,
  satuan TEXT,
  catatan_item TEXT,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_acara_detail_item_sync
  ON acara_detail_item (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_acara_detail_item_acara
  ON acara_detail_item (acara_uuid);

-- 13. riwayat_termin
CREATE TABLE IF NOT EXISTS riwayat_termin (
  uuid TEXT PRIMARY KEY,
  acara_uuid TEXT NOT NULL REFERENCES acara(uuid),
  nominal INTEGER NOT NULL,
  tanggal_bayar TEXT NOT NULL,
  keterangan TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_riwayat_termin_sync
  ON riwayat_termin (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_riwayat_termin_acara
  ON riwayat_termin (acara_uuid);

-- 14. buku_tamu
CREATE TABLE IF NOT EXISTS buku_tamu (
  uuid TEXT PRIMARY KEY,
  acara_uuid TEXT NOT NULL REFERENCES acara(uuid),
  nama_tamu TEXT NOT NULL,
  waktu_hadir TEXT,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_buku_tamu_sync
  ON buku_tamu (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_buku_tamu_acara
  ON buku_tamu (acara_uuid);

-- 15. usher_tamu
CREATE TABLE IF NOT EXISTS usher_tamu (
  uuid TEXT PRIMARY KEY,
  usher_acara_uuid TEXT NOT NULL REFERENCES usher_acara(uuid),
  nama TEXT NOT NULL,
  rombongan INTEGER NOT NULL DEFAULT 1,
  foto_path TEXT,
  is_hadir INTEGER NOT NULL DEFAULT 0,
  waktu_kehadiran TEXT,
  guest_category TEXT NOT NULL DEFAULT 'Reguler',
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  server_updated_at INTEGER NOT NULL,
  last_device_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_usher_tamu_sync
  ON usher_tamu (server_updated_at);
CREATE INDEX IF NOT EXISTS idx_usher_tamu_acara
  ON usher_tamu (usher_acara_uuid);
