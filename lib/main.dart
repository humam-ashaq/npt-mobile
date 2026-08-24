import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'core/utils/db_helper.dart';
import 'controllers/klien_controller.dart';
import 'controllers/vendor_controller.dart';
import 'controllers/paket_vendor_controller.dart';
import 'controllers/item_controller.dart';
import 'controllers/acara_controller.dart';
import 'controllers/tamu_controller.dart';
import 'controllers/paket_controller.dart';
import 'controllers/pengaturan_wo_controller.dart';
import 'views/splash_page.dart';
import 'views/main_dashboard_page.dart';
import 'views/dashboard_page.dart';
import 'views/daftar_acara_page.dart';
import 'views/master/klien_page.dart';
import 'views/master/vendor_page.dart';
import 'views/master/item_page.dart';
import 'views/master/paket_wo_page.dart';
import 'views/master/paket_wo_detail_page.dart';
import 'views/master/paket_vendor_page.dart';
import 'views/master/paket_vendor_detail_page.dart';
import 'views/master/profil_wo_page.dart';
import 'views/acara_form_page.dart';
import 'views/acara_detail_page.dart';
import 'views/buku_tamu_page.dart';
import 'views/paket_detail_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'NPT Mobile ERP',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 125, 73, 214),
        ),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const SplashPage()),
        GetPage(name: '/main-dashboard', page: () => const MainDashboardPage()),
        GetPage(name: '/invoice-dashboard', page: () => const DashboardPage()),
        GetPage(name: '/daftar-acara', page: () => const DaftarAcaraPage()),
        GetPage(name: '/master-klien', page: () => const KlienPage()),
        GetPage(name: '/master-vendor', page: () => const VendorPage()),
        GetPage(name: '/master-item', page: () => const ItemPage()),
        GetPage(name: '/master-paket-wo', page: () => const PaketWoPage()),
        GetPage(name: '/paket-wo-detail', page: () => const PaketWoDetailPage()),
        GetPage(name: '/master-paket-vendor', page: () => const PaketVendorPage()),
        GetPage(name: '/master-profil-wo', page: () => const ProfilWoPage()),
        GetPage(name: '/acara-form', page: () => const AcaraFormPage()),
        GetPage(name: '/acara-detail', page: () => const AcaraDetailPage()),
        GetPage(name: '/buku-tamu', page: () => const BukuTamuPage()),
        GetPage(name: '/paket-detail', page: () => const PaketDetailPage()),
        GetPage(name: '/paket-vendor-detail', page: () => const PaketVendorDetailPage()),
      ],
    );
  }
}
