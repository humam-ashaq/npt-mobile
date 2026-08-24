import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/klien_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

class KlienController extends GetxController {
  var klienList = <KlienModel>[].obs;
  var searchKlienQuery = ''.obs;

  var currentKlienPage = 1.obs;
  final int klienItemsPerPage = 10;

  List<KlienModel> get paginatedKlienList {
    var filtered = klienList.where((klien) {
      final search = searchKlienQuery.value.toLowerCase();
      final clientName = ('${klien.namaPria} & ${klien.namaWanita}').toLowerCase();
      return clientName.contains(search) || klien.kontak.toLowerCase().contains(search);
    }).toList();

    filtered.sort((a, b) {
      String nameA = ('${a.namaPria} & ${a.namaWanita}').toLowerCase();
      String nameB = ('${b.namaPria} & ${b.namaWanita}').toLowerCase();
      return nameA.compareTo(nameB);
    });

    int startIndex = (currentKlienPage.value - 1) * klienItemsPerPage;
    return filtered.skip(startIndex).take(klienItemsPerPage).toList();
  }

  int get totalKlienPages {
    var filtered = klienList.where((klien) {
      final search = searchKlienQuery.value.toLowerCase();
      final clientName = ('${klien.namaPria} & ${klien.namaWanita}').toLowerCase();
      return clientName.contains(search) || klien.kontak.toLowerCase().contains(search);
    });
    int pages = (filtered.length / klienItemsPerPage).ceil();
    return pages == 0 ? 1 : pages;
  }

  @override
  void onInit() {
    super.onInit();
    loadKlienList();
  }

  Future<void> loadKlienList() async {
    final list = await DbHelper.instance.getKlienList();
    klienList.value = list;
  }

  Future<void> addKlien(KlienModel klien) async {
    await DbHelper.instance.insertKlien(klien);
    await loadKlienList();
  }

  Future<int> addKlienAndReturnId(String pria, String wanita, String kontak, {String? alamat}) async {
    final model = KlienModel(namaPria: pria, namaWanita: wanita, kontak: kontak, alamat: alamat);
    int id = await DbHelper.instance.insertKlien(model);
    await loadKlienList();
    return id;
  }

  Future<void> updateKlien(KlienModel klien) async {
    await DbHelper.instance.updateKlien(klien);
    await loadKlienList();
  }

  Future<void> deleteKlien(int id) async {
    try {
      await DbHelper.instance.deleteKlien(id);
      await loadKlienList();
    } on DatabaseException catch (e) {
      if (e.isDatabaseClosedError()) {
        Get.snackbar('Error', 'Database tertutup.');
      } else {
        Get.snackbar('Gagal Menghapus', 'Klien ini tidak bisa dihapus karena masih terkait dengan Acara.');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }
}
