import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/app_update/controllers/app_update_controller.dart';
import 'package:npt_mobile/modules/app_update/models/app_release_info.dart';

Future<void> showAppUpdateDialogWidget({
  required AppUpdateController controller,
  required AppReleaseInfo release,
  required bool isForce,
}) {
  return Get.dialog<void>(
    AppUpdateDialog(
      controller: controller,
      release: release,
      isForce: isForce,
    ),
    barrierDismissible: false,
  );
}

class AppUpdateDialog extends StatelessWidget {
  final AppUpdateController controller;
  final AppReleaseInfo release;
  final bool isForce;

  const AppUpdateDialog({
    super.key,
    required this.controller,
    required this.release,
    required this.isForce,
  });

  static const Color _navy = Color(0xFF0F3D68);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isDownloading = controller.isDownloading.value;
      final isVerifying = controller.isVerifying.value;
      final isInstalling = controller.isInstalling.value;
      final isBusy = isDownloading || isVerifying || isInstalling;
      final progress = controller.downloadProgress.value;
      final downloaded = controller.downloadedBytes.value;
      final total = controller.totalBytes.value > 0
          ? controller.totalBytes.value
          : release.fileSizeBytes;
      final statusMsg = controller.statusMessage.value;
      final errMsg = controller.errorMessage.value;
      final localApk = controller.verifiedLocalApk.value;
      final hasLocalApk = localApk != null;
      final percentage = (progress * 100).clamp(0, 100).round();

      return PopScope(
        canPop: !isForce && !isBusy,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isForce
                      ? Colors.orange.shade50
                      : const Color(0xFFE8EFF7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isForce
                      ? Icons.system_update_rounded
                      : Icons.download_for_offline_outlined,
                  color: isForce ? Colors.orange.shade800 : _navy,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isForce ? 'Pembaruan Wajib' : 'Pembaruan Tersedia',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: isForce ? Colors.orange.shade900 : _navy,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Version jump & file size badge
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'v${controller.versionName.value} (${controller.localBuildNumber.value})  →  v${release.versionName} (${release.buildNumber})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: _navy,
                        ),
                      ),
                      if (release.fileSizeBytes > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Ukuran unduhan: ${release.formattedFileSize}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Scrollable changelog
                const Text(
                  'Catatan Rilis:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 180),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      release.changelog.isNotEmpty
                          ? release.changelog
                          : '- Perbaikan dan peningkatan performa aplikasi.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ),

                // Download / Verify / Install progress
                if (isBusy) ...[
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: (isDownloading && total > 0) ? progress : null,
                    backgroundColor: Colors.grey.shade200,
                    color: _navy,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          statusMsg.isNotEmpty
                              ? statusMsg
                              : 'Memproses pembaruan...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ),
                      if (isDownloading && total > 0) ...[
                        const SizedBox(width: 8),
                        Text(
                          '$percentage%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _navy,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isDownloading && total > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${AppReleaseInfo.formatBytes(downloaded)} / ${AppReleaseInfo.formatBytes(total)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],

                // Verified APK info message when idle
                if (!isBusy && hasLocalApk && errMsg == null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 18,
                          color: Colors.green.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            statusMsg.isNotEmpty
                                ? statusMsg
                                : 'File pembaruan sudah diunduh dan terverifikasi. Siap dipasang.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Error box
                if (!isBusy && errMsg != null && errMsg.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errMsg,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Text(
                  "Jika diminta Android, aktifkan 'Izinkan instalasi dari sumber ini' lalu ulangi pemasangan.",
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          actions: _buildActions(
            context: context,
            isDownloading: isDownloading,
            isBusy: isBusy,
            hasLocalApk: hasLocalApk,
            localApk: localApk,
            hasError: errMsg != null && errMsg.isNotEmpty,
          ),
        ),
      );
    });
  }

  List<Widget> _buildActions({
    required BuildContext context,
    required bool isDownloading,
    required bool isBusy,
    required bool hasLocalApk,
    required File? localApk,
    required bool hasError,
  }) {
    if (isDownloading) {
      return [
        TextButton(
          onPressed: controller.cancelDownload,
          child: Text(
            'Batal',
            style: TextStyle(
              color: Colors.red.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ];
    }

    if (isBusy) {
      return const [];
    }

    final actions = <Widget>[];

    if (!isForce) {
      actions.add(
        TextButton(
          onPressed: () async {
            await controller.dismissOptionalRelease(release.buildNumber);
            if (Get.isDialogOpen == true) {
              Get.back<void>();
            }
          },
          child: const Text('Update Nanti'),
        ),
      );
    }

    if (hasLocalApk && localApk != null) {
      actions.add(
        TextButton(
          onPressed: () => controller.startDownloadAndInstall(release),
          child: const Text('Unduh Ulang'),
        ),
      );
      actions.add(
        ElevatedButton.icon(
          onPressed: () => controller.installVerifiedApk(localApk),
          icon: const Icon(Icons.install_mobile_rounded, size: 18),
          label: const Text('Buka Installer'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _navy,
            foregroundColor: Colors.white,
          ),
        ),
      );
      return actions;
    }

    actions.add(
      ElevatedButton.icon(
        onPressed: () => controller.startDownloadAndInstall(release),
        icon: Icon(
          hasError ? Icons.refresh_rounded : Icons.download_rounded,
          size: 18,
        ),
        label: Text(hasError ? 'Coba Lagi' : 'Update Sekarang'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
        ),
      ),
    );
    return actions;
  }
}
