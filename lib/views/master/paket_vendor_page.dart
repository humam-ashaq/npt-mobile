import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import '../../controllers/paket_vendor_controller.dart';
import '../../controllers/vendor_controller.dart';
import '../../models/paket_vendor_model.dart';
import '../../utils/thousand_formatter.dart';
import '../../widgets/app_drawer.dart';

class PaketVendorPage extends StatelessWidget {
  const PaketVendorPage({Key? key}) : super(key: key);

  void _showPaketVendorForm(BuildContext context, PaketVendorController controller, VendorController vendorCtrl, PaketVendorModel? paket) {
    final bool isEdit = paket != null;
    final namaCtrl = TextEditingController(text: isEdit ? paket.namaPaketVendor : '');
    final hargaCollabCtrl = TextEditingController(text: isEdit ? ThousandSeparatorFormatter.format(paket.hargaCollab) : '');
    final hargaPublishCtrl = TextEditingController(text: isEdit ? ThousandSeparatorFormatter.format(paket.hargaPublish) : '');
    int? selectedVendorId = paket?.vendorId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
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
                    Text(isEdit ? 'Edit Paket Vendor' : 'Tambah Paket Vendor', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: selectedVendorId,
                      decoration: const InputDecoration(labelText: 'Vendor', border: OutlineInputBorder()),
                      items: vendorCtrl.vendorList.map((v) {
                        return DropdownMenuItem(value: v.id, child: Text(v.namaVendor));
                      }).toList(),
                      onChanged: (val) => setState(() => selectedVendorId = val),
                    ),
                    const SizedBox(height: 16),
                    TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Paket Vendor', border: OutlineInputBorder())),
                    const SizedBox(height: 16),
                    TextField(
                      controller: hargaCollabCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Beli/Modal (Internal)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: hargaPublishCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Jual/Publish (Klien)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (selectedVendorId == null) {
                          Get.snackbar('Error', 'Vendor wajib dipilih');
                          return;
                        }
                        String nama = namaCtrl.text.trim();
                        if (nama.isEmpty) {
                          Get.snackbar('Error', 'Nama Paket tidak boleh kosong');
                          return;
                        }
                        final model = PaketVendorModel(
                          id: paket?.id,
                          vendorId: selectedVendorId!,
                          namaPaketVendor: nama,
                          hargaCollab: ThousandSeparatorFormatter.parse(hargaCollabCtrl.text),
                          hargaPublish: ThousandSeparatorFormatter.parse(hargaPublishCtrl.text),
                        );
                        if (isEdit) {
                          controller.updatePaketVendor(model);
                        } else {
                          controller.addPaketVendor(model);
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
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final PaketVendorController controller = Get.find<PaketVendorController>();
    final VendorController vendorCtrl = Get.find<VendorController>();
    
    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/master-paket-vendor'),
      appBar: AppBar(
        title: const Text('Paket Vendor', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
      ),
      body: Obx(() {
        if (controller.paketVendorList.isEmpty) {
          return const Center(child: Text('Belum ada data Paket Vendor.'));
        }
        
        final grouped = <String, List<PaketVendorModel>>{};
        for (var p in controller.paketVendorList) {
          final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == p.vendorId);
          final vName = vendor?.namaVendor ?? 'Tanpa Vendor';
          grouped.putIfAbsent(vName, () => []).add(p);
        }
        final vendors = grouped.keys.toList()..sort();

        return ListView.builder(
          itemCount: vendors.length,
          itemBuilder: (context, index) {
            final vName = vendors[index];
            final pakets = grouped[vName]!;
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.orange.shade50,
                  child: Text(
                    'VENDOR: ${vName.toUpperCase()}', 
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)
                  ),
                ),
                ...pakets.map((paket) {
                  return ListTile(
                    title: Text(paket.namaPaketVendor),
                    subtitle: Text('Beli: Rp ${ThousandSeparatorFormatter.format(paket.hargaCollab)} | Jual: Rp ${ThousandSeparatorFormatter.format(paket.hargaPublish)}'),
                    onTap: () {
                      _showPaketVendorForm(context, controller, vendorCtrl, paket);
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showPaketVendorForm(context, controller, vendorCtrl, paket),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            Get.defaultDialog(
                              title: 'Hapus Paket Vendor',
                              middleText: 'Yakin ingin menghapus ${paket.namaPaketVendor}?',
                              textConfirm: 'Hapus',
                              textCancel: 'Batal',
                              confirmTextColor: Colors.white,
                              onConfirm: () {
                                controller.deletePaketVendor(paket.id!);
                                Get.back();
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabPaketVendor',
        onPressed: () => _showPaketVendorForm(context, controller, vendorCtrl, null),
        child: const Icon(Icons.add),
      ),
    );
  }
}
