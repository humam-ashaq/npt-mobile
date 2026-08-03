import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/paket_vendor_model.dart';
import '../models/paket_vendor_detail_model.dart';
import '../database/db_helper.dart';
import 'vendor_controller.dart';

class PaketVendorController extends GetxController {
  var paketVendorList = <PaketVendorModel>[].obs;
  var currentPaketVendorItems = <Map<String, dynamic>>[].obs;

  var searchPaketQuery = ''.obs;
  var selectedPaketCategory = 'Semua'.obs;
  var selectedPaketVendor = 'Semua Vendor'.obs;
  var currentPaketVendorPage = 1.obs;
  final int paketVendorItemsPerPage = 10;

  List<String> get availableVendorsForFilter {
    final vendorCtrl = Get.find<VendorController>();
    if (selectedPaketCategory.value == 'Semua') {
      return ['Semua Vendor', ...vendorCtrl.vendorList.map((v) => v.namaVendor).toSet().toList()..sort()];
    }
    return ['Semua Vendor', ...vendorCtrl.vendorList.where((v) => v.kategori == selectedPaketCategory.value).map((v) => v.namaVendor).toSet().toList()..sort()];
  }

  List<PaketVendorModel> get paginatedPaketVendorList {
    final vendorCtrl = Get.find<VendorController>();
    
    var filtered = paketVendorList.where((paket) {
      final search = searchPaketQuery.value.toLowerCase();
      final matchSearch = paket.namaPaketVendor.toLowerCase().contains(search);

      final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == paket.vendorId);
      final vendorCat = vendor?.kategori ?? '';
      final vendorName = vendor?.namaVendor ?? '';

      final matchCat = selectedPaketCategory.value == 'Semua' || vendorCat == selectedPaketCategory.value;
      final matchVen = selectedPaketVendor.value == 'Semua Vendor' || vendorName == selectedPaketVendor.value;

      return matchSearch && matchCat && matchVen;
    }).toList();

    filtered.sort((a, b) => a.namaPaketVendor.toLowerCase().compareTo(b.namaPaketVendor.toLowerCase()));

    final startIndex = (currentPaketVendorPage.value - 1) * paketVendorItemsPerPage;
    if (startIndex >= filtered.length) return [];
    
    return filtered.skip(startIndex).take(paketVendorItemsPerPage).toList();
  }

  int get totalPaketVendorPages {
    final vendorCtrl = Get.find<VendorController>();
    
    var filtered = paketVendorList.where((paket) {
      final search = searchPaketQuery.value.toLowerCase();
      final matchSearch = paket.namaPaketVendor.toLowerCase().contains(search);

      final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == paket.vendorId);
      final vendorCat = vendor?.kategori ?? '';
      final vendorName = vendor?.namaVendor ?? '';

      final matchCat = selectedPaketCategory.value == 'Semua' || vendorCat == selectedPaketCategory.value;
      final matchVen = selectedPaketVendor.value == 'Semua Vendor' || vendorName == selectedPaketVendor.value;

      return matchSearch && matchCat && matchVen;
    }).toList();
    
    return (filtered.length / paketVendorItemsPerPage).ceil() == 0 ? 1 : (filtered.length / paketVendorItemsPerPage).ceil();
  }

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
