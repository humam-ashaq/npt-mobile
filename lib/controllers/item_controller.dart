import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/item_model.dart';
import '../database/db_helper.dart';

class ItemController extends GetxController {
  var itemList = <ItemModel>[].obs;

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
    } on DatabaseException catch (e) {
      Get.snackbar('Gagal Menghapus', 'Item ini tidak bisa dihapus karena masih terkait dengan Acara.');
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
