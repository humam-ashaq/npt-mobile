import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart' hide Response;
import 'package:npt_mobile/core/sync/sync_config.dart';
import 'package:npt_mobile/core/sync/sync_mapper.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/core/utils/sync_meta.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_acara_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/tamu_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/profile/controllers/pengaturan_wo_controller.dart';

class SyncConnectionTestResult {
  final bool ok;
  final String message;

  const SyncConnectionTestResult({
    required this.ok,
    required this.message,
  });
}

class SyncRunResult {
  final bool ok;
  final SyncStatus status;
  final String message;
  final int pushedCount;
  final int pulledCount;

  const SyncRunResult({
    required this.ok,
    required this.status,
    required this.message,
    this.pushedCount = 0,
    this.pulledCount = 0,
  });
}

class SyncController extends GetxController with WidgetsBindingObserver {
  static SyncController get to => Get.find<SyncController>();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  late final Dio _dio;

  // Reactive state exposed to UI
  final RxBool isConfigured = false.obs;
  final RxBool isSyncing = false.obs;
  final RxInt pendingCount = 0.obs;
  final RxnString lastSyncAt = RxnString();
  final RxnString lastError = RxnString();
  final Rx<SyncStatus> status = SyncStatus.unconfigured.obs;
  final RxInt syncRevision = 0.obs;
  final RxString baseUrl = SyncConfig.kDefaultSyncBaseUrl.obs;

  String _deviceId = '';
  String _deviceToken = '';

  bool _syncInFlight = false;
  bool _pendingResync = false;

  Timer? _pushDebounceTimer;
  Timer? _connectivityDebounceTimer;
  Timer? _pendingCountDebounceTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Future<void>? _initFuture;

  String get currentDeviceId => _deviceId;

