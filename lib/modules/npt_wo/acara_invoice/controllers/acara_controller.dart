import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_detail_item_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/termin_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';

class AcaraController extends GetxController {
  var acaraListJoined = <Map<String, dynamic>>[].obs;
  
  var currentAcara = Rxn<AcaraModel>();
  var currentDetailItems = <AcaraDetailItemModel>[].obs;
  var currentTerminList = <TerminModel>[].obs;
  var totalDibayar = 0.obs;

  var totalCollab = 0.obs;
  var totalPublish = 0.obs;
  var hargaJualDeal = 0.obs;
  var diskonBerkahNPT = 0.obs;

  var searchQuery = ''.obs;
  var filterStatus = 'Semua'.obs;
  var currentPage = 1.obs;
  final int itemsPerPage = 10;

  bool isPaketVendorInCurrentAcara(int paketVendorId) {
    return currentDetailItems.any((d) => d.paketVendorRefId == paketVendorId);
  }

  void _showSafeSnackbar(String title, String message) {
    if (Get.overlayContext != null) {
      Get.snackbar(title, message);
    }
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
    currentPage.value = 1;
  }

  void updateFilterStatus(String status) {
    filterStatus.value = status;
    currentPage.value = 1;
  }

  void nextPage() {
    if (currentPage.value < totalPages) {
      currentPage.value++;
    }
  }

  void prevPage() {
    if (currentPage.value > 1) {
      currentPage.value--;
    }
  }

  List<Map<String, dynamic>> get filteredAcaraList {
    var filtered = allAcaraSorted;
    
    if (searchQuery.value.isNotEmpty) {
      final search = searchQuery.value.toLowerCase();
      filtered = filtered.where((acara) {
        final clientName = ('${acara['nama_pria']} & ${acara['nama_wanita']}').toLowerCase();
        
        String dateStr = (acara['tanggal_acara'] ?? '').toLowerCase();
        DateTime? dt = DateTime.tryParse(acara['tanggal_acara'] ?? '');
        if (dt != null) {
          const months = ['januari', 'februari', 'maret', 'april', 'mei', 'juni', 'juli', 'agustus', 'september', 'oktober', 'november', 'desember'];
          dateStr = "${dt.day} ${months[dt.month - 1]} ${dt.year}";
        }

        return clientName.contains(search) || dateStr.contains(search) || (acara['tanggal_acara'] ?? '').toLowerCase().contains(search);
      }).toList();
    }

    if (filterStatus.value == 'Lunas') {
      filtered = filtered.where((a) => (a['status_lunas'] as int) == 1).toList();
    } else if (filterStatus.value == 'Belum Lunas') {
      filtered = filtered.where((a) => (a['status_lunas'] as int) == 0).toList();
    }
    
    return filtered;
  }

  int get totalPages {
    final count = filteredAcaraList.length;
    if (count == 0) return 1;
    return (count / itemsPerPage).ceil();
  }

  List<Map<String, dynamic>> get paginatedAcaraList {
    int startIndex = (currentPage.value - 1) * itemsPerPage;
    return filteredAcaraList.skip(startIndex).take(itemsPerPage).toList();
  }

  List<Map<String, dynamic>> get allAcaraSorted {
    var sorted = List<Map<String, dynamic>>.from(acaraListJoined);
    sorted.sort((a, b) => (a['tanggal_acara'] ?? '').compareTo(b['tanggal_acara'] ?? ''));
    return sorted;
  }

  List<Map<String, dynamic>> get top3UpcomingAcara {
    return allAcaraSorted.take(3).toList();
  }

  @override
  void onInit() {
    super.onInit();
    syncLegacyPrices();
  }

