import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import '../../controllers/paket_vendor_controller.dart';
import '../../controllers/vendor_controller.dart';
import '../../controllers/item_controller.dart';
import '../../models/paket_vendor_model.dart';
import '../../models/item_model.dart';
import '../../utils/thousand_formatter.dart';

class PaketVendorDetailPage extends StatefulWidget {
  const PaketVendorDetailPage({Key? key}) : super(key: key);

  @override
  State<PaketVendorDetailPage> createState() => _PaketVendorDetailPageState();
}

class _PaketVendorDetailPageState extends State<PaketVendorDetailPage> {
  PaketVendorModel? paket;
  final PaketVendorController _controller = Get.find<PaketVendorController>();
  final ItemController _itemController = Get.find<ItemController>();
  final VendorController _vendorController = Get.find<VendorController>();

  @override
  void initState() {
    super.initState();
    if (Get.arguments != null && Get.arguments is PaketVendorModel) {
      paket = Get.arguments as PaketVendorModel;
      _controller.loadPaketVendorItems(paket!.id!);
    }
  }

  void _confirmRemoveItem(int detailId, String itemName) {
    Get.defaultDialog(
      backgroundColor: Colors.white,
      radius: 12,
      title: 'Hapus Item',
      titleStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      middleText: 'Keluarkan $itemName dari paket ini?',
      middleTextStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
      textConfirm: 'Keluarkan',
      textCancel: 'Batal',
      cancelTextColor: Colors.grey.shade700,
      confirmTextColor: Colors.white,
      buttonColor: Colors.red.shade600,
      onConfirm: () {
        if (paket != null) {
          _controller.removeItemFromPaketVendor(detailId, paket!.id!);
        }
        Get.back();
      },
    );
  }

  void _showAddItemBottomSheet() {
    if (paket == null) return;

    // Filter items that belong to the same vendor
    final availableItems = _itemController.itemList
        .where((item) => item.vendorId == paket!.vendorId)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const Text(
                'Pilih Item untuk Ditambahkan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: availableItems.isEmpty
                    ? const Center(
                        child: Text('Tidak ada item untuk vendor ini.'),
                      )
                    : ListView.builder(
                        itemCount: availableItems.length,
                        itemBuilder: (context, index) {
                          final item = availableItems[index];
                          return ListTile(
                            title: Text(
                              item.namaItem,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Harga: Rp ${ThousandSeparatorFormatter.format(item.hargaPublish ?? 0)}',
                            ),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F3D68),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () {
                                if (paket != null) {
                                  _controller.addItemToPaketVendor(
                                    paket!.id!,
                                    item.id!,
                                  );
                                }
                                Get.back();
                              },
                              child: const Text('Tambah'),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditInfoForm() {
    if (paket == null) return;
    final namaCtrl = TextEditingController(text: paket!.namaPaketVendor);
    final hargaCollabCtrl = TextEditingController(
      text: ThousandSeparatorFormatter.format(paket!.hargaCollab),
    );
    final hargaPublishCtrl = TextEditingController(
      text: ThousandSeparatorFormatter.format(paket!.hargaPublish),
    );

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
                const Text(
                  'Edit Info Paket',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: namaCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nama Paket Vendor',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0F3D68)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: hargaCollabCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandSeparatorFormatter()],
                  decoration: InputDecoration(
                    labelText: 'Harga Beli / Modal (Internal)',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0F3D68)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: hargaPublishCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandSeparatorFormatter()],
                  decoration: InputDecoration(
                    labelText: 'Harga Jual / Publish (Klien)',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0F3D68)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3D68),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () async {
                      String nama = namaCtrl.text.trim();
                      if (nama.isEmpty) {
                        Get.snackbar('Error', 'Nama Paket tidak boleh kosong');
                        return;
                      }
                      if (paket == null) return;
                      final model = PaketVendorModel(
                        id: paket!.id,
                        vendorId: paket!.vendorId,
                        namaPaketVendor: nama,
                        hargaCollab: ThousandSeparatorFormatter.parse(
                          hargaCollabCtrl.text,
                        ),
                        hargaPublish: ThousandSeparatorFormatter.parse(
                          hargaPublishCtrl.text,
                        ),
                      );
                      await _controller.updatePaketVendor(model);

                      // Refresh the local variable so UI reflects the new name/price immediately
                      final updatedList = await _controller.paketVendorList;
                      setState(() {
                        paket = updatedList.firstWhere(
                          (p) => p.id == paket!.id,
                        );
                      });
                      Get.back();
                    },
                    child: const Text(
                      'Simpan Perubahan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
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
    if (paket == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: const Center(child: Text('Data paket tidak ditemukan')),
      );
    }

    final vendor = _vendorController.vendorList.firstWhereOrNull(
      (v) => v.id == paket!.vendorId,
    );
    final vendorName = vendor?.namaVendor ?? 'Vendor Tidak Diketahui';

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Detail Paket Vendor',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Package Info Card
          Container(
            margin: const EdgeInsets.all(16),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        paket!.namaPaketVendor,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F3D68),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: _showEditInfoForm,
                      tooltip: 'Edit Info Paket',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.store, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      vendorName,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Harga Beli (Modal)',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          'Rp ${ThousandSeparatorFormatter.format(paket!.hargaCollab)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Harga Jual (Publish)',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          'Rp ${ThousandSeparatorFormatter.format(paket!.hargaPublish)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // List Header
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Daftar Item dalam Paket',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ),

          // List of Items
          Expanded(
            child: Obx(() {
              final items = _controller.currentPaketVendorItems;
              if (items.isEmpty) {
                return const Center(
                  child: Text('Belum ada item di dalam paket ini.'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    color: Colors.white,
                    child: ListTile(
                      title: Text(
                        item['nama_item'] ?? 'Unknown Item',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Beli: Rp ${ThousandSeparatorFormatter.format(item['harga_collab'])} | Jual: Rp ${ThousandSeparatorFormatter.format(item['harga_publish'])}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _confirmRemoveItem(
                          item['detail_id'],
                          item['nama_item'],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              offset: const Offset(0, -4),
              blurRadius: 8,
            ),
          ],
        ),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F3D68),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text(
            'Tambah Item ke Paket',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          onPressed: _showAddItemBottomSheet,
        ),
      ),
    );
  }
}
