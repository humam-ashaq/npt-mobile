import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database/db_helper.dart';
import 'controllers/invoice_controller.dart';
import 'views/home_page.dart';
import 'views/form_invoice_page.dart';
import 'views/buku_tamu_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  
  // Inisialisasi SQLite sebelum aplikasi berjalan (mencegah race condition)
  await DbHelper.instance.initDb();
  
  // Inject global controller
  Get.put(InvoiceController(), permanent: true);
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'NPT Mobile',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 125, 73, 214),
        ),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const HomePage()),
        GetPage(name: '/form-invoice', page: () => const FormInvoicePage()),
        GetPage(name: '/buku-tamu', page: () => const BukuTamuPage()),
      ],
    );
  }
}
