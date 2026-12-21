import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:npt_mobile/core/sync/sync_service.dart';
import 'package:npt_mobile/modules/app_update/models/app_release_info.dart';
import 'package:npt_mobile/modules/app_update/services/app_update_service.dart';
import 'package:npt_mobile/modules/app_update/widgets/app_update_dialog.dart';

class AppUpdateController extends GetxController {
  static AppUpdateController ensureRegistered() {
    if (Get.isRegistered<AppUpdateController>()) {
      return Get.find<AppUpdateController>();
    }
    return Get.put(AppUpdateController(), permanent: true);
  }

  static const String kPrefLastUpdateCheckAt = 'last_update_check_at';
  static const String kPrefDismissedBuildNumber = 'app_update_dismissed_build';
  static const Duration kSilentCheckThrottle = Duration(hours: 6);

  final AppUpdateService _service = AppUpdateService();

  // Reactive state
  final RxString versionName = '0.0.0'.obs;
  final RxInt localBuildNumber = 1.obs;
  final RxString currentVersionLabel = 'v0.0.0 (Build 1)'.obs;
  final RxnString lastCheckedAt = RxnString();

  final RxBool isChecking = false.obs;
  final RxBool isDownloading = false.obs;
  final RxBool isVerifying = false.obs;
  final RxBool isInstalling = false.obs;

  final RxDouble downloadProgress = 0.0.obs;
  final RxInt downloadedBytes = 0.obs;
  final RxInt totalBytes = 0.obs;
  final RxString statusMessage = ''.obs;
  final Rxn<AppReleaseInfo> latestRelease = Rxn<AppReleaseInfo>();
  final RxnString errorMessage = RxnString();
  final Rxn<File> verifiedLocalApk = Rxn<File>();

  CancelToken? _cancelToken;
  bool _isDialogOpen = false;
  bool _startupTasksRan = false;
  Future<void>? _initFuture;

  @override
  void onInit() {
    super.onInit();
    _initFuture = _initializeAsync();
  }

  @override
  void onClose() {
    _cancelToken?.cancel('Controller disposed');
    _service.dispose();
    super.onClose();
  }

