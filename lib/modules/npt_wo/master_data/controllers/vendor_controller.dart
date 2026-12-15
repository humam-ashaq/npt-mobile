import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/vendor_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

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

  var searchVendorQuery = ''.obs;
  var selectedVendorCategory = 'Semua'.obs;
  var currentVendorPage = 1.obs;
  final int vendorItemsPerPage = 10;

  final List<String> staticVendorCategories = [
    'MUA',
    'FG/VG',
    'Entertainment',
    'Decoration',
    'Catering',
    'Tent',
    'Effect',
  ];

  var formVendorKategori = 'MUA'.obs;

  List<String> get allCategories {
    final seen = <String>{};
    final result = <String>[];

    for (final cat in staticVendorCategories) {
      final trimmed = cat.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }

    final dynamicCats = <String>[];
    for (final v in vendorList) {
      final trimmed = v.kategori.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        dynamicCats.add(trimmed);
      }
    }
    dynamicCats.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    result.addAll(dynamicCats);

    return result;
  }

  List<String> get vendorCategories {
    return ['Semua', ...allCategories];
  }

  List<VendorModel> get paginatedVendorList {
    var filtered = vendorList.where((vendor) {
      final search = searchVendorQuery.value.toLowerCase();
      final matchesSearch =
          vendor.namaVendor.toLowerCase().contains(search) ||
          vendor.kategori.toLowerCase().contains(search);
      final matchesCategory =
          selectedVendorCategory.value == 'Semua' ||
          vendor.kategori == selectedVendorCategory.value;
      return matchesSearch && matchesCategory;
    }).toList();

    filtered.sort(
      (a, b) =>
          a.namaVendor.toLowerCase().compareTo(b.namaVendor.toLowerCase()),
    );

    int startIndex = (currentVendorPage.value - 1) * vendorItemsPerPage;
    return filtered.skip(startIndex).take(vendorItemsPerPage).toList();
  }

  int get totalVendorPages {
    var filtered = vendorList.where((vendor) {
      final search = searchVendorQuery.value.toLowerCase();
      final matchesSearch =
          vendor.namaVendor.toLowerCase().contains(search) ||
          vendor.kategori.toLowerCase().contains(search);
      final matchesCategory =
          selectedVendorCategory.value == 'Semua' ||
          vendor.kategori == selectedVendorCategory.value;
      return matchesSearch && matchesCategory;
    });
    int pages = (filtered.length / vendorItemsPerPage).ceil();
    return pages == 0 ? 1 : pages;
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
      Get.snackbar(
        'Gagal Menghapus',
        'Vendor ini tidak bisa dihapus karena masih memiliki Item.',
      );
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
