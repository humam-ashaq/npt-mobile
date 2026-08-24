import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

class PaketWoPage extends StatefulWidget {
  const PaketWoPage({Key? key}) : super(key: key);

  @override
  State<PaketWoPage> createState() => _PaketWoPageState();
}

class _PaketWoPageState extends State<PaketWoPage> {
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
      backgroundColor: Colors.white,
      radius: 12,
      title: title,
      titleStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
      middleText: content,
      middleTextStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
      textConfirm: 'Hapus',
      textCancel: 'Batal',
      cancelTextColor: Colors.grey.shade700,
      confirmTextColor: Colors.white,
      buttonColor: Colors.red.shade600,
      onConfirm: () {
        onConfirm();
        Get.back();
      },
    );
  }

  void _showPaketForm(BuildContext context, PaketController controller, PaketModel? paket) {
    final bool isEdit = paket != null;
    final namaCtrl = TextEditingController(text: isEdit ? paket.namaPaket : '');
    final hargaCtrl = TextEditingController(text: isEdit ? ThousandSeparatorFormatter.format(paket.hargaPaket) : '');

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
                Text(isEdit ? 'Edit Paket WO' : 'Tambah Paket WO', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                TextFormField(controller: namaCtrl, decoration: _inputDecoration('Nama Paket WO')),
                const SizedBox(height: 12),
                TextFormField(
                  controller: hargaCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandSeparatorFormatter()],
                  decoration: _inputDecoration('Harga Jual'),
                ),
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
                      String nama = namaCtrl.text.trim();
                      if (nama.isEmpty) {
                        Get.snackbar('Error', 'Nama Paket tidak boleh kosong');
                        return;
                      }
                      final model = PaketModel(
                        id: paket?.id,
                        namaPaket: nama,
                        hargaPaket: ThousandSeparatorFormatter.parse(hargaCtrl.text),
                      );
                      if (isEdit) {
                        controller.updatePaket(model);
                      } else {
                        controller.addPaket(model);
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
    final PaketController controller = Get.find<PaketController>();
    
    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const AppDrawer(currentRoute: '/master-paket-wo'),
      appBar: AppBar(
        title: const Text('Paket WO', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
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
                controller.searchPaketWoQuery.value = value;
                controller.currentPaketWoPage.value = 1;
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Cari nama paket...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              final pakets = controller.paginatedPaketWoList;
              if (pakets.isEmpty) {
                return const Center(child: Text('Tidak ada data paket WO.'));
              }
              return ListView.builder(
                itemCount: pakets.length,
                itemBuilder: (context, index) {
                  final paket = pakets[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(paket.namaPaket, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 6),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text('Harga Jual: ', style: TextStyle(color: Colors.grey, fontSize: 14)),
                                  Text('Rp ${ThousandSeparatorFormatter.format(paket.hargaPaket)}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade700, fontSize: 14)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F3D68),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(80, 36),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              onPressed: () {
                                Get.toNamed('/paket-wo-detail', arguments: paket);
                              },
                              child: const Text('Kelola', style: TextStyle(fontSize: 12)),
                            ),
                            const SizedBox(height: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmDelete(
                                context, 
                                'Hapus Paket WO', 
                                'Yakin menghapus paket ${paket.namaPaket}?', 
                                () => controller.deletePaket(paket.id!)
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
            if (controller.paketList.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 80, bottom: 16, top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: controller.currentPaketWoPage.value > 1 ? () => controller.currentPaketWoPage.value-- : null,
                  ),
                  Text('Halaman ${controller.currentPaketWoPage.value} dari ${controller.totalPaketWoPages}'),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: controller.currentPaketWoPage.value < controller.totalPaketWoPages ? () => controller.currentPaketWoPage.value++ : null,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabPaketWo',
        backgroundColor: const Color(0xFF0F3D68),
        onPressed: () => _showPaketForm(context, controller, null),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