  Future<void> _initializeAsync() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final parsedBuild = int.tryParse(info.buildNumber.trim()) ?? 1;
      versionName.value = info.version;
      localBuildNumber.value = parsedBuild > 0 ? parsedBuild : 1;
      currentVersionLabel.value =
          'v${versionName.value} (Build ${localBuildNumber.value})';
    } catch (e) {
      debugPrint('[AppUpdateController] PackageInfo error: $e');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCheck = prefs.getString(kPrefLastUpdateCheckAt)?.trim();
      if (savedCheck != null && savedCheck.isNotEmpty) {
        lastCheckedAt.value = savedCheck;
      }
    } catch (e) {
      debugPrint('[AppUpdateController] SharedPreferences read error: $e');
    }
  }

  /// Strict integer comparison by build number (never string comparison on versionName).
  bool isUpdateAvailable(AppReleaseInfo remote) =>
      remote.buildNumber > localBuildNumber.value;

  bool isForceUpdate(AppReleaseInfo remote) =>
      isUpdateAvailable(remote) &&
      localBuildNumber.value < remote.minSupportedBuild;

  Future<void> runStartupTasks() async {
    if (_startupTasksRan) return;
    _startupTasksRan = true;

    await (_initFuture ?? Future<void>.value());
    await _service.cleanupOldApks(localBuildNumber.value);
    await checkForUpdatesSilently();
  }

  Future<void> checkForUpdatesSilently() async {
    await (_initFuture ?? Future<void>.value());
    if (!Get.isRegistered<SyncController>()) return;

    final creds = await Get.find<SyncController>().readStoredCredentials();
    if (creds.deviceId.trim().isEmpty || creds.deviceToken.trim().isEmpty) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawLastCheck = prefs.getString(kPrefLastUpdateCheckAt)?.trim();
      if (rawLastCheck != null && rawLastCheck.isNotEmpty) {
        final lastCheckTime = DateTime.tryParse(rawLastCheck)?.toUtc();
        if (lastCheckTime != null &&
            DateTime.now().toUtc().difference(lastCheckTime) <
                kSilentCheckThrottle) {
          return;
        }
      }

      final release = await _service.fetchLatestRelease(
        baseUrl: creds.baseUrl,
        deviceId: creds.deviceId,
        deviceToken: creds.deviceToken,
      );

      final nowIso = DateTime.now().toUtc().toIso8601String();
      await prefs.setString(kPrefLastUpdateCheckAt, nowIso);
      lastCheckedAt.value = nowIso;

      if (release == null || !isUpdateAvailable(release)) {
        return;
      }

      final force = isForceUpdate(release);
      if (!force) {
        final dismissedBuild = prefs.getInt(kPrefDismissedBuildNumber);
        if (dismissedBuild == release.buildNumber) {
          return;
        }
      }

      latestRelease.value = release;
      errorMessage.value = null;
      verifiedLocalApk.value = await _service.findExistingVerifiedApk(release);

      await showUpdateDialog(release, isForce: force);
    } catch (e) {
      // Never block or interrupt offline startup on background check failure.
      debugPrint('[AppUpdateController] Silent update check skipped: $e');
    }
  }

  Future<void> checkForUpdatesManually() async {
    await (_initFuture ?? Future<void>.value());
    if (isChecking.value || isDownloading.value || isVerifying.value) return;

    if (!Get.isRegistered<SyncController>()) {
      _showSnackbar(
        title: 'Belum Terhubung',
        message: 'Konfigurasikan Sinkronisasi Cloud terlebih dahulu untuk memeriksa pembaruan.',
        backgroundColor: Colors.orange.shade800,
      );
      return;
    }

    final creds = await Get.find<SyncController>().readStoredCredentials();
    if (creds.deviceId.trim().isEmpty || creds.deviceToken.trim().isEmpty) {
      _showSnackbar(
        title: 'Perangkat Belum Terhubung',
        message: 'Isi Device ID & Token lalu tekan "Simpan & Tes Koneksi" terlebih dahulu.',
        backgroundColor: Colors.orange.shade800,
      );
      return;
    }

    isChecking.value = true;
    try {
      final release = await _service.fetchLatestRelease(
        baseUrl: creds.baseUrl,
        deviceId: creds.deviceId,
        deviceToken: creds.deviceToken,
      );

      final nowIso = DateTime.now().toUtc().toIso8601String();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kPrefLastUpdateCheckAt, nowIso);
      lastCheckedAt.value = nowIso;

      if (release == null) {
        _showSnackbar(
          title: 'Belum Ada Rilis',
          message: 'Belum ada rilis pembaruan yang tersedia di server.',
          backgroundColor: const Color(0xFF0F3D68),
        );
        return;
      }

      if (!isUpdateAvailable(release)) {
        _showSnackbar(
          title: 'Sudah Versi Terbaru',
          message:
              'Aplikasi sudah versi terbaru (v${versionName.value} · Build ${localBuildNumber.value}).',
          backgroundColor: Colors.green.shade700,
        );
        return;
      }

      latestRelease.value = release;
      errorMessage.value = null;
      verifiedLocalApk.value = await _service.findExistingVerifiedApk(release);

      await showUpdateDialog(release, isForce: isForceUpdate(release));
    } on AppUpdateException catch (e) {
      _showSnackbar(
        title: 'Gagal Memeriksa Pembaruan',
        message: e.message,
        backgroundColor: e.code == AppUpdateErrorCode.network
            ? Colors.orange.shade800
            : Colors.red.shade700,
      );
    } catch (e) {
      _showSnackbar(
        title: 'Gagal Memeriksa Pembaruan',
        message: 'Terjadi kesalahan: $e',
        backgroundColor: Colors.red.shade700,
      );
    } finally {
      isChecking.value = false;
    }
  }

  Future<void> startDownloadAndInstall(AppReleaseInfo release) async {
    if (isDownloading.value || isVerifying.value || isInstalling.value) return;

    errorMessage.value = null;
    downloadProgress.value = 0.0;
    downloadedBytes.value = 0;
    totalBytes.value = release.fileSizeBytes;
    statusMessage.value = 'Mengunduh pembaruan...';
    isDownloading.value = true;
    isVerifying.value = false;
    isInstalling.value = false;

    final cancelToken = CancelToken();
    _cancelToken = cancelToken;

    try {
      final apkFile = await _service.downloadAndVerifyApk(
        release: release,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          downloadedBytes.value = received;
          final effectiveTotal = total > 0 ? total : release.fileSizeBytes;
          totalBytes.value = effectiveTotal;
          if (effectiveTotal > 0) {
            final ratio = received / effectiveTotal;
            downloadProgress.value = ratio.clamp(0.0, 1.0);
          }
        },
        onVerifying: () {
          isDownloading.value = false;
          isVerifying.value = true;
          statusMessage.value = 'Memverifikasi integritas file...';
        },
      );

      verifiedLocalApk.value = apkFile;
      isDownloading.value = false;
      isVerifying.value = false;

      await installVerifiedApk(apkFile);
    } on AppUpdateException catch (e) {
      isDownloading.value = false;
      isVerifying.value = false;
      if (e.code == AppUpdateErrorCode.cancelled) {
        statusMessage.value = '';
        errorMessage.value = null;
      } else {
        statusMessage.value = '';
        errorMessage.value = e.message;
      }
    } catch (e) {
      isDownloading.value = false;
      isVerifying.value = false;
      statusMessage.value = '';
      errorMessage.value = 'Terjadi kesalahan saat mengunduh pembaruan: $e';
    } finally {
      if (identical(_cancelToken, cancelToken)) {
        _cancelToken = null;
      }
    }
  }

  Future<void> installVerifiedApk(File apkFile) async {
    if (isInstalling.value) return;

    isInstalling.value = true;
    errorMessage.value = null;
    statusMessage.value = 'Membuka installer...';

    try {
      final result = await _service.launchInstaller(apkFile);
      if (result.ok) {
        statusMessage.value = result.message;
      } else {
        statusMessage.value = '';
        errorMessage.value = result.message;
      }
    } finally {
      isInstalling.value = false;
    }
  }

  void cancelDownload() {
    _cancelToken?.cancel('Dibatalkan oleh pengguna');
  }

  Future<void> dismissOptionalRelease(int buildNumber) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(kPrefDismissedBuildNumber, buildNumber);
    } catch (e) {
      debugPrint('[AppUpdateController] Failed to save dismiss flag: $e');
    }
  }

  Future<void> showUpdateDialog(
    AppReleaseInfo release, {
    required bool isForce,
  }) async {
    if (_isDialogOpen || Get.isDialogOpen == true) return;
    _isDialogOpen = true;
    try {
      await showAppUpdateDialogWidget(
        controller: this,
        release: release,
        isForce: isForce,
      );
    } finally {
      _isDialogOpen = false;
    }
  }

  void _showSnackbar({
    required String title,
    required String message,
    required Color backgroundColor,
  }) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: backgroundColor,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 4),
    );
  }
}
