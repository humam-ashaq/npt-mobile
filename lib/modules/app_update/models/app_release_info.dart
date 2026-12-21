class AppReleaseInfo {
  static const List<String> kAllowedDownloadHosts = <String>['github.com'];
  static const List<String> kAllowedDownloadHostSuffixes = <String>[
    '.githubusercontent.com',
  ];

  static final RegExp _sha256Regex = RegExp(r'^[0-9a-f]{64}$');

  final String versionName;
  final int buildNumber;
  final int minSupportedBuild;
  final String storageType;
  final int fileSizeBytes;
  final String sha256;
  final String changelog;
  final String downloadUrl;
  final String? publishedAt;

  const AppReleaseInfo({
    required this.versionName,
    required this.buildNumber,
    required this.minSupportedBuild,
    required this.storageType,
    required this.fileSizeBytes,
    required this.sha256,
    required this.changelog,
    required this.downloadUrl,
    this.publishedAt,
  });

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  /// Parses the response from `GET /app/version`.
  /// Returns `null` when `has_release` is not `true` or required fields are missing.
  static AppReleaseInfo? tryFromVersionResponse(Map<String, dynamic> json) {
    if (json['has_release'] != true) return null;

    final versionName = (json['version_name'] ?? '').toString().trim();
    final buildNumber = _parseInt(json['build_number']);
    final minSupportedBuild = _parseInt(
      json['min_supported_build'],
      fallback: 1,
    );
    final storageType =
        (json['storage_type'] ?? 'github_public').toString().trim();
    final fileSizeBytes = _parseInt(json['file_size_bytes']);
    final sha256 = (json['sha256'] ?? '').toString().trim().toLowerCase();
    final changelog = (json['changelog'] ?? '').toString().trim();
    final downloadUrl = (json['download_url'] ?? '').toString().trim();
    final rawPublishedAt = json['published_at']?.toString().trim();
    final publishedAt =
        (rawPublishedAt != null && rawPublishedAt.isNotEmpty)
            ? rawPublishedAt
            : null;

    if (versionName.isEmpty || buildNumber <= 0 || downloadUrl.isEmpty) {
      return null;
    }

    return AppReleaseInfo(
      versionName: versionName,
      buildNumber: buildNumber,
      minSupportedBuild: minSupportedBuild > 0 ? minSupportedBuild : 1,
      storageType: storageType.isEmpty ? 'github_public' : storageType,
      fileSizeBytes: fileSizeBytes > 0 ? fileSizeBytes : 0,
      sha256: sha256,
      changelog: changelog,
      downloadUrl: downloadUrl,
      publishedAt: publishedAt,
    );
  }

  /// Ensures the download URL uses HTTPS and points to an allowed GitHub host.
  bool get isValidHttpsDownloadUrl {
    final uri = Uri.tryParse(downloadUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return false;
    }
    final host = uri.host.toLowerCase();
    if (kAllowedDownloadHosts.contains(host)) {
      return true;
    }
    for (final suffix in kAllowedDownloadHostSuffixes) {
      if (host.endsWith(suffix)) {
        return true;
      }
    }
    return false;
  }

  /// Ensures SHA-256 is a 64-character lowercase hex digest.
  bool get isValidSha256 => _sha256Regex.hasMatch(sha256);

  String get formattedFileSize => formatBytes(fileSizeBytes);

  /// Formats byte counts cleanly with Indonesian comma decimal separator.
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const int kb = 1024;
    const int mb = 1024 * 1024;
    if (bytes < kb) {
      return '$bytes B';
    }
    if (bytes < mb) {
      final value = (bytes / kb).toStringAsFixed(1).replaceAll('.', ',');
      return '$value KB';
    }
    final value = (bytes / mb).toStringAsFixed(1).replaceAll('.', ',');
    return '$value MB';
  }
}
