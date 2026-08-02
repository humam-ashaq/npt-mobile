import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import '../../controllers/paket_controller.dart';
import '../../models/paket_model.dart';
import '../../utils/thousand_formatter.dart';
import '../../widgets/app_drawer.dart';

class PaketWoPage extends StatelessWidget {
  const PaketWoPage({Key? key}) : super(key: key);

  void _showPaketForm(BuildContext context, PaketController controller, PaketModel? paket) {
    final bool isEdit = paket != null;
    final namaCtrl = TextEditingController(text: isEdit ? paket.namaPaket : '');
    final hargaCtrl = TextEditingController(text: isEdit ? ThousandSeparatorFormatter.format(paket.hargaPaket) : '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return AnimatedPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            top: 16, left: 16, right: 16,
          ),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(isEdit ? 'Edit Paket' : 'Tambah Paket Baru', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Paket', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                TextField(
                  controller: hargaCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandSeparatorFormatter()],
                  decoration: const InputDecoration(labelText: 'Harga Label (Rp)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    String nama = namaCtrl.text.trim();
                    int harga = ThousandSeparatorFormatter.parse(hargaCtrl.text);
                    if (nama.isEmpty) {
                      Get.snackbar('Error', 'Nama Paket tidak boleh kosong');
                      return;
                    }
                    final model = PaketModel(
                      id: paket?.id,
                      namaPaket: nama,
                      hargaPaket: harga,
                    );
                    if (isEdit) {
                      controller.updatePaket(model);
                    } else {
                      controller.addPaket(model);
                    }
                    Get.back();
                  },
                  child: const Text('Simpan'),
                ),
                const SizedBox(height: 16),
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
      body: Obx(() {
        if (controller.paketList.isEmpty) {
          return const Center(child: Text('Belum ada data Paket.'));
        }
        return ListView.builder(
          itemCount: controller.paketList.length,
          itemBuilder: (context, index) {
            final paket = controller.paketList[index];
            return ListTile(
              title: Text(paket.namaPaket),
              subtitle: Text('Rp ${paket.hargaPaket}'),
              onTap: () {
                Get.toNamed('/paket-detail', arguments: paket.id);
              },
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _showPaketForm(context, controller, paket),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      Get.defaultDialog(
                        title: 'Hapus Paket',
                        middleText: 'Yakin ingin menghapus ${paket.namaPaket}?',
                        textConfirm: 'Hapus',
                        textCancel: 'Batal',
                        confirmTextColor: Colors.white,
                        onConfirm: () {
                          controller.deletePaket(paket.id!);
                          Get.back();
                        },
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabPaket',
        onPressed: () => _showPaketForm(context, controller, null),
        child: const Icon(Icons.add),
      ),
    );
  }
}
