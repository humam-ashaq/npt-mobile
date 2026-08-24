import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/profile/models/pengaturan_wo_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

class PengaturanWoController extends GetxController {
  var settings = Rxn<PengaturanWoModel>();

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final data = await DbHelper.instance.getPengaturanWo();
    if (data != null) {
      settings.value = PengaturanWoModel.fromMap(data);
    } else {
      settings.value = PengaturanWoModel(
        bankName: '',
        bankAccountNumber: '',
        bankAccountName: '',
        syaratKetentuan: '',
        kalimatTerimakasih: 'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
        namaDiskon: 'Diskon Spesial',
      );
    }
  }

  Future<void> updateSettings(PengaturanWoModel model) async {
    await DbHelper.instance.updatePengaturanWo(model.toMap());
    await loadSettings();
  }
}
