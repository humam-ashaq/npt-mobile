import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_detail_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';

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

  Future<int> addPaketVendor(PaketVendorModel paket) async {
    final id = await DbHelper.instance.insertPaketVendor(paket.toMap());
    await loadPaketVendorList();
    return id;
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

  Future<void> addItemToPaketVendor(int paketVendorId, int itemId, {int kuantitas = 1, String? satuan}) async {
    try {
      final detail = PaketVendorDetailModel(
        paketVendorId: paketVendorId, 
        itemId: itemId,
        kuantitas: kuantitas,
        satuan: satuan,
      );
      await DbHelper.instance.insertPaketVendorDetail(detail.toMap());
      await recalculatePackagePrices(paketVendorId);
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
    await recalculatePackagePrices(paketVendorId);
    await loadPaketVendorItems(paketVendorId);
  }

  Future<void> recalculatePackagePrices(int paketVendorId) async {
    final list = await DbHelper.instance.getPaketVendorItemsJoined(paketVendorId);
    int totalBeli = list.fold(0, (sum, item) => sum + ((item['harga_collab'] as int) * (item['kuantitas'] as int)));
    int totalJual = list.fold(0, (sum, item) => sum + ((item['harga_publish'] as int) * (item['kuantitas'] as int)));

    final paketList = await DbHelper.instance.getPaketVendorList();
    final pMap = paketList.firstWhereOrNull((p) => p['id'] == paketVendorId);
    if (pMap != null) {
      final paket = PaketVendorModel.fromMap(pMap);
      final updatedPaket = PaketVendorModel(
        id: paket.id,
        vendorId: paket.vendorId,
        namaPaketVendor: paket.namaPaketVendor,
        hargaCollab: totalBeli,
        hargaPublish: totalJual,
      );
      await DbHelper.instance.updatePaketVendor(updatedPaket.toMap());
      await loadPaketVendorList();
    }
  }

  Future<void> updateItemInPaketVendor(int detailId, int kuantitas, String? satuan, int paketVendorId) async {
    try {
      await DbHelper.instance.updatePaketVendorDetail(detailId, kuantitas, satuan);
      await recalculatePackagePrices(paketVendorId);
      await loadPaketVendorItems(paketVendorId);
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
