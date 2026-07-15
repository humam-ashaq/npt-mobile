import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/item_model.dart';
import '../database/db_helper.dart';
import 'vendor_controller.dart';

class ItemController extends GetxController {
  var itemList = <ItemModel>[].obs;

  Map<String, List<ItemModel>> get groupedItems {
    final vendorCtrl = Get.find<VendorController>();
    final map = <String, List<ItemModel>>{};
    for (var item in itemList) {
      final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == item.vendorId);
      final kategori = vendor?.kategori ?? 'Lainnya';
      map.putIfAbsent(kategori, () => []).add(item);
    }
    return map;
  }

  @override
  void onInit() {
    super.onInit();
    loadItemList();
  }

  Future<void> loadItemList() async {
    final list = await DbHelper.instance.getItemList();
    itemList.value = list;
  }

  Future<void> addItem(ItemModel item) async {
    await DbHelper.instance.insertItem(item);
    await loadItemList();
  }

  Future<void> updateItem(ItemModel item) async {
    await DbHelper.instance.updateItem(item);
    await loadItemList();
  }

  Future<void> deleteItem(int id) async {
    try {
      await DbHelper.instance.deleteItem(id);
      await loadItemList();
    } on DatabaseException {
      Get.snackbar('Gagal Menghapus', 'Item ini tidak bisa dihapus karena masih digunakan di Paket atau Acara.');
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
