import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/klien_controller.dart';
import '../controllers/vendor_controller.dart';
import '../controllers/item_controller.dart';
import '../models/klien_model.dart';
import '../models/vendor_model.dart';
import '../models/item_model.dart';

class MasterDataPage extends StatelessWidget {
  const MasterDataPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Master Data'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Klien'),
              Tab(text: 'Vendor'),
              Tab(text: 'Item'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _KlienTab(),
            _VendorTab(),
            _ItemTab(),
          ],
        ),
      ),
    );
  }
}

class _KlienTab extends StatelessWidget {
  const _KlienTab();

  @override
  Widget build(BuildContext context) {
    final KlienController controller = Get.find<KlienController>();
    return Scaffold(
      body: Obx(() {
        if (controller.klienList.isEmpty) {
          return const Center(child: Text('Belum ada data klien.'));
        }
        return ListView.builder(
          itemCount: controller.klienList.length,
          itemBuilder: (context, index) {
            final klien = controller.klienList[index];
            return ListTile(
              title: Text(klien.displayName),
              subtitle: Text(klien.kontak),
              trailing: Row(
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
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showKlienForm(context, controller),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showKlienForm(BuildContext context, KlienController controller, {KlienModel? klien}) {
    final isEdit = klien != null;
    final namaPriaCtrl = TextEditingController(text: klien?.namaPria ?? '');
    final namaWanitaCtrl = TextEditingController(text: klien?.namaWanita ?? '');
    final kontakCtrl = TextEditingController(text: klien?.kontak ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 16, left: 16, right: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(isEdit ? 'Edit Klien' : 'Tambah Klien', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: namaPriaCtrl, decoration: const InputDecoration(labelText: 'Nama Pria')),
              TextField(controller: namaWanitaCtrl, decoration: const InputDecoration(labelText: 'Nama Wanita')),
              TextField(controller: kontakCtrl, decoration: const InputDecoration(labelText: 'Kontak')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  final model = KlienModel(
                    id: klien?.id,
                    namaPria: namaPriaCtrl.text.trim(),
                    namaWanita: namaWanitaCtrl.text.trim(),
                    kontak: kontakCtrl.text.trim(),
                  );
                  if (isEdit) {
                    controller.updateKlien(model);
                  } else {
                    controller.addKlien(model);
                  }
                  Get.back();
                },
                child: const Text('Simpan'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _VendorTab extends StatelessWidget {
  const _VendorTab();

  @override
  Widget build(BuildContext context) {
    final VendorController controller = Get.find<VendorController>();
    return Scaffold(
      body: Obx(() {
        if (controller.vendorList.isEmpty) {
          return const Center(child: Text('Belum ada data vendor.'));
        }
        return ListView.builder(
          itemCount: controller.vendorList.length,
          itemBuilder: (context, index) {
            final vendor = controller.vendorList[index];
            return ListTile(
              title: Text(vendor.namaVendor),
              subtitle: Text(vendor.kategori),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _showVendorForm(context, controller, vendor: vendor),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _confirmDelete(
                      context,
                      'Hapus Vendor',
                      'Yakin menghapus ${vendor.namaVendor}?',
                      () => controller.deleteVendor(vendor.id!),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showVendorForm(context, controller),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showVendorForm(BuildContext context, VendorController controller, {VendorModel? vendor}) {
    final isEdit = vendor != null;
    final namaCtrl = TextEditingController(text: vendor?.namaVendor ?? '');
    final kategoriCtrl = TextEditingController(text: vendor?.kategori ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 16, left: 16, right: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(isEdit ? 'Edit Vendor' : 'Tambah Vendor', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Vendor')),
              TextField(controller: kategoriCtrl, decoration: const InputDecoration(labelText: 'Kategori')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  final model = VendorModel(
                    id: vendor?.id,
                    namaVendor: namaCtrl.text.trim(),
                    kategori: kategoriCtrl.text.trim(),
                  );
                  if (isEdit) {
                    controller.updateVendor(model);
                  } else {
                    controller.addVendor(model);
                  }
                  Get.back();
                },
                child: const Text('Simpan'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _ItemTab extends StatefulWidget {
  const _ItemTab();

  @override
  State<_ItemTab> createState() => _ItemTabState();
}

class _ItemTabState extends State<_ItemTab> {
  @override
  Widget build(BuildContext context) {
    final ItemController controller = Get.find<ItemController>();
    final VendorController vendorController = Get.find<VendorController>();

    return Scaffold(
      body: Obx(() {
        if (controller.itemList.isEmpty) {
          return const Center(child: Text('Belum ada data item.'));
        }
        return ListView.builder(
          itemCount: controller.itemList.length,
          itemBuilder: (context, index) {
            final item = controller.itemList[index];
            final vendor = vendorController.vendorList.firstWhereOrNull((v) => v.id == item.vendorId);
            return ListTile(
              title: Text(item.namaItem),
              subtitle: Text('Rp ${item.hargaDasar} - ${vendor?.namaVendor ?? "Vendor Tidak Diketahui"}'),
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
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showItemForm(context, controller, vendorController),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showItemForm(BuildContext context, ItemController controller, VendorController vendorController, {ItemModel? item}) {
    final isEdit = item != null;
    final namaCtrl = TextEditingController(text: item?.namaItem ?? '');
    final hargaCtrl = TextEditingController(text: item?.hargaDasar.toString() ?? '');
    int? selectedVendorId = item?.vendorId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                top: 16, left: 16, right: 16,
              ),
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
                  TextField(controller: hargaCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Dasar')),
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
                        hargaDasar: int.tryParse(hargaCtrl.text.trim()) ?? 0,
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
            );
          }
        );
      },
    );
  }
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
