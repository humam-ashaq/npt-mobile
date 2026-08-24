import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';

class ItemController extends GetxController {
  static ItemController get to => Get.find<ItemController>();
  var itemList = <ItemModel>[].obs;

  var searchItemQuery = ''.obs;
  var selectedItemCategory = 'Semua'.obs;
  var selectedItemVendor = 'Semua Vendor'.obs;
  var currentItemPage = 1.obs;
  final int itemItemsPerPage = 10;

  List<String> get availableVendorsForFilter {
    final vendorCtrl = Get.find<VendorController>();
    if (selectedItemCategory.value == 'Semua') {
      final vendors = vendorCtrl.vendorList.map((v) => v.namaVendor).toSet().toList();
      vendors.sort();
      return ['Semua Vendor', ...vendors];
    } else {
      final vendors = vendorCtrl.vendorList
          .where((v) => v.kategori == selectedItemCategory.value)
          .map((v) => v.namaVendor)
          .toSet()
          .toList();
      vendors.sort();
      return ['Semua Vendor', ...vendors];
    }
  }

  List<ItemModel> get paginatedItemList {
    final vendorCtrl = Get.find<VendorController>();
    var filtered = itemList.where((item) {
      final search = searchItemQuery.value.toLowerCase();
      final matchSearch = item.namaItem.toLowerCase().contains(search);

      final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == item.vendorId);
      final itemCategory = vendor?.kategori ?? 'Lainnya';
      final itemVendorName = vendor?.namaVendor ?? 'Unknown';

      final matchCat = selectedItemCategory.value == 'Semua' || itemCategory == selectedItemCategory.value;
      final matchVendor = selectedItemVendor.value == 'Semua Vendor' || itemVendorName == selectedItemVendor.value;

      return matchSearch && matchCat && matchVendor;
    }).toList();

    filtered.sort((a, b) => a.namaItem.toLowerCase().compareTo(b.namaItem.toLowerCase()));

    int startIndex = (currentItemPage.value - 1) * itemItemsPerPage;
    return filtered.skip(startIndex).take(itemItemsPerPage).toList();
  }

  int get totalItemPages {
    final vendorCtrl = Get.find<VendorController>();
    var filtered = itemList.where((item) {
      final search = searchItemQuery.value.toLowerCase();
      final matchSearch = item.namaItem.toLowerCase().contains(search);

      final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == item.vendorId);
      final itemCategory = vendor?.kategori ?? 'Lainnya';
      final itemVendorName = vendor?.namaVendor ?? 'Unknown';

      final matchCat = selectedItemCategory.value == 'Semua' || itemCategory == selectedItemCategory.value;
      final matchVendor = selectedItemVendor.value == 'Semua Vendor' || itemVendorName == selectedItemVendor.value;

      return matchSearch && matchCat && matchVendor;
    });
    int pages = (filtered.length / itemItemsPerPage).ceil();
    return pages == 0 ? 1 : pages;
  }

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
