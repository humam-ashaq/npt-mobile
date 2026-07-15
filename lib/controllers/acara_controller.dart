import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../models/acara_model.dart';
import '../models/acara_detail_item_model.dart';
import '../models/termin_model.dart';
import '../database/db_helper.dart';

class AcaraController extends GetxController {
  var acaraListJoined = <Map<String, dynamic>>[].obs;
  
  var currentAcara = Rxn<AcaraModel>();
  var currentDetailItems = <AcaraDetailItemModel>[].obs;
  var currentTerminList = <TerminModel>[].obs;
  var totalDibayar = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadAcaraList();
  }

  Future<void> loadAcaraList() async {
    final list = await DbHelper.instance.getAcaraListWithKlien();
    acaraListJoined.value = list;
  }

  Future<int> createAcara(int klienId, String tanggalAcara, {String? tempatAcara, int? masterPaketId}) async {
    final newAcara = AcaraModel(
      klienId: klienId,
      tanggalAcara: tanggalAcara,
      tempatAcara: tempatAcara,
      masterPaketId: masterPaketId,
      totalBiaya: 0,
      statusLunas: false,
    );
    int id = await DbHelper.instance.insertAcara(newAcara);
    
    if (masterPaketId != null) {
      await explodePackageIntoAcara(id, masterPaketId);
    }
    
    await loadAcaraList();
    return id;
  }

  Future<void> loadAcaraDetail(int acaraId) async {
    final acara = await DbHelper.instance.getAcaraById(acaraId);
    currentAcara.value = acara;
    
    final items = await DbHelper.instance.getAcaraDetailItems(acaraId);
    currentDetailItems.value = items;
    
    final termins = await DbHelper.instance.getTerminList(acaraId);
    currentTerminList.value = termins;
    
    totalDibayar.value = await DbHelper.instance.getTotalDibayar(acaraId);
  }

  Future<void> addItemToAcara(int acaraId, int itemId, int hargaDeal) async {
    try {
      final detail = AcaraDetailItemModel(acaraId: acaraId, itemId: itemId, hargaDeal: hargaDeal);
      await DbHelper.instance.insertAcaraDetailItem(detail);
      await _recalculateTotalBiaya(acaraId);
      await loadAcaraDetail(acaraId);
      await loadAcaraList();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        Get.snackbar('Gagal', 'Item ini sudah ditambahkan ke acara ini.');
      } else {
        Get.snackbar('Error', 'Terjadi kesalahan database: $e');
      }
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> explodePackageIntoAcara(int acaraId, int paketId) async {
    final paketItems = await DbHelper.instance.getPaketDetailItems(paketId);
    
    int skippedCount = 0;
    for (final paketItem in paketItems) {
      try {
        final masterItem = await DbHelper.instance.getItemById(paketItem.itemId);
        if (masterItem == null) continue;
        
        final detail = AcaraDetailItemModel(acaraId: acaraId, itemId: masterItem.id!, hargaDeal: masterItem.hargaDasar);
        await DbHelper.instance.insertAcaraDetailItem(detail);
      } on DatabaseException catch (e) {
        if (e.isUniqueConstraintError()) {
          skippedCount++; // Item already exists in this event
        }
      }
    }
    
    if (skippedCount > 0) {
      Get.snackbar('Info', '\$skippedCount item dilewati karena sudah ada di acara ini.');
    }
    
    await _recalculateTotalBiaya(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> removeItemFromAcara(int detailId, int acaraId) async {
    await DbHelper.instance.deleteAcaraDetailItem(detailId);
    await _recalculateTotalBiaya(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> _recalculateTotalBiaya(int acaraId) async {
    final acara = await DbHelper.instance.getAcaraById(acaraId);
    if (acara == null) return;
    
    final items = await DbHelper.instance.getAcaraDetailItems(acaraId);
    int totalBiaya = items.fold(0, (sum, item) => sum + item.hargaDeal);
    
    final updatedAcara = AcaraModel(
      id: acara.id,
      klienId: acara.klienId,
      tanggalAcara: acara.tanggalAcara,
      totalBiaya: totalBiaya,
      statusLunas: acara.statusLunas,
    );
    await DbHelper.instance.updateAcara(updatedAcara);
    // After total biaya changes, status lunas might change
    await _recalculateStatus(acaraId);
  }

  Future<void> addTermin(int acaraId, int nominal, String keterangan) async {
    final termin = TerminModel(
      acaraId: acaraId,
      nominal: nominal,
      tanggalBayar: DateTime.now(),
      keterangan: keterangan,
    );
    await DbHelper.instance.insertTermin(termin);
    await _recalculateStatus(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }
  
  Future<void> removeTermin(int terminId, int acaraId) async {
    await DbHelper.instance.deleteTermin(terminId);
    await _recalculateStatus(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> _recalculateStatus(int acaraId) async {
    final acara = await DbHelper.instance.getAcaraById(acaraId);
    if (acara == null) return;
    
    int totalPaid = await DbHelper.instance.getTotalDibayar(acaraId);
    bool isLunas = totalPaid >= acara.totalBiaya && acara.totalBiaya > 0;
    
    final updatedAcara = AcaraModel(
      id: acara.id,
      klienId: acara.klienId,
      tanggalAcara: acara.tanggalAcara,
      totalBiaya: acara.totalBiaya,
      statusLunas: isLunas,
    );
    
    await DbHelper.instance.updateAcara(updatedAcara);
  }

  Future<void> deleteAcara(int id) async {
    await DbHelper.instance.deleteAcara(id);
    await loadAcaraList();
  }
}
