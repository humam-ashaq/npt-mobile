import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

class UsherAcaraController extends GetxController {
  var usherAcaraList = <UsherAcaraModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadUsherAcaraList();
  }

  Future<void> loadUsherAcaraList() async {
    final list = await DbHelper.instance.getUsherAcaraList();
    // Sort by most recent events first
    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    usherAcaraList.value = list;
  }

  Future<void> addUsherAcara(UsherAcaraModel acara) async {
    await DbHelper.instance.insertUsherAcara(acara);
    await loadUsherAcaraList();
  }

  Future<void> updateUsherAcara(UsherAcaraModel acara) async {
    await DbHelper.instance.updateUsherAcara(acara);
    await loadUsherAcaraList();
  }

  Future<void> deleteUsherAcara(int id) async {
    try {
      await DbHelper.instance.deleteUsherAcara(id);
      await loadUsherAcaraList();
    } on DatabaseException catch (e) {
      if (e.isDatabaseClosedError()) {
        Get.snackbar('Error', 'Database tertutup.');
      } else {
        Get.snackbar('Gagal Menghapus', 'Acara tidak bisa dihapus karena kesalahan database.');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
