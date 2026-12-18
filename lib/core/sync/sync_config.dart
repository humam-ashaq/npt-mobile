enum SyncStatus {
  unconfigured,
  idle,
  syncing,
  synced,
  offline,
  error,
}

class SyncConfig {
  SyncConfig._();

  static const String kDefaultSyncBaseUrl =
      'https://npt-mobile-sync-worker.wo-npt.workers.dev';

  /// Keeps default cloud sync focused on the 12 core NPT WO tables.
  /// Flip to `true` to also sync guestbook text tables (`usher_acara`,
  /// `buku_tamu`, `usher_tamu`).
  static const bool kSyncGuestbookTables = false;

  static const int kMaxPushRowsPerChunk = 150;
  static const Duration kConnectTimeout = Duration(seconds: 15);
  static const Duration kSendTimeout = Duration(seconds: 20);
  static const Duration kReceiveTimeout = Duration(seconds: 20);
  static const Duration kWritePushDebounce = Duration(seconds: 3);
  static const Duration kConnectivityDebounce = Duration(seconds: 2);

  // Secure storage keys (stored via flutter_secure_storage)
  static const String kSecureDeviceIdKey = 'npt_sync_device_id';
  static const String kSecureDeviceTokenKey = 'npt_sync_device_token';

  // SQLite sync_metadata keys
  static const String kMetaSyncBaseUrl = 'sync_base_url';
  static const String kMetaLastPullCursor = 'last_pull_cursor';
  static const String kMetaLastSyncAt = 'last_sync_at';
  static const String kMetaLastSyncError = 'last_sync_error';

  /// Active synced tables in strict topological dependency order (Tier 0 -> 1 -> 2).
  static List<String> get kSyncTables => <String>[
        // Tier 0 (Root tables)
        'pengaturan_wo',
        'master_klien',
        'master_vendor',
        'master_paket',
        if (kSyncGuestbookTables) 'usher_acara',

        // Tier 1 (Intermediate tables)
        'master_item',
        'master_paket_vendor',
        'acara',

        // Tier 2 (Leaf & junction tables)
        'paket_vendor_detail',
        'paket_detail_item',
        'paket_detail_paket_vendor',
        'acara_detail_item',
        'riwayat_termin',
        if (kSyncGuestbookTables) ...[
          'buku_tamu',
          'usher_tamu',
        ],
      ];

  static String normalizeBaseUrl(String? rawUrl) {
    final trimmed = (rawUrl ?? '').trim();
    if (trimmed.isEmpty) return kDefaultSyncBaseUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
