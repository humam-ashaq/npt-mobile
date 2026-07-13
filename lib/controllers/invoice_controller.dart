import 'package:get/get.dart';
import '../models/invoice_model.dart';
import '../models/paket_model.dart';
import '../database/db_helper.dart';

class InvoiceController extends GetxController {
  var invoiceList = <InvoiceModel>[].obs;
  var paketList = <PaketModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadPaketList();
    loadInvoiceList();
  }

  Future<void> loadPaketList() async {
    final list = await DbHelper.instance.getPaketList();
    paketList.value = list;
  }

  Future<void> loadInvoiceList() async {
    final list = await DbHelper.instance.getInvoiceList();
    invoiceList.value = list;
  }

  Future<void> createInvoice({
    required String namaPengantin,
    required DateTime tanggalAcara,
    required int paketId,
    required int totalBiaya,
    required int nominalDp,
  }) async {
    int sisaTagihan = totalBiaya - nominalDp;
    String statusPembayaran = sisaTagihan <= 0 ? 'lunas' : 'belum_lunas';

    final invoice = InvoiceModel(
      namaPengantin: namaPengantin,
      tanggalAcara: tanggalAcara,
      paketId: paketId,
      totalBiaya: totalBiaya,
      nominalDp: nominalDp,
      sisaTagihan: sisaTagihan,
      statusPembayaran: statusPembayaran,
    );

    await DbHelper.instance.insertInvoice(invoice);
    await loadInvoiceList();
  }

  Future<void> updateInvoice({
    required int id,
    required String namaPengantin,
    required DateTime tanggalAcara,
    required int paketId,
    required int totalBiaya,
    required int nominalDp,
  }) async {
    int sisaTagihan = totalBiaya - nominalDp;
    String statusPembayaran = sisaTagihan <= 0 ? 'lunas' : 'belum_lunas';

    final invoice = InvoiceModel(
      id: id,
      namaPengantin: namaPengantin,
      tanggalAcara: tanggalAcara,
      paketId: paketId,
      totalBiaya: totalBiaya,
      nominalDp: nominalDp,
      sisaTagihan: sisaTagihan,
      statusPembayaran: statusPembayaran,
    );

    await DbHelper.instance.updateInvoice(invoice);
    await loadInvoiceList();
  }

  Future<void> deleteInvoice(int id) async {
    await DbHelper.instance.deleteInvoice(id);
    await loadInvoiceList();
  }

  PaketModel? getPaketById(int id) {
    return paketList.firstWhereOrNull((paket) => paket.id == id);
  }
}
