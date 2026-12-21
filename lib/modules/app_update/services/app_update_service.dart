import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:npt_mobile/core/sync/sync_config.dart';
import 'package:npt_mobile/modules/app_update/models/app_release_info.dart';

enum AppUpdateErrorCode {
  unconfigured,
  invalidMetadata,
  network,
  unauthorized,
  serverError,
  cancelled,
  httpStatus,
  htmlResponse,
  sizeMismatch,
  checksumMismatch,
  storageError,
  installFailed,
}

class AppUpdateException implements Exception {
  final AppUpdateErrorCode code;
  final String message;

  const AppUpdateException(this.code, this.message);

  @override
  String toString() => message;
}

class AppUpdateService {
  static const String _updatesDirName = 'app_updates';
  static final RegExp _apkFileNameRegex = RegExp(r'^npt_mobile_b(\d+)\.apk$');

  /// Client 1: Dedicated Worker metadata client.
  /// Auth headers (`Authorization` + `X-Device-Id`) are passed ONLY to `GET /app/version`.
  final Dio _metadataDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: const <String, dynamic>{
        'Accept': 'application/json',
      },
    ),
  );

  /// Client 2: Completely isolated, bare APK download client.
  /// NO baseUrl, NO Authorization header, NO X-Device-Id header, NO interceptors.
  /// Used strictly for downloading public GitHub Release APK assets.
  final Dio _downloadDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 5),
      followRedirects: true,
      maxRedirects: 5,
      headers: const <String, dynamic>{},
    ),
  );

  void dispose() {
    _metadataDio.close();
    _downloadDio.close();
  }

  /// Queries `GET /app/version` on the Sync Worker using `_metadataDio`.
  Future<AppReleaseInfo?> fetchLatestRelease({
    required String baseUrl,
    required String deviceId,
    required String deviceToken,
  }) async {
    final normalizedBaseUrl = SyncConfig.normalizeBaseUrl(baseUrl);
    final cleanDeviceId = deviceId.trim();
    final cleanToken = deviceToken.trim();

    if (cleanDeviceId.isEmpty || cleanToken.isEmpty) {
      throw const AppUpdateException(
        AppUpdateErrorCode.unconfigured,
        'Perangkat belum terhubung ke Sinkronisasi Cloud.',
      );
    }

    try {
      final response = await _metadataDio.get<dynamic>(
        '$normalizedBaseUrl/app/version',
        options: Options(
          headers: <String, String>{
            'Authorization': 'Bearer $cleanToken',
            'X-Device-Id': cleanDeviceId,
          },
        ),
      );

      if (response.statusCode != 200) {
        throw AppUpdateException(
          AppUpdateErrorCode.serverError,
          'Server mengembalikan status HTTP ${response.statusCode}.',
        );
      }

      final data = response.data;
      if (data is! Map) {
        throw const AppUpdateException(
          AppUpdateErrorCode.invalidMetadata,
          'Format respons versi dari server tidak valid.',
        );
      }

      return AppReleaseInfo.tryFromVersionResponse(
        Map<String, dynamic>.from(data),
      );
    } on AppUpdateException {
      rethrow;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw const AppUpdateException(
          AppUpdateErrorCode.unauthorized,
          'Autentikasi perangkat gagal (401). Periksa kredensial di Sinkronisasi Cloud.',
        );
      }
      if (_isNetworkError(e)) {
        throw const AppUpdateException(
          AppUpdateErrorCode.network,
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        );
      }
      final status = e.response?.statusCode;
      throw AppUpdateException(
        AppUpdateErrorCode.serverError,
        status != null
            ? 'Gagal memeriksa pembaruan (HTTP $status).'
            : 'Gagal memeriksa pembaruan dari server.',
      );
    } catch (e) {
      throw AppUpdateException(
        AppUpdateErrorCode.serverError,
        'Terjadi kesalahan saat memeriksa pembaruan: $e',
      );
    }
  }

  Future<Directory> _getUpdatesDir() async {
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory('${tempDir.path}/$_updatesDirName');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    return updatesDir;
  }

  Future<File> _getTargetApkFile(int buildNumber) async {
    final dir = await _getUpdatesDir();
    return File('${dir.path}/npt_mobile_b$buildNumber.apk');
  }

  Future<File> _getPartApkFile(int buildNumber) async {
    final dir = await _getUpdatesDir();
    return File('${dir.path}/npt_mobile_b$buildNumber.apk.part');
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// Checks whether a verified APK for [release] already exists locally.
  /// Deletes corrupted or mismatched files safely.
  Future<File?> findExistingVerifiedApk(AppReleaseInfo release) async {
    if (!release.isValidSha256) return null;

    try {
      final apkFile = await _getTargetApkFile(release.buildNumber);
      if (!await apkFile.exists()) return null;

      if (release.fileSizeBytes > 0) {
        final actualSize = await apkFile.length();
        if (actualSize != release.fileSizeBytes) {
          await _deleteQuietly(apkFile);
          return null;
        }
      }

      final digest = await sha256.bind(apkFile.openRead()).first;
      final actualHash = digest.toString().toLowerCase();
      if (actualHash != release.sha256) {
        await _deleteQuietly(apkFile);
        return null;
      }

      return apkFile;
    } catch (_) {
      return null;
    }
  }

  /// Downloads APK strictly from [release.downloadUrl] using the isolated `_downloadDio`,
  /// verifies HTTP 200, non-HTML content type, byte length, and streaming SHA-256 checksum,
  /// then atomically renames `.part` to `.apk`.
  Future<File> downloadAndVerifyApk({
    required AppReleaseInfo release,
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
    VoidCallback? onVerifying,
  }) async {
    if (!release.isValidHttpsDownloadUrl) {
      throw const AppUpdateException(
        AppUpdateErrorCode.invalidMetadata,
        'URL unduhan pembaruan tidak valid atau tidak menggunakan domain HTTPS yang diizinkan.',
      );
    }

    if (!release.isValidSha256) {
      throw const AppUpdateException(
        AppUpdateErrorCode.invalidMetadata,
        'Metadata checksum SHA-256 rilis tidak valid.',
      );
    }

    final File partFile = await _getPartApkFile(release.buildNumber);
    final File targetFile = await _getTargetApkFile(release.buildNumber);

    await _deleteQuietly(partFile);

    try {
      // Always start and retry from the original release.downloadUrl (never cache 302 targets).
      final response = await _downloadDio.download(
        release.downloadUrl,
        partFile.path,
        cancelToken: cancelToken,
        deleteOnError: true,
        options: Options(
          headers: const <String, dynamic>{},
          followRedirects: true,
          maxRedirects: 5,
        ),
        onReceiveProgress: onProgress,
      );

      final statusCode = response.statusCode ?? 0;
      if (statusCode != 200) {
        await _deleteQuietly(partFile);
        throw AppUpdateException(
          AppUpdateErrorCode.httpStatus,
          'Unduhan gagal dengan status HTTP $statusCode. Silakan coba lagi.',
        );
      }

      final contentType =
          response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ??
              '';
      if (contentType.contains('text/html')) {
        await _deleteQuietly(partFile);
        throw const AppUpdateException(
          AppUpdateErrorCode.htmlResponse,
          'Server unduhan mengembalikan halaman HTML, bukan file APK. Silakan coba lagi nanti.',
        );
      }

      onVerifying?.call();

      if (!await partFile.exists()) {
        throw const AppUpdateException(
          AppUpdateErrorCode.storageError,
          'File unduhan tidak ditemukan setelah proses selesai.',
        );
      }

      if (release.fileSizeBytes > 0) {
        final actualSize = await partFile.length();
        if (actualSize != release.fileSizeBytes) {
          await _deleteQuietly(partFile);
          throw AppUpdateException(
            AppUpdateErrorCode.sizeMismatch,
            'Ukuran file tidak sesuai (${AppReleaseInfo.formatBytes(actualSize)} dari ${release.formattedFileSize}). File dihapus demi keamanan.',
          );
        }
      }

      final digest = await sha256.bind(partFile.openRead()).first;
      final actualHash = digest.toString().toLowerCase();
      if (actualHash != release.sha256) {
        await _deleteQuietly(partFile);
        throw const AppUpdateException(
          AppUpdateErrorCode.checksumMismatch,
          'Verifikasi integritas SHA-256 gagal. File rusak atau tidak cocok dan telah dihapus.',
        );
      }

      await _deleteQuietly(targetFile);
      return await partFile.rename(targetFile.path);
    } on AppUpdateException {
      rethrow;
    } on DioException catch (e) {
      await _deleteQuietly(partFile);
      if (CancelToken.isCancel(e)) {
        throw const AppUpdateException(
          AppUpdateErrorCode.cancelled,
          'Unduhan dibatalkan.',
        );
      }
      final status = e.response?.statusCode;
      if (status != null) {
        throw AppUpdateException(
          AppUpdateErrorCode.httpStatus,
          'Unduhan gagal (HTTP $status). Silakan coba lagi.',
        );
      }
      if (_isNetworkError(e)) {
        throw const AppUpdateException(
          AppUpdateErrorCode.network,
          'Koneksi terputus saat mengunduh pembaruan. Silakan coba lagi.',
        );
      }
      throw const AppUpdateException(
        AppUpdateErrorCode.network,
        'Gagal mengunduh file pembaruan. Silakan coba lagi.',
      );
    } catch (e) {
      await _deleteQuietly(partFile);
      throw AppUpdateException(
        AppUpdateErrorCode.storageError,
        'Terjadi kesalahan saat menyimpan atau memverifikasi file: $e',
      );
    }
  }

  /// Deletes stale `.part` files and older `.apk` files (build number <= [currentBuildNumber]).
  Future<void> cleanupOldApks(int currentBuildNumber) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final updatesDir = Directory('${tempDir.path}/$_updatesDirName');
      if (!await updatesDir.exists()) return;

      final entries = updatesDir.listSync();
      for (final entity in entries) {
        if (entity is! File) continue;
        final fileName = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : '';

        if (fileName.endsWith('.part')) {
          await _deleteQuietly(entity);
          continue;
        }

        final match = _apkFileNameRegex.firstMatch(fileName);
        if (match != null) {
          final build = int.tryParse(match.group(1) ?? '');
          if (build != null && build <= currentBuildNumber) {
            await _deleteQuietly(entity);
          }
        }
      }
    } catch (e) {
      debugPrint('[AppUpdateService] cleanupOldApks error: $e');
    }
  }

  /// Triggers the Android package installer via `open_filex`.
  Future<({bool ok, String message})> launchInstaller(File apkFile) async {
    try {
      final result = await OpenFilex.open(
        apkFile.path,
        type: 'application/vnd.android.package-archive',
      );

      switch (result.type) {
        case ResultType.done:
          return (
            ok: true,
            message:
                'Installer Android dibuka. Ikuti petunjuk di layar untuk memasang pembaruan.',
          );
        case ResultType.fileNotFound:
          return (
            ok: false,
            message:
                'File APK tidak ditemukan. Silakan unduh ulang pembaruan.',
          );
        case ResultType.noAppToOpen:
          return (
            ok: false,
            message:
                'Tidak ada aplikasi installer APK yang tersedia di perangkat ini.',
          );
        case ResultType.permissionDenied:
          return (
            ok: false,
            message:
                "Izin pemasangan ditolak. Aktifkan 'Izinkan dari sumber ini' di Pengaturan Android jika diminta, lalu coba pasang lagi.",
          );
        case ResultType.error:
          final detail = result.message.trim();
          return (
            ok: false,
            message: detail.isNotEmpty
                ? "Gagal membuka installer: $detail. Aktifkan 'Izinkan dari sumber ini' di Pengaturan Android jika diminta, lalu coba pasang lagi."
                : "Gagal membuka installer. Aktifkan 'Izinkan dari sumber ini' di Pengaturan Android jika diminta, lalu coba pasang lagi.",
          );
      }
    } catch (e) {
      return (
        ok: false,
        message:
            "Gagal membuka installer ($e). Aktifkan 'Izinkan dari sumber ini' di Pengaturan Android jika diminta, lalu coba pasang lagi.",
      );
    }
  }

  bool _isNetworkError(DioException e) {
    if (e.error is HandshakeException || e.error is CertificateException) {
      return false;
    }
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.error is SocketException;
  }
}