  Future<void> syncLegacyPrices() async {
    final list = await DbHelper.instance.getAcaraListWithKlien();
    for (var map in list) {
      final id = map['id'] as int;
      final acara = await DbHelper.instance.getAcaraById(id);
      if (acara == null) continue;

      final items = await DbHelper.instance.getAcaraDetailItems(id);
      final int col = items.fold(
        0,
        (sum, item) => sum + (item.hargaCollab * item.kuantitas),
      );
      final int margin = acara.marginWo ?? 0;
      final int calculatedTotal = acara.tipeMargin == 'persentase'
          ? col + (col * margin ~/ 100)
          : col + margin;
      final int totalPaid = await DbHelper.instance.getTotalDibayar(id);
      final bool expectedLunas =
          totalPaid >= calculatedTotal && calculatedTotal > 0;

      if (acara.totalBiaya != calculatedTotal ||
          acara.statusLunas != expectedLunas) {
        await _recalculateAll(id);
      }
    }
    await loadAcaraList();
  }

  Future<void> loadAcaraList() async {
    final list = await DbHelper.instance.getAcaraListWithKlien();
    acaraListJoined.value = list;
  }

  Future<int> createAcara(int klienId, String tanggalAcara, {String? waktuAcara, String? tempatAcara, int? masterPaketId}) async {
    final newAcara = AcaraModel(
      klienId: klienId,
      tanggalAcara: tanggalAcara,
      waktuAcara: waktuAcara,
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

  Future<void> updateAcara(int id, int klienId, String tanggalAcara, {String? waktuAcara, String? tempatAcara, int? masterPaketId}) async {
    final existing = currentAcara.value;
    if (existing == null) return;
    
    final updated = AcaraModel(
      id: id,
      klienId: klienId,
      tanggalAcara: tanggalAcara,
      waktuAcara: waktuAcara,
      tempatAcara: tempatAcara,
      masterPaketId: masterPaketId,
      totalBiaya: existing.totalBiaya,
      statusLunas: existing.statusLunas,
      marginWo: existing.marginWo,
      tipeMargin: existing.tipeMargin,
    );
    
    await DbHelper.instance.updateAcara(updated);
    await loadAcaraDetail(id);
    await loadAcaraList();
  }

  Future<void> loadAcaraDetail(int acaraId) async {
    final acara = await DbHelper.instance.getAcaraById(acaraId);
    currentAcara.value = acara;
    
    final items = await DbHelper.instance.getAcaraDetailItems(acaraId);
    currentDetailItems.value = items;
    
    final termins = await DbHelper.instance.getTerminList(acaraId);
    currentTerminList.value = termins;
    
    totalDibayar.value = await DbHelper.instance.getTotalDibayar(acaraId);
    _recalculateSummary();
  }

  void _recalculateSummary() {
    final acara = currentAcara.value;
    final items = currentDetailItems;
    if (acara == null) return;

    int col = items.fold(0, (sum, item) => sum + (item.hargaCollab * item.kuantitas));
    int pub = items.fold(0, (sum, item) => sum + (item.hargaPublish * item.kuantitas));
    
    totalCollab.value = col;
    totalPublish.value = pub;

    int margin = acara.marginWo ?? 0;
    if (acara.tipeMargin == 'persentase') {
      hargaJualDeal.value = col + (col * margin ~/ 100);
    } else {
      hargaJualDeal.value = col + margin;
    }

    diskonBerkahNPT.value = pub - hargaJualDeal.value;
  }

  Future<bool> saveUnifiedServiceToAcara({
    required int acaraId,
    int? existingVendorId,
    required String kategori,
    String? customVendorName,
    int? existingPaketVendorId,
    String? customPaketName,
    required int hargaCollab,
    required int hargaPublish,
    int kuantitas = 1,
    String? satuan,
    String? catatanItem,
    List<UnifiedDraftItem> draftItems = const [],
  }) async {
    if (existingPaketVendorId != null &&
        currentAcara.value?.id == acaraId &&
        isPaketVendorInCurrentAcara(existingPaketVendorId)) {
      _showSafeSnackbar(
        'Paket Sudah Ada',
        'Paket ini sudah ditambahkan ke acara ini. Sesuaikan kuantitas atau gunakan Paket Custom.',
      );
      return false;
    }

    try {
      await DbHelper.instance.saveUnifiedServiceTransaction(
        acaraId: acaraId,
        existingVendorId: existingVendorId,
        kategori: kategori,
        customVendorName: customVendorName,
        existingPaketVendorId: existingPaketVendorId,
        customPaketName: customPaketName,
        hargaCollab: hargaCollab,
        hargaPublish: hargaPublish,
        kuantitas: kuantitas,
        satuan: satuan,
        catatanItem: catatanItem,
        draftItems: draftItems,
      );

      // Reload Master Data controllers FIRST so new vendors/packages/items resolve immediately
      await Future.wait([
        if (Get.isRegistered<VendorController>())
          Get.find<VendorController>().loadVendorList(),
        if (Get.isRegistered<PaketVendorController>())
          Get.find<PaketVendorController>().loadPaketVendorList(),
        if (Get.isRegistered<ItemController>())
          Get.find<ItemController>().loadItemList(),
      ]);

      await _recalculateAll(acaraId);
      await loadAcaraDetail(acaraId);
      await loadAcaraList();
      return true;
    } on DuplicatePaketVendorInAcaraException {
      _showSafeSnackbar(
        'Paket Sudah Ada',
        'Paket ini sudah ditambahkan ke acara ini. Sesuaikan kuantitas atau gunakan Paket Custom.',
      );
      return false;
    } on DatabaseException catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan database: $e');
      return false;
    } catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan: $e');
      return false;
    }
  }

