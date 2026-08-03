import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/pengaturan_wo_controller.dart';
import '../../models/pengaturan_wo_model.dart';
import '../../widgets/app_drawer.dart';
import '../../database/db_helper.dart';
import '../../controllers/klien_controller.dart';
import '../../controllers/vendor_controller.dart';
import '../../controllers/item_controller.dart';
import '../../controllers/acara_controller.dart';

class ProfilWoPage extends StatefulWidget {
  const ProfilWoPage({Key? key}) : super(key: key);

  @override
  State<ProfilWoPage> createState() => _ProfilWoPageState();
}

class _ProfilWoPageState extends State<ProfilWoPage> {
  final _formKey = GlobalKey<FormState>();
  final _bankNameCtrl = TextEditingController();
  final _bankAccountNumCtrl = TextEditingController();
  final _bankAccountNameCtrl = TextEditingController();
  final _syaratKetentuanCtrl = TextEditingController();
  final _kalimatTerimakasihCtrl = TextEditingController();

  final PengaturanWoController _controller = Get.find<PengaturanWoController>();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final data = _controller.settings.value;
    if (data != null) {
      _bankNameCtrl.text = data.bankName;
      _bankAccountNumCtrl.text = data.bankAccountNumber;
      _bankAccountNameCtrl.text = data.bankAccountName;
      _syaratKetentuanCtrl.text = data.syaratKetentuan;
      _kalimatTerimakasihCtrl.text = data.kalimatTerimakasih;
    }
  }

  void _saveData() async {
    if (_formKey.currentState!.validate()) {
      final updated = PengaturanWoModel(
        id: 1,
        bankName: _bankNameCtrl.text.trim(),
        bankAccountNumber: _bankAccountNumCtrl.text.trim(),
        bankAccountName: _bankAccountNameCtrl.text.trim(),
        syaratKetentuan: _syaratKetentuanCtrl.text.trim(),
        kalimatTerimakasih: _kalimatTerimakasihCtrl.text.trim(),
      );
      await _controller.updateSettings(updated);
      Get.snackbar('Sukses', 'Pengaturan WO berhasil disimpan', snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _seedDummyData(BuildContext context) async {
    final confirm = await Get.defaultDialog<bool>(
      title: 'Konfirmasi',
      middleText: 'Ini akan menambahkan data dummy ke database. Lanjutkan?',
      textConfirm: 'Ya',
      textCancel: 'Batal',
      confirmTextColor: Colors.white,
      onConfirm: () => Get.back(result: true),
      onCancel: () => Get.back(result: false),
    );

    if (confirm != true) return;

    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      await DbHelper.instance.seedDummyData();
      
      Get.find<KlienController>().loadKlienList();
      Get.find<VendorController>().loadVendorList();
      Get.find<ItemController>().loadItemList();
      Get.find<AcaraController>().loadAcaraList();
      Get.find<PengaturanWoController>().loadSettings();
      
      Get.back(); // Close loading
      Get.snackbar('Berhasil', '✅ Data dummy berhasil ditambahkan!', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.back(); // Close loading
      Get.snackbar('Gagal', 'Terjadi kesalahan: $e', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const AppDrawer(currentRoute: '/master-profil-wo'),
      appBar: AppBar(
        title: const Text('Profil WO', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report, color: Color(0xFF0F3D68)),
            tooltip: 'Generate Dummy Data',
            onPressed: () => _seedDummyData(context),
          ),
        ],
      ),
      body: Obx(() {
        if (_controller.settings.value == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Informasi Rekening', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F3D68))),
                      const Divider(height: 24),
                      TextFormField(
                        controller: _bankNameCtrl,
                        decoration: _inputDecoration('Nama Bank (contoh: Bank BCA)'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _bankAccountNumCtrl,
                        decoration: _inputDecoration('No. Rekening'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _bankAccountNameCtrl,
                        decoration: _inputDecoration('Atas Nama'),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),
                
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pengaturan Dokumen (PDF)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F3D68))),
                      const Divider(height: 24),
                      TextFormField(
                        controller: _syaratKetentuanCtrl,
                        decoration: _inputDecoration('Syarat & Ketentuan'),
                        maxLines: 4,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _kalimatTerimakasihCtrl,
                        decoration: _inputDecoration('Kalimat Terimakasih'),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3D68),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Simpan Pengaturan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      }),
    );
  }
}
