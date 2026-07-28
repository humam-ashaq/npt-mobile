import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/paket_vendor_model.dart';
import '../models/paket_vendor_detail_model.dart';
import '../database/db_helper.dart';

class PaketVendorController extends GetxController {
  var paketVendorList = <PaketVendorModel>[].obs;
  var currentPaketVendorItems = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadPaketVendorList();
  }

  Future<void> loadPaketVendorList() async {
    final list = await DbHelper.instance.getPaketVendorList();
    paketVendorList.value = list.map((m) => PaketVendorModel.fromMap(m)).toList();
  }

  Future<void> addPaketVendor(PaketVendorModel paket) async {
    await DbHelper.instance.insertPaketVendor(paket.toMap());
    await loadPaketVendorList();
  }

  Future<void> updatePaketVendor(PaketVendorModel paket) async {
    await DbHelper.instance.updatePaketVendor(paket.toMap());
    await loadPaketVendorList();
  }

  Future<void> deletePaketVendor(int id) async {
    try {
      await DbHelper.instance.deletePaketVendor(id);
      await loadPaketVendorList();
    } on DatabaseException {
      Get.snackbar('Gagal Menghapus', 'Paket ini tidak bisa dihapus karena masih terkait dengan data lain.');
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> loadPaketVendorItems(int paketVendorId) async {
    final list = await DbHelper.instance.getPaketVendorItemsJoined(paketVendorId);
    currentPaketVendorItems.value = list;
  }

  Future<void> addItemToPaketVendor(int paketVendorId, int itemId) async {
    try {
      final detail = PaketVendorDetailModel(paketVendorId: paketVendorId, itemId: itemId);
      await DbHelper.instance.insertPaketVendorDetail(detail.toMap());
      await loadPaketVendorItems(paketVendorId);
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

  Future<void> removeItemFromPaketVendor(int detailId, int paketVendorId) async {
    await DbHelper.instance.deletePaketVendorDetail(detailId);
    await loadPaketVendorItems(paketVendorId);
  }
}
