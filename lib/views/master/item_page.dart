import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import '../../controllers/item_controller.dart';
import '../../controllers/vendor_controller.dart';
import '../../models/item_model.dart';
import '../../utils/thousand_formatter.dart';
import '../../widgets/app_drawer.dart';

class ItemPage extends StatefulWidget {
  const ItemPage({Key? key}) : super(key: key);

  @override
  State<ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends State<ItemPage> {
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

  void _showItemForm(BuildContext context, ItemController controller, VendorController vendorController, {ItemModel? item}) {
    final isEdit = item != null;
    final namaCtrl = TextEditingController(text: item?.namaItem ?? '');
    final hargaCollabCtrl = TextEditingController(text: item != null ? ThousandSeparatorFormatter.format(item.hargaCollab ?? 0) : '');
    final hargaPublishCtrl = TextEditingController(text: item != null ? ThousandSeparatorFormatter.format(item.hargaPublish ?? 0) : '');
    int? selectedVendorId = item?.vendorId;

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
                    Text(isEdit ? 'Edit Item' : 'Tambah Item', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: selectedVendorId,
                      decoration: const InputDecoration(labelText: 'Vendor'),
                      items: vendorController.vendorList.map((v) {
                        return DropdownMenuItem(value: v.id, child: Text(v.namaVendor));
                      }).toList(),
                      onChanged: (val) => setState(() => selectedVendorId = val),
                    ),
                    TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Item')),
                    TextField(
                      controller: hargaCollabCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Beli / Modal (Internal)'),
                    ),
                    TextField(
                      controller: hargaPublishCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Jual / Publish (Klien)'),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (selectedVendorId == null) {
                          Get.snackbar('Error', 'Vendor wajib dipilih');
                          return;
                        }
                        final model = ItemModel(
                          id: item?.id,
                          vendorId: selectedVendorId!,
                          namaItem: namaCtrl.text.trim(),
                          hargaDasar: ThousandSeparatorFormatter.parse(hargaCollabCtrl.text),
                          hargaCollab: ThousandSeparatorFormatter.parse(hargaCollabCtrl.text),
                          hargaPublish: ThousandSeparatorFormatter.parse(hargaPublishCtrl.text),
                        );
                        if (isEdit) {
                          controller.updateItem(model);
                        } else {
                          controller.addItem(model);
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
    final ItemController controller = Get.find<ItemController>();
    final VendorController vendorController = Get.find<VendorController>();

    return Scaffold(
      drawer: const AppDrawer(currentRoute: '/master-item'),
      appBar: AppBar(
        title: const Text('Data Item', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
      ),
      body: Obx(() {
        if (controller.itemList.isEmpty) {
          return const Center(child: Text('Belum ada data item.'));
        }
        final grouped = controller.groupedItems;
        final categories = grouped.keys.toList();
        categories.sort();

        return ListView.builder(
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final kategori = categories[index];
            final items = grouped[kategori]!;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.blue.shade50,
                  child: Text(
                    'KATEGORI: ${kategori.toUpperCase()}', 
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)
                  ),
                ),
                ...items.map((item) {
                  final vendor = vendorController.vendorList.firstWhereOrNull((v) => v.id == item.vendorId);
                  return ListTile(
                    title: Text(item.namaItem),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Collab: Rp ${item.hargaCollab} | Publish: Rp ${item.hargaPublish}'),
                        Text(vendor?.namaVendor ?? "Vendor Tidak Diketahui",
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showItemForm(context, controller, vendorController, item: item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _confirmDelete(
                            context,
                            'Hapus Item',
                            'Yakin menghapus ${item.namaItem}?',
                            () => controller.deleteItem(item.id!),
                          ),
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
        onPressed: () => _showItemForm(context, controller, vendorController),
        child: const Icon(Icons.add),
      ),
    );
  }
}
