import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/klien_model.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

class KlienPage extends StatelessWidget {
  const KlienPage({Key? key}) : super(key: key);

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
    );
  }

  void _confirmDelete(BuildContext context, String title, String content, VoidCallback onConfirm) {
    Get.defaultDialog(
      title: title,
      middleText: content,
      textConfirm: 'Hapus',
      textCancel: 'Batal',
      confirmTextColor: Colors.white,
      onConfirm: () {
        onConfirm();
        Get.back();
      },
    );
  }

  void _showKlienForm(BuildContext context, KlienController controller, {KlienModel? klien}) {
    final isEdit = klien != null;
    final namaPriaCtrl = TextEditingController(text: klien?.namaPria ?? '');
    final namaWanitaCtrl = TextEditingController(text: klien?.namaWanita ?? '');
    final kontakCtrl = TextEditingController(text: klien?.kontak ?? '');
    final alamatCtrl = TextEditingController(text: klien?.alamat ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 8,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 4, bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Text(isEdit ? 'Edit Klien' : 'Tambah Klien', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                TextFormField(controller: namaPriaCtrl, decoration: _inputDecoration('Nama Pria (CPP)')),
                const SizedBox(height: 12),
                TextFormField(controller: namaWanitaCtrl, decoration: _inputDecoration('Nama Wanita (CPW)')),
                const SizedBox(height: 12),
                TextFormField(controller: kontakCtrl, keyboardType: TextInputType.phone, decoration: _inputDecoration('No. Telp / WhatsApp')),
                const SizedBox(height: 12),
                TextFormField(controller: alamatCtrl, decoration: _inputDecoration('Alamat (Opsional)')),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3D68),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      String pria = namaPriaCtrl.text.trim();
                      String wanita = namaWanitaCtrl.text.trim();
                      if (pria.isEmpty && wanita.isEmpty) {
                        Get.snackbar('Error', 'Minimal isi salah satu nama (CPP atau CPW)');
                        return;
                      }
                      final model = KlienModel(
                        id: klien?.id,
                        namaPria: pria,
                        namaWanita: wanita,
                        kontak: kontakCtrl.text.trim(),
                        alamat: alamatCtrl.text.trim().isEmpty ? null : alamatCtrl.text.trim(),
                      );
                      if (isEdit) {
                        controller.updateKlien(model);
                      } else {
                        controller.addKlien(model);
                      }
                      Get.back();
                    },
                    child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final KlienController controller = Get.find<KlienController>();
    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const AppDrawer(currentRoute: '/master-klien'),
      appBar: AppBar(
        title: const Text('Data Klien', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) {
                controller.searchKlienQuery.value = value;
                controller.currentKlienPage.value = 1;
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Cari nama klien atau no hp...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.paginatedKlienList.isEmpty) {
                return const Center(child: Text('Belum ada data klien.'));
              }
              return ListView.builder(
                itemCount: controller.paginatedKlienList.length,
                itemBuilder: (context, index) {
                  final klien = controller.paginatedKlienList[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(16),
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                klien.displayName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.phone, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(klien.kontak, style: const TextStyle(color: Colors.black87)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      klien.alamat?.isNotEmpty == true ? klien.alamat! : 'Alamat belum diisi',
                                      style: const TextStyle(color: Colors.black87),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showKlienForm(context, controller, klien: klien),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmDelete(
                                context,
                                'Hapus Klien',
                                'Yakin menghapus ${klien.displayName}?',
                                () => controller.deleteKlien(klien.id!),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ),
          Obx(() {
            if (controller.klienList.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 80, bottom: 16, top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: controller.currentKlienPage.value > 1
                        ? () => controller.currentKlienPage.value--
                        : null,
                  ),
                  Text('Halaman ${controller.currentKlienPage.value} dari ${controller.totalKlienPages}'),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: controller.currentKlienPage.value < controller.totalKlienPages
                        ? () => controller.currentKlienPage.value++
                        : null,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0F3D68),
        onPressed: () => _showKlienForm(context, controller),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
