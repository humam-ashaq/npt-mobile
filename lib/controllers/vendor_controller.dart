import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/vendor_model.dart';
import '../database/db_helper.dart';

class VendorController extends GetxController {
  static VendorController get to => Get.find<VendorController>();
  var vendorList = <VendorModel>[].obs;

  Map<String, List<VendorModel>> get groupedVendors {
    final map = <String, List<VendorModel>>{};
    for (var vendor in vendorList) {
      map.putIfAbsent(vendor.kategori, () => []).add(vendor);
    }
    return map;
  }

  @override
  void onInit() {
    super.onInit();
    loadVendorList();
  }

  Future<void> loadVendorList() async {
    final list = await DbHelper.instance.getVendorList();
    vendorList.value = list;
  }

  Future<void> addVendor(VendorModel vendor) async {
    await DbHelper.instance.insertVendor(vendor);
    await loadVendorList();
  }

  Future<void> updateVendor(VendorModel vendor) async {
    await DbHelper.instance.updateVendor(vendor);
    await loadVendorList();
  }

  Future<void> deleteVendor(int id) async {
    try {
      await DbHelper.instance.deleteVendor(id);
      await loadVendorList();
    } on DatabaseException {
      Get.snackbar('Gagal Menghapus', 'Vendor ini tidak bisa dihapus karena masih memiliki Item.');
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
