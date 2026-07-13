import 'package:get/get.dart';
import '../models/tamu_model.dart';
import '../database/db_helper.dart';

class TamuController extends GetxController {
  var tamuList = <TamuModel>[].obs;
  var currentAcaraId = 0.obs;

  Future<void> loadTamu(int acaraId) async {
    currentAcaraId.value = acaraId;
    final list = await DbHelper.instance.getTamuByAcaraId(acaraId);
    tamuList.value = list;
  }

  Future<void> addTamu(String nama, int acaraId) async {
    final tamu = TamuModel(
      acaraId: acaraId,
      namaTamu: nama,
      waktuKehadiran: DateTime.now(),
    );
    await DbHelper.instance.insertTamu(tamu);
    await loadTamu(acaraId);
  }

  Future<void> deleteTamu(int id, int acaraId) async {
    await DbHelper.instance.deleteTamu(id);
    await loadTamu(acaraId);
  }
}
