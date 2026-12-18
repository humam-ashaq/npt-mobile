import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/sync/sync_config.dart';
import 'package:npt_mobile/core/sync/sync_service.dart';

class SyncStatusAction extends StatelessWidget {
  final bool navigateOnly;

  const SyncStatusAction({
    super.key,
    this.navigateOnly = false,
  });

  void _openSyncPage() {
    if (Get.currentRoute == '/sinkronisasi-cloud') return;
    Get.toNamed('/sinkronisasi-cloud');
  }

  Future<void> _handleTap(SyncController syncCtrl) async {
    if (navigateOnly ||
        !syncCtrl.isConfigured.value ||
        syncCtrl.status.value == SyncStatus.unconfigured ||
        syncCtrl.status.value == SyncStatus.error) {
      _openSyncPage();
      return;
    }

    if (syncCtrl.isSyncing.value) {
      Get.snackbar(
        'Sinkronisasi Cloud',
        'Sinkronisasi sedang berjalan...',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    final result = await syncCtrl.syncNow(manual: true);
    if (Get.overlayContext != null) {
      Get.snackbar(
        result.ok ? 'Sinkronisasi Cloud' : 'Status Sinkronisasi',
        result.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: result.ok
            ? const Color(0xFF0F3D68)
            : (result.status == SyncStatus.offline
                ? Colors.orange.shade800
                : Colors.red.shade700),
        colorText: Colors.white,
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 3),
        mainButton: TextButton(
          onPressed: () {
            if (Get.isSnackbarOpen) {
              Get.closeCurrentSnackbar();
            }
            _openSyncPage();
          },
          child: const Text(
            'Pengaturan',
            style: TextStyle(
              color: Color(0xFFEAC775),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final syncCtrl = Get.isRegistered<SyncController>()
        ? Get.find<SyncController>()
        : Get.put(SyncController(), permanent: true);

    return Obx(() {
      final st = syncCtrl.status.value;
      final pending = syncCtrl.pendingCount.value;
      final syncing = syncCtrl.isSyncing.value || st == SyncStatus.syncing;

      IconData iconData;
      Color iconColor;
      String tooltip;

      if (syncing) {
        iconData = Icons.sync;
        iconColor = const Color(0xFF0F3D68);
        tooltip = 'Menyinkronkan data...';
      } else {
        switch (st) {
          case SyncStatus.unconfigured:
            iconData = Icons.cloud_off_outlined;
            iconColor = Colors.grey.shade600;
            tooltip = 'Sinkronisasi Cloud belum dikonfigurasi (Ketuk untuk atur)';
            break;
          case SyncStatus.error:
            iconData = Icons.sync_problem_rounded;
            iconColor = Colors.red.shade700;
            tooltip = 'Gangguan sinkronisasi (Ketuk untuk periksa)';
            break;
          case SyncStatus.offline:
            iconData = Icons.cloud_off_rounded;
            iconColor = Colors.orange.shade800;
            tooltip = pending > 0
                ? 'Offline ($pending perubahan tersimpan lokal)'
                : 'Offline';
            break;
          case SyncStatus.idle:
            iconData = pending > 0
                ? Icons.cloud_upload_outlined
                : Icons.cloud_queue_rounded;
            iconColor = pending > 0
                ? Colors.amber.shade800
                : const Color(0xFF0F3D68);
            tooltip = pending > 0
                ? '$pending data belum terkirim (Ketuk untuk sinkron)'
                : 'Ketuk untuk sinkronisasi sekarang';
            break;
          case SyncStatus.synced:
            iconData = pending > 0
                ? Icons.cloud_upload_outlined
                : Icons.cloud_done_outlined;
            iconColor = pending > 0
                ? Colors.amber.shade800
                : Colors.green.shade700;
            tooltip = pending > 0
                ? '$pending data belum terkirim (Ketuk untuk sinkron)'
                : 'Tersinkron dengan Cloud (Ketuk untuk sinkron ulang)';
            break;
          case SyncStatus.syncing:
            iconData = Icons.sync;
            iconColor = const Color(0xFF0F3D68);
            tooltip = 'Menyinkronkan data...';
            break;
        }
      }

      return Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _handleTap(syncCtrl),
          onLongPress: _openSyncPage,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (syncing)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Color(0xFF0F3D68),
                    ),
                  )
                else
                  Icon(iconData, color: iconColor, size: 24),
                if (!syncing &&
                    pending > 0 &&
                    st != SyncStatus.unconfigured)
                  Positioned(
                    right: -5,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 15,
                        minHeight: 15,
                      ),
                      decoration: BoxDecoration(
                        color: st == SyncStatus.error
                            ? Colors.red.shade700
                            : const Color(0xFF0F3D68),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text(
                        pending > 99 ? '99+' : '$pending',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
