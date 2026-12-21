import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:npt_mobile/core/sync/sync_config.dart';
import 'package:npt_mobile/core/sync/sync_service.dart';
import 'package:npt_mobile/modules/app_update/controllers/app_update_controller.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

class SinkronisasiCloudPage extends StatefulWidget {
  const SinkronisasiCloudPage({super.key});

  @override
  State<SinkronisasiCloudPage> createState() => _SinkronisasiCloudPageState();
}

class _SinkronisasiCloudPageState extends State<SinkronisasiCloudPage> {
  final _formKey = GlobalKey<FormState>();
  final _deviceIdCtrl = TextEditingController();
  final _deviceTokenCtrl = TextEditingController();
  final _baseUrlCtrl = TextEditingController(
    text: SyncConfig.kDefaultSyncBaseUrl,
  );

  final SyncController _syncCtrl = Get.isRegistered<SyncController>()
      ? Get.find<SyncController>()
      : Get.put(SyncController(), permanent: true);
  final AppUpdateController _appUpdateCtrl =
      AppUpdateController.ensureRegistered();

  bool _obscureToken = true;
  bool _isTestingConnection = false;
  bool _isLoadingInitial = true;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _deviceIdCtrl.dispose();
    _deviceTokenCtrl.dispose();
    _baseUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    final creds = await _syncCtrl.readStoredCredentials();
    if (!mounted) return;
    setState(() {
      _deviceIdCtrl.text = creds.deviceId;
      _deviceTokenCtrl.text = creds.deviceToken;
      _baseUrlCtrl.text = creds.baseUrl.isNotEmpty
          ? creds.baseUrl
          : SyncConfig.kDefaultSyncBaseUrl;
      _isLoadingInitial = false;
    });
    await _syncCtrl.refreshPendingCount();
  }

  String _formatLastSync(String? rawIso) {
    if (rawIso == null || rawIso.trim().isEmpty) {
      return 'Belum pernah';
    }
    final parsed = DateTime.tryParse(rawIso.trim());
    if (parsed == null) return rawIso;
    final local = parsed.toLocal();
    return '${DateFormat('dd MMM yyyy, HH:mm').format(local)} WIB';
  }

  ({String label, Color bgColor, Color fgColor, IconData icon})
  _statusVisuals(SyncStatus status) {
    switch (status) {
      case SyncStatus.unconfigured:
        return (
          label: 'Belum Terhubung',
          bgColor: Colors.grey.shade200,
          fgColor: Colors.grey.shade800,
          icon: Icons.cloud_off_outlined,
        );
      case SyncStatus.idle:
        return (
          label: 'Siap Sinkron',
          bgColor: Colors.blue.shade50,
          fgColor: const Color(0xFF0F3D68),
          icon: Icons.cloud_queue_rounded,
        );
      case SyncStatus.syncing:
        return (
          label: 'Menyinkronkan...',
          bgColor: Colors.blue.shade50,
          fgColor: const Color(0xFF0F3D68),
          icon: Icons.sync,
        );
      case SyncStatus.synced:
        return (
          label: 'Tersinkron',
          bgColor: Colors.green.shade50,
          fgColor: Colors.green.shade800,
          icon: Icons.cloud_done_rounded,
        );
      case SyncStatus.offline:
        return (
          label: 'Offline',
          bgColor: Colors.orange.shade50,
          fgColor: Colors.orange.shade900,
          icon: Icons.cloud_off_rounded,
        );
      case SyncStatus.error:
        return (
          label: 'Gangguan',
          bgColor: Colors.red.shade50,
          fgColor: Colors.red.shade800,
          icon: Icons.error_outline_rounded,
        );
    }
  }

  InputDecoration _inputDecoration(
    String label, {
    String? hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.grey.shade50,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF0F3D68)),
      ),
    );
  }

  Future<void> _handleSaveAndTest() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final deviceId = _deviceIdCtrl.text.trim();
    final deviceToken = _deviceTokenCtrl.text.trim();
    final url = SyncConfig.normalizeBaseUrl(_baseUrlCtrl.text);
    _baseUrlCtrl.text = url;

    setState(() => _isTestingConnection = true);
    try {
      await _syncCtrl.saveConfiguration(
        deviceId: deviceId,
        deviceToken: deviceToken,
        rawBaseUrl: url,
      );

      final result = await _syncCtrl.testConnection(
        overrideBaseUrl: url,
        overrideDeviceId: deviceId,
        overrideToken: deviceToken,
      );

      if (!mounted) return;
      Get.snackbar(
        result.ok ? 'Koneksi Berhasil' : 'Tes Koneksi Gagal',
        result.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor:
            result.ok ? Colors.green.shade700 : Colors.red.shade700,
        colorText: Colors.white,
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 4),
      );
    } finally {
      if (mounted) {
        setState(() => _isTestingConnection = false);
      }
    }
  }

  Future<void> _handleSyncNow() async {
    FocusScope.of(context).unfocus();
    if (!_syncCtrl.isConfigured.value) {
      Get.snackbar(
        'Belum Dikonfigurasi',
        'Isi Device ID & Token lalu tekan "Simpan & Tes Koneksi" terlebih dahulu.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.shade800,
        colorText: Colors.white,
        margin: const EdgeInsets.all(12),
      );
      return;
    }

    final result = await _syncCtrl.syncNow(manual: true);
    if (!mounted) return;
    Get.snackbar(
      result.ok ? 'Sinkronisasi Selesai' : 'Sinkronisasi Tertunda',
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
    );
  }

  Future<void> _confirmUnlinkDevice() async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Putuskan Perangkat?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F3D68),
          ),
        ),
        content: const Text(
          'Kredensial sinkronisasi pada perangkat ini akan dihapus dan kursor sinkronisasi direset agar penyambungan ulang berikutnya menarik data secara utuh.\n\n'
          'Seluruh data acara, invoice, klien, dan vendor di HP ini tetap tersimpan aman.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _syncCtrl.unlinkDevice(resetCursor: true);
    if (!mounted) return;
    setState(() {
      _deviceTokenCtrl.clear();
    });

    Get.snackbar(
      'Perangkat Diputuskan',
      'Sinkronisasi cloud dinonaktifkan. Data lokal tetap aman di perangkat ini.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF0F3D68),
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: canPop
          ? null
          : const AppDrawer(currentRoute: '/sinkronisasi-cloud'),
      appBar: AppBar(
        title: const Text(
          'Sinkronisasi Cloud',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
      ),
      body: _isLoadingInitial
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Status Summary Card
                    Obx(() {
                      final visuals = _statusVisuals(_syncCtrl.status.value);
                      final pending = _syncCtrl.pendingCount.value;
                      final lastSyncText =
                          _formatLastSync(_syncCtrl.lastSyncAt.value);
                      final errText = _syncCtrl.lastError.value;
                      final syncing = _syncCtrl.isSyncing.value;

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Status Sinkronisasi',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Color(0xFF0F3D68),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: visuals.bgColor,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (syncing)
                                        SizedBox(
                                          width: 13,
                                          height: 13,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: visuals.fgColor,
                                          ),
                                        )
                                      else
                                        Icon(
                                          visuals.icon,
                                          size: 15,
                                          color: visuals.fgColor,
                                        ),
                                      const SizedBox(width: 6),
                                      Text(
                                        visuals.label,
                                        style: TextStyle(
                                          color: visuals.fgColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            _buildInfoRow(
                              label: 'Terakhir Sync',
                              value: lastSyncText,
                              icon: Icons.history_rounded,
                            ),
                            const SizedBox(height: 10),
                            _buildInfoRow(
                              label: 'Data Belum Terkirim',
                              value: '$pending perubahan',
                              icon: Icons.cloud_upload_outlined,
                              valueColor: pending > 0
                                  ? Colors.orange.shade900
                                  : Colors.green.shade700,
                            ),
                            if (errText != null && errText.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.red.shade200,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      size: 18,
                                      color: Colors.red.shade700,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        errText,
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
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: 16),

                    // 2. Device Pairing & Worker Configuration Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Konfigurasi Perangkat',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF0F3D68),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Masukkan kredensial perangkat yang terdaftar pada Cloudflare D1.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const Divider(height: 24),
                          TextFormField(
                            controller: _deviceIdCtrl,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              'Device ID',
                              hint: 'Contoh: admin-utama-hp1',
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Device ID wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _deviceTokenCtrl,
                            obscureText: _obscureToken,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              'Device Token',
                              hint: 'Masukkan token rahasia perangkat',
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscureToken = !_obscureToken;
                                  });
                                },
                                icon: Icon(
                                  _obscureToken
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.grey.shade700,
                                ),
                                tooltip: _obscureToken
                                    ? 'Tampilkan Token'
                                    : 'Sembunyikan Token',
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Device Token wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _baseUrlCtrl,
                            autocorrect: false,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.done,
                            decoration: _inputDecoration(
                              'URL Worker',
                              hint: SyncConfig.kDefaultSyncBaseUrl,
                            ),
                            validator: (val) {
                              final trimmed = (val ?? '').trim();
                              if (trimmed.isEmpty) {
                                return 'URL Worker wajib diisi';
                              }
                              final uri = Uri.tryParse(trimmed);
                              if (uri == null ||
                                  (!uri.isScheme('https') &&
                                      !uri.isScheme('http')) ||
                                  uri.host.isEmpty) {
                                return 'Masukkan URL http/https yang valid';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 3. Action Buttons
                    Obx(() {
                      final busy =
                          _isTestingConnection || _syncCtrl.isSyncing.value;
                      final configured = _syncCtrl.isConfigured.value;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ElevatedButton.icon(
                            onPressed: busy ? null : _handleSaveAndTest,
                            icon: _isTestingConnection
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.verified_user_outlined),
                            label: Text(
                              _isTestingConnection
                                  ? 'Menguji Koneksi...'
                                  : 'Simpan & Tes Koneksi',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F3D68),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: busy ? null : _handleSyncNow,
                            icon: _syncCtrl.isSyncing.value
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF0F3D68),
                                    ),
                                  )
                                : const Icon(Icons.cloud_sync_outlined),
                            label: Text(
                              _syncCtrl.isSyncing.value
                                  ? 'Menyinkronkan...'
                                  : 'Sinkronkan Sekarang',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0F3D68),
                              side: const BorderSide(
                                color: Color(0xFF0F3D68),
                                width: 1.4,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          if (configured) ...[
                            const SizedBox(height: 16),
                            TextButton.icon(
                              onPressed: busy ? null : _confirmUnlinkDevice,
                              icon: Icon(
                                Icons.link_off_rounded,
                                color: Colors.red.shade700,
                              ),
                              label: Text(
                                'Putuskan Perangkat',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    }),
                    const SizedBox(height: 24),

                    // 4. App Version & Auto-Update Card
                    Obx(() {
                      final checking = _appUpdateCtrl.isChecking.value;
                      final versionLabel =
                          _appUpdateCtrl.currentVersionLabel.value;
                      final lastCheckRaw = _appUpdateCtrl.lastCheckedAt.value;
                      final lastCheckText =
                          (lastCheckRaw == null || lastCheckRaw.trim().isEmpty)
                              ? 'Belum dicek'
                              : _formatLastSync(lastCheckRaw);

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Versi Aplikasi & Pembaruan',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF0F3D68),
                              ),
                            ),
                            const Divider(height: 24),
                            _buildInfoRow(
                              label: 'Versi Terpasang',
                              value: versionLabel,
                              icon: Icons.info_outline_rounded,
                            ),
                            const SizedBox(height: 10),
                            _buildInfoRow(
                              label: 'Terakhir Dicek',
                              value: lastCheckText,
                              icon: Icons.update_rounded,
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: checking
                                  ? null
                                  : _appUpdateCtrl.checkForUpdatesManually,
                              icon: checking
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF0F3D68),
                                      ),
                                    )
                                  : const Icon(Icons.system_update_outlined),
                              label: Text(
                                checking
                                    ? 'Memeriksa Pembaruan...'
                                    : 'Cek Pembaruan',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF0F3D68),
                                side: const BorderSide(
                                  color: Color(0xFF0F3D68),
                                  width: 1.3,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 13.5,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.black87,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}
