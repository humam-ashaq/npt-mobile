import 'package:get/get.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

class UsherTamuController extends GetxController {
  var allTamuList = <UsherTamuModel>[].obs;
  var filteredTamuList = <UsherTamuModel>[].obs;
  var isLoading = false.obs;
  var searchQuery = ''.obs;

  UsherAcaraModel? currentAcara;

  int get totalTamu => allTamuList.fold(0, (sum, item) => sum + item.rombongan);
  int get totalHadir => allTamuList.where((t) => t.isHadir).fold(0, (sum, item) => sum + item.rombongan);
  int get totalBelumHadir => totalTamu - totalHadir;

  Future<void> loadTamu(UsherAcaraModel acara) async {
    isLoading.value = true;
    currentAcara = acara;
    final list = await DbHelper.instance.getUsherTamuByAcaraId(acara.id!);
    // Sort so that newer check-ins or newer guests appear appropriately, e.g., alphabetically or by id
    list.sort((a, b) => a.nama.compareTo(b.nama));
    allTamuList.value = list;
    filterTamu(searchQuery.value);
    isLoading.value = false;
  }

  void filterTamu(String query) {
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredTamuList.value = allTamuList;
    } else {
      final q = query.toLowerCase();
      filteredTamuList.value = allTamuList.where((t) {
        return t.nama.toLowerCase().contains(q);
      }).toList();
    }
  }

  Future<void> searchTamu(String query) async {
    if (currentAcara == null) return;
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredTamuList.value = allTamuList;
    } else {
      final list = await DbHelper.instance.searchUsherTamu(currentAcara!.id!, query);
      filteredTamuList.value = list;
    }
  }

  Future<void> addTamuOnTheSpot(String nama, int rombongan) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      isHadir: true,
      waktuKehadiran: DateTime.now(),
    );
    await DbHelper.instance.insertUsherTamu(newTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> addTamuWithoutCheckIn(String nama, int rombongan) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      isHadir: false,
    );
    await DbHelper.instance.insertUsherTamu(newTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> updateStatusHadir(int idTamu, bool isHadir) async {
    if (currentAcara == null) return;
    final tamu = allTamuList.firstWhere((t) => t.id == idTamu);
    final updatedTamu = UsherTamuModel(
      id: tamu.id,
      idAcara: tamu.idAcara,
      nama: tamu.nama,
      rombongan: tamu.rombongan,
      fotoPath: tamu.fotoPath,
      isHadir: isHadir,
      waktuKehadiran: isHadir ? DateTime.now() : null,
    );
    await DbHelper.instance.updateUsherTamu(updatedTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> updateTamuData(int idTamu, String nama, int rombongan) async {
    if (currentAcara == null) return;
    final tamu = allTamuList.firstWhere((t) => t.id == idTamu);
    final updatedTamu = UsherTamuModel(
      id: tamu.id,
      idAcara: tamu.idAcara,
      nama: nama,
      rombongan: rombongan,
      fotoPath: tamu.fotoPath,
      isHadir: tamu.isHadir,
      waktuKehadiran: tamu.waktuKehadiran,
    );
    await DbHelper.instance.updateUsherTamu(updatedTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> deleteTamu(int idTamu) async {
    if (currentAcara == null) return;
    await DbHelper.instance.deleteUsherTamu(idTamu);
    await loadTamu(currentAcara!);
  }
}
