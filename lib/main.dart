import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:npt_mobile/core/sync/sync_service.dart';
import 'package:npt_mobile/modules/app_update/controllers/app_update_controller.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/kalender_event/controllers/kalender_event_controller.dart';
import 'package:npt_mobile/modules/kalender_event/views/kalender_event_page.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/views/add_guest_kiosk_dialog.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/tamu_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/profile/controllers/pengaturan_wo_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_acara_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';
import 'package:npt_mobile/modules/dashboard/views/splash_page.dart';
import 'package:npt_mobile/modules/dashboard/views/main_dashboard_page.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/dashboard_page.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/daftar_acara_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/klien_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/vendor_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/item_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/paket_wo_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/paket_wo_detail_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/paket_vendor_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/paket_vendor_detail_page.dart';
import 'package:npt_mobile/modules/npt_wo/profile/views/profil_wo_page.dart';
import 'package:npt_mobile/modules/npt_wo/profile/views/sinkronisasi_cloud_page.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/acara_form_page.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/acara_detail_page.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/views/buku_tamu_page.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/paket_detail_page.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/views/usher_acara_page.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/views/usher_tamu_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  
  await DbHelper.instance.initDb();
  
  // Inject global controllers for Master Data
  Get.put(KlienController(), permanent: true);
  Get.put(VendorController(), permanent: true);
  Get.put(PaketVendorController(), permanent: true);
  Get.put(ItemController(), permanent: true);
  Get.put(PaketController(), permanent: true);
  Get.put(PengaturanWoController(), permanent: true);
  
  // Inject global controllers for Acara & Tamu
  Get.put(AcaraController(), permanent: true);
  Get.put(TamuController(), permanent: true);
  
  // Inject global controllers for Kasih Usher
  Get.put(UsherAcaraController(), permanent: true);
  Get.put(UsherTamuController(), permanent: true);

  // Inject global offline-first Cloud Sync controller (non-blocking)
  Get.put(SyncController(), permanent: true);

  // Inject global In-App APK Auto-Update controller
  Get.put(AppUpdateController(), permanent: true);

  // Inject global Kalender Event controller
  Get.put(KalenderEventController(), permanent: true);
  
  runApp(const MyApp());
}

class GlobalAddGuestIntent extends Intent {
  const GlobalAddGuestIntent();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static final List<GetPage<dynamic>> _appPages = [
    GetPage(name: '/splash', page: () => const SplashPage()),
    GetPage(name: '/main-dashboard', page: () => const MainDashboardPage()),
    GetPage(name: '/kalender-event', page: () => const KalenderEventPage()),
    GetPage(name: '/invoice-dashboard', page: () => const DashboardPage()),
    GetPage(name: '/daftar-acara', page: () => const DaftarAcaraPage()),
    GetPage(name: '/master-klien', page: () => const KlienPage()),
    GetPage(name: '/master-vendor', page: () => const VendorPage()),
    GetPage(name: '/master-item', page: () => const ItemPage()),
    GetPage(name: '/master-paket-wo', page: () => const PaketWoPage()),
    GetPage(name: '/paket-wo-detail', page: () => const PaketWoDetailPage()),
    GetPage(name: '/master-paket-vendor', page: () => const PaketVendorPage()),
    GetPage(name: '/master-profil-wo', page: () => const ProfilWoPage()),
    GetPage(
      name: '/sinkronisasi-cloud',
      page: () => const SinkronisasiCloudPage(),
    ),
    GetPage(name: '/acara-form', page: () => const AcaraFormPage()),
    GetPage(name: '/acara-detail', page: () => const AcaraDetailPage()),
    GetPage(name: '/buku-tamu', page: () => const BukuTamuPage()),
    GetPage(name: '/paket-detail', page: () => const PaketDetailPage()),
    GetPage(
      name: '/paket-vendor-detail',
      page: () => const PaketVendorDetailPage(),
    ),
    GetPage(name: '/usher-acara', page: () => const UsherAcaraPage()),
    GetPage(name: '/usher-tamu', page: () => const UsherTamuPage()),
  ];

  void _triggerAddGuest(BuildContext context) {
    if (Get.isRegistered<UsherTamuController>()) {
      final tamuCtrl = Get.find<UsherTamuController>();
      if (tamuCtrl.currentAcara != null && Get.isDialogOpen != true) {
        showDialog(
          context: Get.overlayContext ?? context,
          barrierDismissible: false,
          builder: (_) => const AddGuestKioskDialog(),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // GetMaterialApp only registers getPages inside GetBuilder.initState once;
    // keep Get.routeTree in sync across Hot Reloads in debug mode only.
    if (kDebugMode) {
      if (Get.routeTree.routes.isNotEmpty) {
        Get.clearRouteTree();
        Get.addPages(_appPages);
      }
    }

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.keyN, control: true):
            const GlobalAddGuestIntent(),
        LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyN):
            const GlobalAddGuestIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          GlobalAddGuestIntent: CallbackAction<GlobalAddGuestIntent>(
            onInvoke: (intent) {
              _triggerAddGuest(context);
              return null;
            },
          ),
        },
        child: GetMaterialApp(
          title: 'NPT Mobile ERP',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color.fromARGB(255, 125, 73, 214),
            ),
            useMaterial3: true,
          ),
          debugShowCheckedModeBanner: false,
          initialRoute: '/splash',
          unknownRoute: GetPage(
            name: '/not-found',
            page: () => const MainDashboardPage(),
          ),
          builder: (context, child) {
            return Shortcuts(
              shortcuts: <ShortcutActivator, Intent>{
                const SingleActivator(LogicalKeyboardKey.keyN, control: true):
                    const GlobalAddGuestIntent(),
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyN):
                    const GlobalAddGuestIntent(),
              },
              child: Actions(
                actions: <Type, Action<Intent>>{
                  GlobalAddGuestIntent: CallbackAction<GlobalAddGuestIntent>(
                    onInvoke: (intent) {
                      _triggerAddGuest(context);
                      return null;
                    },
                  ),
                },
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          getPages: _appPages,
        ),
      ),
    );
  }
}
