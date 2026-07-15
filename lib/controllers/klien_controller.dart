import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/klien_model.dart';
import '../database/db_helper.dart';

class KlienController extends GetxController {
  var klienList = <KlienModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadKlienList();
  }

  Future<void> loadKlienList() async {
    final list = await DbHelper.instance.getKlienList();
    klienList.value = list;
  }

  Future<void> addKlien(KlienModel klien) async {
    await DbHelper.instance.insertKlien(klien);
    await loadKlienList();
  }

  Future<void> updateKlien(KlienModel klien) async {
    await DbHelper.instance.updateKlien(klien);
    await loadKlienList();
  }

  Future<void> deleteKlien(int id) async {
    try {
      await DbHelper.instance.deleteKlien(id);
      await loadKlienList();
    } on DatabaseException catch (e) {
      if (e.isDatabaseClosedError()) {
        Get.snackbar('Error', 'Database tertutup.');
      } else {
        Get.snackbar('Gagal Menghapus', 'Klien ini tidak bisa dihapus karena masih terkait dengan Acara.');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
