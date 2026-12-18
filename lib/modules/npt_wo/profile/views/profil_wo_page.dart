import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/sync/widgets/sync_status_action.dart';
import 'package:npt_mobile/modules/npt_wo/profile/controllers/pengaturan_wo_controller.dart';
import 'package:npt_mobile/modules/npt_wo/profile/models/pengaturan_wo_model.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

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
  final _namaDiskonCtrl = TextEditingController();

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
      _namaDiskonCtrl.text = data.namaDiskon;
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
        namaDiskon: _namaDiskonCtrl.text.trim(),
      );
      await _controller.updateSettings(updated);
      Get.snackbar('Sukses', 'Pengaturan WO berhasil disimpan', snackPosition: SnackPosition.BOTTOM);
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
        actions: const [
          SyncStatusAction(),
          SizedBox(width: 6),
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
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF0F3D68).withOpacity(0.1),
                      child: const Icon(
                        Icons.cloud_sync_outlined,
                        color: Color(0xFF0F3D68),
                      ),
                    ),
                    title: const Text(
                      'Sinkronisasi Cloud',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F3D68),
                      ),
                    ),
                    subtitle: const Text(
                      'Kelola koneksi perangkat & sinkronisasi data antar HP',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: Color(0xFF0F3D68),
                    ),
                    onTap: () => Get.toNamed('/sinkronisasi-cloud'),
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
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _namaDiskonCtrl,
                        decoration: _inputDecoration('Nama Diskon di Invoice (Contoh: Diskon Spesial)'),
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
