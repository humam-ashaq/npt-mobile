import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/paket_model.dart';
import '../models/paket_detail_item_model.dart';
import '../database/db_helper.dart';

class PaketController extends GetxController {
  var paketList = <PaketModel>[].obs;
  var currentPaketItems = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadPaketList();
  }

  Future<void> loadPaketList() async {
    final list = await DbHelper.instance.getPaketList();
    paketList.value = list;
  }

  Future<void> addPaket(PaketModel paket) async {
    await DbHelper.instance.insertPaket(paket);
    await loadPaketList();
  }

  Future<void> updatePaket(PaketModel paket) async {
    await DbHelper.instance.updatePaket(paket);
    await loadPaketList();
  }

  Future<void> deletePaket(int id) async {
    try {
      await DbHelper.instance.deletePaket(id);
      await loadPaketList();
    } on DatabaseException catch (e) {
      if (e.isDatabaseClosedError()) {
        Get.snackbar('Error', 'Database tertutup.');
      } else {
        Get.snackbar('Gagal Menghapus', 'Paket ini tidak bisa dihapus karena masih terkait dengan data lain.');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> loadPaketItems(int paketId) async {
    final list = await DbHelper.instance.getPaketItemsJoined(paketId);
    currentPaketItems.value = list;
  }

  Future<void> addItemToPaket(int paketId, int itemId) async {
    try {
      final detail = PaketDetailItemModel(paketId: paketId, itemId: itemId);
      await DbHelper.instance.insertPaketDetailItem(detail);
      await loadPaketItems(paketId);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        Get.snackbar('Gagal', 'Item ini sudah ada di dalam paket.');
      } else {
        Get.snackbar('Error', 'Terjadi kesalahan database: $e');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> removeItemFromPaket(int detailId, int paketId) async {
    await DbHelper.instance.deletePaketDetailItem(detailId);
    await loadPaketItems(paketId);
  }
}
