import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/tamu_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

class TamuController extends GetxController {
  var allTamuList = <TamuModel>[].obs;
  var filteredTamuList = <TamuModel>[].obs;
  var searchQuery = ''.obs;
  
  int currentAcaraId = -1;

  int get totalHadir => allTamuList.where((t) => t.waktuHadir != null).length;
  int get totalBelumHadir => allTamuList.length - totalHadir;

  Future<void> loadTamu(int acaraId) async {
    currentAcaraId = acaraId;
    final list = await DbHelper.instance.getTamuByAcaraId(acaraId);
    allTamuList.value = list;
    filterTamu(searchQuery.value);
  }

  void filterTamu(String query) {
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredTamuList.value = allTamuList;
    } else {
      final q = query.toLowerCase();
      filteredTamuList.value = allTamuList.where((t) {
        return t.namaTamu.toLowerCase().contains(q);
      }).toList();
    }
  }

  Future<void> checkInTamu(int tamuId) async {
    final tamu = allTamuList.firstWhere((t) => t.id == tamuId);
    final updatedTamu = TamuModel(
      id: tamu.id,
      acaraId: tamu.acaraId,
      namaTamu: tamu.namaTamu,
      waktuHadir: DateTime.now(),
    );
    await DbHelper.instance.updateTamu(updatedTamu);
    await loadTamu(currentAcaraId);
  }

  Future<void> uncheckInTamu(int tamuId) async {
    final tamu = allTamuList.firstWhere((t) => t.id == tamuId);
    final updatedTamu = TamuModel(
      id: tamu.id,
      acaraId: tamu.acaraId,
      namaTamu: tamu.namaTamu,
      waktuHadir: null,
    );
    await DbHelper.instance.updateTamu(updatedTamu);
    await loadTamu(currentAcaraId);
  }

  Future<void> addTamu(int acaraId, String nama, {bool isWalkIn = false}) async {
    final newTamu = TamuModel(
      acaraId: acaraId,
      namaTamu: nama,
      waktuHadir: isWalkIn ? DateTime.now() : null,
    );
    await DbHelper.instance.insertTamu(newTamu);
    await loadTamu(acaraId);
  }
}
