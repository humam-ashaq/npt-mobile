import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_detail_item_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';

class PaketController extends GetxController {
  var paketList = <PaketModel>[].obs;
  var currentPaketItems = <Map<String, dynamic>>[].obs;
  var currentPaketVendors = <Map<String, dynamic>>[].obs;

  var searchPaketWoQuery = ''.obs;
  var currentPaketWoPage = 1.obs;
  final int paketWoItemsPerPage = 10;

  // Bottom Sheet Filter State
  var bsSelectedCategory = 'Pilih Kategori'.obs;
  var bsSelectedVendor = 'Pilih Vendor'.obs;

  void resetBottomSheetFilters() {
    bsSelectedCategory.value = 'Pilih Kategori';
    bsSelectedVendor.value = 'Pilih Vendor';
  }

  List<String> get bsAvailableVendors {
    if (bsSelectedCategory.value == 'Pilih Kategori') {
      return ['Pilih Vendor'];
    }
    final vendorCtrl = Get.find<VendorController>();
    final vendors = vendorCtrl.vendorList
        .where((v) => v.kategori == bsSelectedCategory.value)
        .map((v) => v.namaVendor)
        .toSet()
        .toList()
      ..sort();
    return ['Pilih Vendor', ...vendors];
  }

  List<PaketVendorModel> get bsFilteredPaketVendors {
    if (bsSelectedVendor.value == 'Pilih Vendor') return [];
    
    final pvCtrl = Get.find<PaketVendorController>();
    final vendorCtrl = Get.find<VendorController>();
    
    final selectedVendorId = vendorCtrl.vendorList
        .firstWhereOrNull((v) => v.namaVendor == bsSelectedVendor.value)
        ?.id;
        
    if (selectedVendorId == null) return [];
    
    return pvCtrl.paketVendorList
        .where((pv) => pv.vendorId == selectedVendorId)
        .toList();
  }

  List<ItemModel> get bsFilteredItems {
    if (bsSelectedVendor.value == 'Pilih Vendor') return [];
    
    final itemCtrl = Get.find<ItemController>();
    final vendorCtrl = Get.find<VendorController>();
    
    final selectedVendorId = vendorCtrl.vendorList
        .firstWhereOrNull((v) => v.namaVendor == bsSelectedVendor.value)
        ?.id;
        
    if (selectedVendorId == null) return [];
    
    return itemCtrl.itemList
        .where((item) => item.vendorId == selectedVendorId)
        .toList();
  }

  List<PaketModel> get paginatedPaketWoList {
    var filtered = paketList.where((paket) {
      final search = searchPaketWoQuery.value.toLowerCase();
      return paket.namaPaket.toLowerCase().contains(search);
    }).toList();

    filtered.sort((a, b) => a.namaPaket.toLowerCase().compareTo(b.namaPaket.toLowerCase()));

    final startIndex = (currentPaketWoPage.value - 1) * paketWoItemsPerPage;
    if (startIndex >= filtered.length) return [];
    
    return filtered.skip(startIndex).take(paketWoItemsPerPage).toList();
  }

  int get totalPaketWoPages {
    var filtered = paketList.where((paket) {
      final search = searchPaketWoQuery.value.toLowerCase();
      return paket.namaPaket.toLowerCase().contains(search);
    }).toList();
    
    return (filtered.length / paketWoItemsPerPage).ceil() == 0 ? 1 : (filtered.length / paketWoItemsPerPage).ceil();
  }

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

  Future<void> loadPaketVendors(int paketId) async {
    final list = await DbHelper.instance.getPaketVendorJoined(paketId);
    currentPaketVendors.value = list;
  }

  Future<void> addPaketVendorToPaket(int paketId, int paketVendorId) async {
    try {
      await DbHelper.instance.insertPaketDetailPaketVendor({
        'paket_id': paketId,
        'paket_vendor_id': paketVendorId,
      });
      await loadPaketVendors(paketId);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        Get.snackbar('Gagal', 'Paket Vendor ini sudah ada di dalam paket WO.');
      } else {
        Get.snackbar('Error', 'Terjadi kesalahan database: $e');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> removePaketVendorFromPaket(int detailId, int paketId) async {
    await DbHelper.instance.deletePaketDetailPaketVendor(detailId);
    await loadPaketVendors(paketId);
  }
}