  Future<void> addItemToAcara(int acaraId, int itemId, int hargaCollab, int hargaPublish, {int kuantitas = 1, String? satuan, String? catatanItem}) async {
    try {
      final detail = AcaraDetailItemModel(
        acaraId: acaraId, 
        itemId: itemId, 
        hargaDeal: hargaPublish,
        hargaCollab: hargaCollab,
        hargaPublish: hargaPublish,
        kuantitas: kuantitas,
        satuan: satuan,
        catatanItem: catatanItem,
      );
      await DbHelper.instance.insertAcaraDetailItem(detail);
      await _recalculateAll(acaraId);
      await loadAcaraDetail(acaraId);
      await loadAcaraList();
    } on DatabaseException catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan database: $e');
    } catch (e) {
      Get.snackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> addPaketVendorToAcara(int acaraId, int paketVendorId) async {
    final db = DbHelper.instance;
    final paketMaps = await db.getPaketVendorList();
    final paketMap = paketMaps.firstWhereOrNull((p) => p['id'] == paketVendorId);
    if (paketMap == null) return;
    
    final int hCollab = paketMap['harga_collab'];
    final int hPublish = paketMap['harga_publish'];

    final detailMaps = await db.getPaketVendorDetails(paketVendorId);

    // Insert Parent Row (item_id is null)
    final parentDetail = AcaraDetailItemModel(
      acaraId: acaraId,
      itemId: null,
      hargaDeal: hPublish,
      hargaCollab: hCollab,
      hargaPublish: hPublish,
      paketVendorRefId: paketVendorId,
      isPaketParent: true,
    );
    await db.insertAcaraDetailItem(parentDetail);

    // Insert Child Rows (item_id is not null)
    for (var d in detailMaps) {
      final childDetail = AcaraDetailItemModel(
        acaraId: acaraId,
        itemId: d['item_id'],
        hargaDeal: 0,
        hargaCollab: 0,
        hargaPublish: 0,
        kuantitas: d['kuantitas'] ?? 1,
        satuan: d['satuan'],
        paketVendorRefId: paketVendorId,
        isPaketParent: false,
      );
      try {
        await db.insertAcaraDetailItem(childDetail);
      } catch (e) {
        // Ignore if insert fails
      }
    }

    await _recalculateAll(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<bool> createAndApplyCustomPaketWo({
    required int acaraId,
    required String namaPaketWo,
    required List<UnifiedServiceDraft> drafts,
  }) async {
    final trimmedNama = namaPaketWo.trim();
    if (trimmedNama.isEmpty) {
      _showSafeSnackbar('Validasi', 'Nama Paket WO tidak boleh kosong.');
      return false;
    }
    if (drafts.isEmpty) {
      _showSafeSnackbar(
        'Validasi',
        'Minimal tambahkan 1 Paket Vendor ke dalam Paket WO.',
      );
      return false;
    }

    if (Get.isRegistered<PaketController>()) {
      final exists = Get.find<PaketController>().paketList.any(
        (p) => p.namaPaket.trim().toLowerCase() == trimmedNama.toLowerCase(),
      );
      if (exists) {
        _showSafeSnackbar(
          'Nama Paket Sudah Ada',
          'Paket WO "$trimmedNama" sudah ada di database. Gunakan nama unik atau pilih dari daftar template.',
        );
        return false;
      }
    }

    try {
      final result = await DbHelper.instance
          .createCustomPaketWoAndApplyTransaction(
            acaraId: acaraId,
            namaPaketWo: trimmedNama,
            drafts: drafts,
          );

      // Reload ALL 4 Master Data controllers FIRST
      await Future.wait([
        if (Get.isRegistered<VendorController>())
          Get.find<VendorController>().loadVendorList(),
        if (Get.isRegistered<PaketVendorController>())
          Get.find<PaketVendorController>().loadPaketVendorList(),
        if (Get.isRegistered<ItemController>())
          Get.find<ItemController>().loadItemList(),
        if (Get.isRegistered<PaketController>())
          Get.find<PaketController>().loadPaketList(),
      ]);

      await _recalculateAll(acaraId);
      await loadAcaraDetail(acaraId);
      await loadAcaraList();

      if (result.skippedCount > 0) {
        _showSafeSnackbar(
          'Berhasil',
          'Paket WO "$trimmedNama" disimpan. ${result.appliedCount} layanan diterapkan (${result.skippedCount} dilewati karena sudah ada di acara).',
        );
      } else {
        _showSafeSnackbar(
          'Berhasil',
          'Paket WO "$trimmedNama" berhasil disimpan dan diterapkan ke acara.',
        );
      }
      return true;
    } on DuplicatePaketWoNameException {
      _showSafeSnackbar(
        'Nama Paket Sudah Ada',
        'Paket WO "$trimmedNama" sudah ada di database. Gunakan nama unik atau pilih dari daftar template.',
      );
      return false;
    } on DatabaseException catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan database: $e');
      return false;
    } catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan: $e');
      return false;
    }
  }

  Future<void> explodePackageIntoAcara(int acaraId, int paketId) async {
    try {
      final result = await DbHelper.instance.explodePaketWoToAcaraTransaction(
        acaraId: acaraId,
        paketId: paketId,
      );

      await _recalculateAll(acaraId);
      await loadAcaraDetail(acaraId);
      await loadAcaraList();

      if (result.skippedCount > 0) {
        _showSafeSnackbar(
          'Info',
          '${result.skippedCount} layanan/item dilewati karena sudah ada di acara ini.',
        );
      }
    } on DatabaseException catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan database: $e');
    } catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan: $e');
    }
  }

  Future<void> removeItemFromAcara(int detailId, int acaraId) async {
    await DbHelper.instance.deleteAcaraDetailItem(detailId);
    await _recalculateAll(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> removePaketVendorFromAcara(int acaraId, int paketVendorRefId) async {
    final items = await DbHelper.instance.getAcaraDetailItems(acaraId);
    for (var item in items) {
      if (item.paketVendorRefId == paketVendorRefId) {
        await DbHelper.instance.deleteAcaraDetailItem(item.id!);
      }
    }
    await _recalculateAll(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> _recalculateAll(int acaraId) async {
    final acara = await DbHelper.instance.getAcaraById(acaraId);
    if (acara == null) return;
    
    final items = await DbHelper.instance.getAcaraDetailItems(acaraId);
    int col = items.fold(0, (sum, item) => sum + (item.hargaCollab * item.kuantitas));
    int margin = acara.marginWo ?? 0;
    int calculatedTotal;
    
    if (acara.tipeMargin == 'persentase') {
      calculatedTotal = col + (col * margin ~/ 100);
    } else {
      calculatedTotal = col + margin;
    }
    
    final updatedAcara = AcaraModel(
      id: acara.id,
      klienId: acara.klienId,
      tanggalAcara: acara.tanggalAcara,
      waktuAcara: acara.waktuAcara,
      tempatAcara: acara.tempatAcara,
      masterPaketId: acara.masterPaketId,
      totalBiaya: calculatedTotal,
      statusLunas: acara.statusLunas,
      marginWo: acara.marginWo,
      tipeMargin: acara.tipeMargin,
    );
    await DbHelper.instance.updateAcara(updatedAcara);
    await _recalculateStatus(acaraId);
  }

  Future<void> addTermin(
    int acaraId,
    int nominal,
    String keterangan, {
    DateTime? tanggalBayar,
  }) async {
    final termin = TerminModel(
      acaraId: acaraId,
      nominal: nominal,
      tanggalBayar: tanggalBayar ?? DateTime.now(),
      keterangan: keterangan,
    );
    await DbHelper.instance.insertTermin(termin);
    await _recalculateStatus(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> updateTermin(TerminModel termin) async {
    await DbHelper.instance.updateTermin(termin);
    await _recalculateStatus(termin.acaraId);
    await loadAcaraDetail(termin.acaraId);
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
      waktuAcara: acara.waktuAcara,
      tempatAcara: acara.tempatAcara,
      masterPaketId: acara.masterPaketId,
      totalBiaya: acara.totalBiaya,
      statusLunas: isLunas,
      marginWo: acara.marginWo,
      tipeMargin: acara.tipeMargin,
    );
    
    await DbHelper.instance.updateAcara(updatedAcara);
  }

  Future<void> updateMargin(int acaraId, int margin, String tipe) async {
    final acara = await DbHelper.instance.getAcaraById(acaraId);
    if (acara == null) return;

    final updatedAcara = AcaraModel(
      id: acara.id,
      klienId: acara.klienId,
      tanggalAcara: acara.tanggalAcara,
      waktuAcara: acara.waktuAcara,
      tempatAcara: acara.tempatAcara,
      masterPaketId: acara.masterPaketId,
      totalBiaya: acara.totalBiaya,
      statusLunas: acara.statusLunas,
      marginWo: margin,
      tipeMargin: tipe,
    );
    await DbHelper.instance.updateAcara(updatedAcara);
    await _recalculateAll(acaraId);
    await loadAcaraDetail(acaraId);
    await loadAcaraList();
  }

  Future<void> updateItemInAcara(AcaraDetailItemModel updatedDetail) async {
    await DbHelper.instance.updateAcaraDetailItem(updatedDetail);
    await _recalculateAll(updatedDetail.acaraId);
    await loadAcaraDetail(updatedDetail.acaraId);
    await loadAcaraList();
  }

  Future<bool> updatePaketChildItemInAcara({
    required AcaraDetailItemModel existingDetail,
    required int vendorId,
    required String newItemName,
    required int kuantitas,
    String? satuan,
    String? catatanItem,
  }) async {
    final trimmedName = newItemName.trim();
    if (trimmedName.isEmpty) {
      _showSafeSnackbar('Validasi', 'Nama item tidak boleh kosong.');
      return false;
    }
    if (kuantitas <= 0) {
      _showSafeSnackbar('Validasi', 'Kuantitas harus lebih dari 0.');
      return false;
    }

    try {
      await DbHelper.instance.updateAcaraChildItemTransaction(
        existingDetail: existingDetail,
        vendorId: vendorId,
        newItemName: trimmedName,
        kuantitas: kuantitas,
        satuan: satuan,
        catatanItem: catatanItem,
      );
      if (Get.isRegistered<ItemController>()) {
        await Get.find<ItemController>().loadItemList();
      }
      await _recalculateAll(existingDetail.acaraId);
      await loadAcaraDetail(existingDetail.acaraId);
      await loadAcaraList();
      return true;
    } on DatabaseException catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan database: $e');
      return false;
    } catch (e) {
      _showSafeSnackbar('Error', 'Terjadi kesalahan: $e');
      return false;
    }
  }

  Future<void> deleteAcara(int id) async {
    await DbHelper.instance.deleteAcara(id);
    await loadAcaraList();
  }
}