  @override
  void onInit() {
    super.onInit();
    _dio = Dio(
      BaseOptions(
        connectTimeout: SyncConfig.kConnectTimeout,
        sendTimeout: SyncConfig.kSendTimeout,
        receiveTimeout: SyncConfig.kReceiveTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    WidgetsBinding.instance.addObserver(this);
    DbHelper.instance.onLocalDataChanged = _handleLocalDataChanged;

    _initFuture = _initializeAsync();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    if (DbHelper.instance.onLocalDataChanged == _handleLocalDataChanged) {
      DbHelper.instance.onLocalDataChanged = null;
    }
    _pushDebounceTimer?.cancel();
    _connectivityDebounceTimer?.cancel();
    _pendingCountDebounceTimer?.cancel();
    _connectivitySub?.cancel();
    _dio.close();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(syncNow());
    }
  }

  Future<void> _initializeAsync() async {
    try {
      final storedId =
          (await _secureStorage.read(key: SyncConfig.kSecureDeviceIdKey))
                  ?.trim() ??
              '';
      final storedToken =
          (await _secureStorage.read(key: SyncConfig.kSecureDeviceTokenKey))
                  ?.trim() ??
              '';
      _deviceId = storedId;
      _deviceToken = storedToken;

      final storedUrl = await DbHelper.instance.getSyncMeta(
        SyncConfig.kMetaSyncBaseUrl,
      );
      baseUrl.value = SyncConfig.normalizeBaseUrl(storedUrl);

      final storedLastSync = await DbHelper.instance.getSyncMeta(
        SyncConfig.kMetaLastSyncAt,
      );
      lastSyncAt.value =
          (storedLastSync != null && storedLastSync.trim().isNotEmpty)
              ? storedLastSync.trim()
              : null;

      final storedLastErr = await DbHelper.instance.getSyncMeta(
        SyncConfig.kMetaLastSyncError,
      );
      lastError.value =
          (storedLastErr != null && storedLastErr.trim().isNotEmpty)
              ? storedLastErr.trim()
              : null;

      await refreshPendingCount();
      _refreshConfiguredState();
    } catch (e) {
      debugPrint('[SyncController] Initialization error: $e');
    }

    // Listen to connectivity changes (debounced ~2s when online)
    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        final hasConnection = results.any(
          (r) => r != ConnectivityResult.none,
        );
        if (!hasConnection) {
          if (isConfigured.value && !isSyncing.value) {
            status.value = SyncStatus.offline;
          }
          return;
        }
        _connectivityDebounceTimer?.cancel();
        _connectivityDebounceTimer = Timer(
          SyncConfig.kConnectivityDebounce,
          () {
            unawaited(syncNow());
          },
        );
      });
    } catch (e) {
      debugPrint('[SyncController] Connectivity listener unavailable: $e');
    }

    // Non-blocking initial sync after SplashPage transitions to app shell
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (!isClosed && isConfigured.value) {
          unawaited(syncNow());
        }
      });
    });
  }

  void _refreshConfiguredState() {
    final configured = _deviceId.isNotEmpty && _deviceToken.isNotEmpty;
    isConfigured.value = configured;
    if (!configured) {
      status.value = SyncStatus.unconfigured;
    } else if (!isSyncing.value) {
      if (lastError.value != null && lastError.value!.isNotEmpty) {
        status.value = SyncStatus.error;
      } else if (lastSyncAt.value != null && pendingCount.value == 0) {
        status.value = SyncStatus.synced;
      } else {
        status.value = SyncStatus.idle;
      }
    }
  }

  void _handleLocalDataChanged() {
    _pendingCountDebounceTimer?.cancel();
    _pendingCountDebounceTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(refreshPendingCount());
    });
    schedulePush();
  }

  /// Debounced (~3s) push trigger invoked automatically on local SQLite writes.
  void schedulePush() {
    if (DbHelper.instance.isSyncScheduleSuppressed) return;
    _pushDebounceTimer?.cancel();
    _pushDebounceTimer = Timer(SyncConfig.kWritePushDebounce, () {
      if (isConfigured.value) {
        unawaited(syncNow());
      }
    });
  }

  Future<void> refreshPendingCount() async {
    try {
      final count = await DbHelper.instance.getUnsyncedCount(
        SyncConfig.kSyncTables,
      );
      pendingCount.value = count;
      if (isConfigured.value && !isSyncing.value) {
        if (status.value == SyncStatus.synced && count > 0) {
          status.value = SyncStatus.idle;
        }
      }
    } catch (e) {
      debugPrint('[SyncController] refreshPendingCount failed: $e');
    }
  }

  Future<({String deviceId, String deviceToken, String baseUrl})>
  readStoredCredentials() async {
    await (_initFuture ?? Future<void>.value());
    return (
      deviceId: _deviceId,
      deviceToken: _deviceToken,
      baseUrl: baseUrl.value,
    );
  }

  Future<void> saveConfiguration({
    required String deviceId,
    required String deviceToken,
    required String rawBaseUrl,
  }) async {
    await (_initFuture ?? Future<void>.value());
    final cleanId = deviceId.trim();
    final cleanToken = deviceToken.trim();
    final cleanUrl = SyncConfig.normalizeBaseUrl(rawBaseUrl);

    final prevUrl = baseUrl.value;
    final prevDeviceId = _deviceId;

    await _secureStorage.write(
      key: SyncConfig.kSecureDeviceIdKey,
      value: cleanId,
    );
    await _secureStorage.write(
      key: SyncConfig.kSecureDeviceTokenKey,
      value: cleanToken,
    );
    await DbHelper.instance.setSyncMeta(
      SyncConfig.kMetaSyncBaseUrl,
      cleanUrl,
    );

    // If switching to a different Worker URL or different Device ID, reset cursor
    // to '0' so the device pulls the complete remote state cleanly.
    if (prevUrl != cleanUrl ||
        (prevDeviceId.isNotEmpty && prevDeviceId != cleanId)) {
      await DbHelper.instance.setSyncMeta(
        SyncConfig.kMetaLastPullCursor,
        '0',
      );
    }

    await DbHelper.instance.setSyncMeta(SyncConfig.kMetaLastSyncError, '');

    _deviceId = cleanId;
    _deviceToken = cleanToken;
    baseUrl.value = cleanUrl;
    lastError.value = null;

    await refreshPendingCount();
    _refreshConfiguredState();
  }

  /// Clears stored credentials while keeping local SQLite business data 100% untouched.
  /// Resets `last_pull_cursor` to `'0'` by default so future re-pairing performs a
  /// clean full reconciliation.
  Future<void> unlinkDevice({bool resetCursor = true}) async {
    await (_initFuture ?? Future<void>.value());
    _pushDebounceTimer?.cancel();

    await _secureStorage.delete(key: SyncConfig.kSecureDeviceIdKey);
    await _secureStorage.delete(key: SyncConfig.kSecureDeviceTokenKey);

    if (resetCursor) {
      await DbHelper.instance.setSyncMeta(SyncConfig.kMetaLastPullCursor, '0');
    }
    await DbHelper.instance.setSyncMeta(SyncConfig.kMetaLastSyncError, '');

    _deviceId = '';
    _deviceToken = '';
    lastError.value = null;
    isConfigured.value = false;
    status.value = SyncStatus.unconfigured;
    await refreshPendingCount();
  }

  /// Validates server reachability (`GET /health`) and device credentials
  /// (`GET /sync/pull?since=<current_cursor>`).
  Future<SyncConnectionTestResult> testConnection({
    String? overrideBaseUrl,
    String? overrideDeviceId,
    String? overrideToken,
  }) async {
    await (_initFuture ?? Future<void>.value());

    final targetUrl = SyncConfig.normalizeBaseUrl(
      overrideBaseUrl ?? baseUrl.value,
    );
    final targetDeviceId = (overrideDeviceId ?? _deviceId).trim();
    final targetToken = (overrideToken ?? _deviceToken).trim();

    if (targetDeviceId.isEmpty || targetToken.isEmpty) {
      return const SyncConnectionTestResult(
        ok: false,
        message: 'Device ID dan Device Token wajib diisi.',
      );
    }

    // 1. Public health check
    try {
      final healthResp = await _dio.get<dynamic>('$targetUrl/health');
      final data = healthResp.data;
      if (healthResp.statusCode != 200 ||
          data is! Map ||
          data['ok'] != true) {
        return SyncConnectionTestResult(
          ok: false,
          message:
              'Server merespons tidak sesuai format Worker Sync (HTTP ${healthResp.statusCode}). Periksa URL Worker.',
        );
      }
    } on DioException catch (e) {
      return SyncConnectionTestResult(
        ok: false,
        message: _describeDioError(e, contextLabel: 'Gagal menghubungi server'),
      );
    } catch (e) {
      return SyncConnectionTestResult(
        ok: false,
        message: 'Gagal memeriksa server: $e',
      );
    }

    // 2. Authenticated pull check
    try {
      final rawCursor = await DbHelper.instance.getSyncMeta(
        SyncConfig.kMetaLastPullCursor,
      );
      final cursor = int.tryParse((rawCursor ?? '0').trim()) ?? 0;

      final authResp = await _dio.get<dynamic>(
        '$targetUrl/sync/pull',
        queryParameters: {'since': cursor},
        options: Options(
          headers: {
            'Authorization': 'Bearer $targetToken',
            'X-Device-Id': targetDeviceId,
          },
        ),
      );

      if (authResp.statusCode == 200) {
        return const SyncConnectionTestResult(
          ok: true,
          message: 'Koneksi berhasil! Perangkat terautentikasi dengan server.',
        );
      }
      return SyncConnectionTestResult(
        ok: false,
        message: 'Server mengembalikan status HTTP ${authResp.statusCode}.',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        return const SyncConnectionTestResult(
          ok: false,
          message:
              'Autentikasi gagal (401): Device ID atau Device Token salah / tidak aktif.',
        );
      }
      return SyncConnectionTestResult(
        ok: false,
        message: _describeDioError(
          e,
          contextLabel: 'Gagal memverifikasi kredensial',
        ),
      );
    } catch (e) {
      return SyncConnectionTestResult(
        ok: false,
        message: 'Terjadi kesalahan saat verifikasi: $e',
      );
    }
  }

  /// Runs a full PUSH -> PULL cycle safely under a mutex.
  Future<SyncRunResult> syncNow({bool manual = false}) async {
    await (_initFuture ?? Future<void>.value());

    if (_deviceId.isEmpty || _deviceToken.isEmpty) {
      isConfigured.value = false;
      status.value = SyncStatus.unconfigured;
      return const SyncRunResult(
        ok: false,
        status: SyncStatus.unconfigured,
        message: 'Perangkat belum dikonfigurasi untuk sinkronisasi cloud.',
      );
    }

    if (_syncInFlight) {
      _pendingResync = true;
      return const SyncRunResult(
        ok: true,
        status: SyncStatus.syncing,
        message: 'Sinkronisasi sedang berjalan di latar belakang.',
      );
    }

    _syncInFlight = true;
    isSyncing.value = true;
    status.value = SyncStatus.syncing;

    try {
      SyncRunResult lastResult = const SyncRunResult(
        ok: true,
        status: SyncStatus.synced,
        message: 'Data sudah sinkron.',
      );

      do {
        _pendingResync = false;
        lastResult = await _executeSingleSyncPass();
        // Do not immediately loop again if offline or auth/server error occurred
        if (!lastResult.ok) {
          _pendingResync = false;
          break;
        }
      } while (_pendingResync && _deviceId.isNotEmpty && _deviceToken.isNotEmpty);

      return lastResult;
    } finally {
      _syncInFlight = false;
      isSyncing.value = false;
    }
  }

  Future<SyncRunResult> _executeSingleSyncPass() async {
    final activeTables = SyncConfig.kSyncTables;
    final referencedTables = SyncMapper.allReferencedTablesFor(activeTables);
    final targetUrl = baseUrl.value;
    final authHeaders = <String, String>{
      'Authorization': 'Bearer $_deviceToken',
      'X-Device-Id': _deviceId,
    };

    int totalPushedRows = 0;
    int totalPulledRows = 0;
    bool anyLocalDataMutated = false;

    try {
      // =======================================================================
      // PHASE 1: PUSH (Chunked in strict Tier 0 -> 1 -> 2 order, max 150 rows)
      // =======================================================================
      final attemptedRowKeys = <String>{};

      while (true) {
        final idToUuidByTable = await DbHelper.instance.loadIdToUuidMaps(
          referencedTables,
        );

        final chunkChanges = <String, List<Map<String, dynamic>>>{};
        final sentUpdatedAtByTableAndUuid = <String, Map<String, String>>{};
        int chunkRowCount = 0;

        for (final table in activeTables) {
          if (chunkRowCount >= SyncConfig.kMaxPushRowsPerChunk) break;

          final unsyncedRows = await DbHelper.instance.getUnsyncedRows(table);
          if (unsyncedRows.isEmpty) continue;

          for (final localRow in unsyncedRows) {
            if (chunkRowCount >= SyncConfig.kMaxPushRowsPerChunk) break;

            final rowKey = '$table:${localRow['id']}';
            if (!attemptedRowKeys.add(rowKey)) {
              continue;
            }

            final remotePayload = SyncMapper.localToRemote(
              table,
              localRow,
              idToUuidByTable,
            );
            if (remotePayload == null) {
              continue;
            }

            final String rowUuid = remotePayload['uuid'] as String;
            final String rowUpdatedAt = remotePayload['updated_at'] as String;

            chunkChanges
                .putIfAbsent(table, () => <Map<String, dynamic>>[])
                .add(remotePayload);
            sentUpdatedAtByTableAndUuid
                .putIfAbsent(table, () => <String, String>{})[rowUuid] =
                rowUpdatedAt;
            chunkRowCount++;
          }
        }

        if (chunkRowCount == 0) {
          break;
        }

        final pushResp = await _dio.post<dynamic>(
          '$targetUrl/sync/push',
          data: {
            'pushed_at': nowIsoUtc(),
            'changes': chunkChanges,
          },
          options: Options(headers: authHeaders),
        );

        final respData = pushResp.data;
        if (respData is! Map) {
          throw const FormatException('Respons /sync/push tidak valid.');
        }

        final acceptedByTable = <String, List<String>>{};
        final rawAccepted = respData['accepted'];
        if (rawAccepted is Map) {
          for (final entry in rawAccepted.entries) {
            final tName = entry.key.toString();
            final val = entry.value;
            if (val is List) {
              acceptedByTable[tName] =
                  val.map((e) => e.toString()).toList(growable: false);
            }
          }
        }

        final vendorRemaps = <String, String>{};
        final itemRemaps = <String, String>{};
        final rawRemaps = respData['uuid_remaps'];
        if (rawRemaps is Map) {
          final rawVendorRemaps = rawRemaps['master_vendor'];
          if (rawVendorRemaps is Map) {
            for (final e in rawVendorRemaps.entries) {
              vendorRemaps[e.key.toString()] = e.value.toString();
            }
          }
          final rawItemRemaps = rawRemaps['master_item'];
          if (rawItemRemaps is Map) {
            for (final e in rawItemRemaps.entries) {
              itemRemaps[e.key.toString()] = e.value.toString();
            }
          }
        }

        final hadRemaps =
            await DbHelper.instance.applyPushChunkResultTransaction(
          sentUpdatedAtByTableAndUuid: sentUpdatedAtByTableAndUuid,
          acceptedByTable: acceptedByTable,
          vendorRemaps: vendorRemaps,
          itemRemaps: itemRemaps,
        );

        if (hadRemaps) {
          anyLocalDataMutated = true;
        }
        totalPushedRows += chunkRowCount;
      }

      // =======================================================================
      // PHASE 2: PULL (Single atomic SQLite transaction in Tier 0 -> 1 -> 2)
      // =======================================================================
      final rawCursor = await DbHelper.instance.getSyncMeta(
        SyncConfig.kMetaLastPullCursor,
      );
      final int currentCursor = int.tryParse((rawCursor ?? '0').trim()) ?? 0;

      final pullResp = await _dio.get<dynamic>(
        '$targetUrl/sync/pull',
        queryParameters: {'since': currentCursor},
        options: Options(headers: authHeaders),
      );

      final pullData = pullResp.data;
      if (pullData is! Map) {
        throw const FormatException('Respons /sync/pull tidak valid.');
      }

      final rawNextCursor = pullData['next_cursor'];
      final String nextCursorStr = rawNextCursor != null
          ? rawNextCursor.toString()
          : currentCursor.toString();
      final bool remoteHasChanges = pullData['has_changes'] == true;

      final parsedRemoteChanges = <String, List<Map<String, dynamic>>>{};
      final rawChanges = pullData['changes'];
      if (rawChanges is Map) {
        for (final table in activeTables) {
          final rawTableList = rawChanges[table];
          if (rawTableList is List && rawTableList.isNotEmpty) {
            final typedRows = <Map<String, dynamic>>[];
            for (final item in rawTableList) {
              if (item is Map) {
                typedRows.add(Map<String, dynamic>.from(item));
              }
            }
            if (typedRows.isNotEmpty) {
              parsedRemoteChanges[table] = typedRows;
              totalPulledRows += typedRows.length;
            }
          }
        }
      }

      final String syncedAtIso = nowIsoUtc();
      final bool appliedPull =
          await DbHelper.instance.applyPulledChangesTransaction(
        orderedTables: activeTables,
        remoteChanges: parsedRemoteChanges,
        nextCursor: nextCursorStr,
        syncedAtIso: syncedAtIso,
      );

      if (remoteHasChanges || appliedPull) {
        anyLocalDataMutated = true;
      }

      lastSyncAt.value = syncedAtIso;
      lastError.value = null;
      await refreshPendingCount();

      status.value =
          pendingCount.value == 0 ? SyncStatus.synced : SyncStatus.idle;

      if (anyLocalDataMutated) {
        syncRevision.value++;
        await _reloadRegisteredControllers();
      }

      final summaryParts = <String>[];
      if (totalPushedRows > 0) {
        summaryParts.add('$totalPushedRows perubahan terkirim');
      }
      if (totalPulledRows > 0) {
        summaryParts.add('$totalPulledRows perubahan diterima');
      }
      final msg = summaryParts.isEmpty
          ? 'Semua data sudah terbaru.'
          : 'Sinkronisasi selesai (${summaryParts.join(', ')}).';

      return SyncRunResult(
        ok: true,
        status: status.value,
        message: msg,
        pushedCount: totalPushedRows,
        pulledCount: totalPulledRows,
      );
    } on DioException catch (e) {
      await refreshPendingCount();
      if (_isOfflineException(e)) {
        status.value = SyncStatus.offline;
        return const SyncRunResult(
          ok: false,
          status: SyncStatus.offline,
          message:
              'Perangkat sedang offline atau jaringan tidak terjangkau. Perubahan tersimpan lokal.',
        );
      }

      final String errMsg = e.response?.statusCode == 401
          ? 'Autentikasi gagal (401): Device ID atau Token tidak valid / tidak aktif.'
          : _describeDioError(e, contextLabel: 'Sinkronisasi gagal');

      lastError.value = errMsg;
      status.value = SyncStatus.error;
      await _persistSyncErrorSafely(errMsg);

      return SyncRunResult(
        ok: false,
        status: SyncStatus.error,
        message: errMsg,
      );
    } catch (e) {
      await refreshPendingCount();
      final errMsg = 'Sinkronisasi gagal: $e';
      lastError.value = errMsg;
      status.value = SyncStatus.error;
      await _persistSyncErrorSafely(errMsg);

      return SyncRunResult(
        ok: false,
        status: SyncStatus.error,
        message: errMsg,
      );
    }
  }

  Future<void> _persistSyncErrorSafely(String errMsg) async {
    try {
      await DbHelper.instance.setSyncMeta(SyncConfig.kMetaLastSyncError, errMsg);
    } catch (_) {}
  }

  Future<void> _reloadRegisteredControllers() async {
    try {
      if (Get.isRegistered<KlienController>()) {
        await Get.find<KlienController>().loadKlienList();
      }
      if (Get.isRegistered<VendorController>()) {
        await Get.find<VendorController>().loadVendorList();
      }
      if (Get.isRegistered<PaketVendorController>()) {
        await Get.find<PaketVendorController>().loadPaketVendorList();
      }
      if (Get.isRegistered<ItemController>()) {
        await Get.find<ItemController>().loadItemList();
      }
      if (Get.isRegistered<PaketController>()) {
        await Get.find<PaketController>().loadPaketList();
      }
      if (Get.isRegistered<PengaturanWoController>()) {
        await Get.find<PengaturanWoController>().loadSettings();
      }
      if (Get.isRegistered<AcaraController>()) {
        final acaraCtrl = Get.find<AcaraController>();
        await acaraCtrl.loadAcaraList();
        final openAcaraId = acaraCtrl.currentAcara.value?.id;
        if (openAcaraId != null) {
          await acaraCtrl.loadAcaraDetail(openAcaraId);
        }
      }
      if (Get.isRegistered<TamuController>()) {
        final tamuCtrl = Get.find<TamuController>();
        if (tamuCtrl.currentAcaraId > 0) {
          await tamuCtrl.loadTamu(tamuCtrl.currentAcaraId);
        }
      }
      if (SyncConfig.kSyncGuestbookTables) {
        if (Get.isRegistered<UsherAcaraController>()) {
          await Get.find<UsherAcaraController>().loadUsherAcaraList();
        }
        if (Get.isRegistered<UsherTamuController>()) {
          final usherTamuCtrl = Get.find<UsherTamuController>();
          final activeUsherAcaraId = usherTamuCtrl.currentAcara?.id;
          if (activeUsherAcaraId != null) {
            final refreshedAcara = await DbHelper.instance.getUsherAcaraById(
              activeUsherAcaraId,
            );
            if (refreshedAcara != null) {
              await usherTamuCtrl.loadTamu(refreshedAcara);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[SyncController] Error reloading GetX controllers: $e');
    }
  }

  bool _isOfflineException(DioException e) {
    if (e.error is HandshakeException || e.error is CertificateException) {
      return false;
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return true;
    }
    if (e.error is SocketException) {
      return true;
    }
    return false;
  }

  String _describeDioError(
    DioException e, {
    required String contextLabel,
  }) {
    if (e.error is HandshakeException || e.error is CertificateException) {
      return '$contextLabel: Kesalahan sertifikat SSL/TLS pada URL Worker.';
    }
    if (_isOfflineException(e)) {
      return '$contextLabel: Tidak dapat terhubung ke jaringan atau server timeout.';
    }
    final code = e.response?.statusCode;
    if (code != null) {
      String serverDetail = '';
      final respBody = e.response?.data;
      if (respBody is Map && respBody['error'] != null) {
        serverDetail = ' (${respBody['error']})';
      }
      return '$contextLabel: HTTP $code$serverDetail.';
    }
    return '$contextLabel: ${e.message ?? e.type.name}.';
  }
}
