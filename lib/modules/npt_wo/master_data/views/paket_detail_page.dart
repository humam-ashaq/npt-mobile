import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';

class PaketDetailPage extends StatefulWidget {
  const PaketDetailPage({Key? key}) : super(key: key);

  @override
  State<PaketDetailPage> createState() => _PaketDetailPageState();
}

class _PaketDetailPageState extends State<PaketDetailPage> {
  final PaketController controller = Get.find<PaketController>();
  final ItemController itemCtrl = Get.find<ItemController>();
  final VendorController vendorCtrl = Get.find<VendorController>();
  late int paketId;

  @override
  void initState() {
    super.initState();
    paketId = Get.arguments as int;
    controller.loadPaketItems(paketId);
  }

  @override
  Widget build(BuildContext context) {
    final paket = controller.paketList.firstWhereOrNull((p) => p.id == paketId);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Paket')),
      body: Column(
        children: [
          if (paket != null)
            Card(
              margin: const EdgeInsets.all(16.0),
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          paket.namaPaket,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('Harga Label: Rp ${paket.hargaPaket}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Item dalam Paket (Template):',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.currentPaketItems.isEmpty) {
                return const Center(
                  child: Text('Belum ada item di paket ini.'),
                );
              }

              // In-memory grouping
              final groupedDetails = <String, List<Map<String, dynamic>>>{};
              for (var detail in controller.currentPaketItems) {
                final item = itemCtrl.itemList.firstWhereOrNull(
                  (i) => i.id == detail['item_id'],
                );
                final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                  (v) => v.id == item?.vendorId,
                );
                final kategori = vendor?.kategori ?? 'Lainnya';
                groupedDetails.putIfAbsent(kategori, () => []).add(detail);
              }

              final categories = groupedDetails.keys.toList();
              categories.sort();

              return ListView.builder(
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final kategori = categories[index];
                  final details = groupedDetails[kategori]!;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        color: Colors.blue.shade50,
                        child: Text(
                          'KATEGORI: ${kategori.toUpperCase()}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blueAccent,
                          ),
                        ),
                      ),
                      ...details.map((detail) {
                        final item = itemCtrl.itemList.firstWhereOrNull(
                          (i) => i.id == detail['item_id'],
                        );
                        final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                          (v) => v.id == item?.vendorId,
                        );

                        return ListTile(
                          title: Text(detail['nama_item']),
                          subtitle: Text(
                            'Vendor: ${vendor?.namaVendor ?? "-"} | Harga Dasar: Rp ${detail['harga_dasar']}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              Get.defaultDialog(
                                title: 'Hapus Item',
                                middleText:
                                    'Hapus ${detail['nama_item']} dari paket?',
                                textConfirm: 'Hapus',
                                textCancel: 'Batal',
                                confirmTextColor: Colors.white,
                                onConfirm: () {
                                  controller.removeItemFromPaket(
                                    detail['detail_id'],
                                    paketId,
                                  );
                                  Get.back();
                                },
                              );
                            },
                          ),
                        );
                      }).toList(),
                    ],
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddItemForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddItemForm(BuildContext context) {
    String? selectedKategori;
    int? selectedVendorId;
    int? selectedItemId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            // Derive options based on selections
            final availableCategories = vendorCtrl.groupedVendors.keys.toList()
              ..sort();

            final availableVendors = selectedKategori != null
                ? vendorCtrl.groupedVendors[selectedKategori] ?? []
                : [];

            final availableItems = selectedVendorId != null
                ? itemCtrl.itemList
                      .where((i) => i.vendorId == selectedVendorId)
                      .toList()
                : [];

            return AnimatedPadding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                top: 16,
                left: 16,
                right: 16,
              ),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Tambah Item ke Paket',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tier 1: Kategori
                    DropdownButtonFormField<String>(
                      value: selectedKategori,
                      decoration: const InputDecoration(
                        labelText: '1. Pilih Kategori',
                        border: OutlineInputBorder(),
                      ),
                      items: availableCategories.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedKategori = val;
                          selectedVendorId = null; // Reset child
                          selectedItemId = null; // Reset child
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Tier 2: Vendor
                    DropdownButtonFormField<int>(
                      value: selectedVendorId,
                      decoration: const InputDecoration(
                        labelText: '2. Pilih Vendor',
                        border: OutlineInputBorder(),
                      ),
                      items: availableVendors.map((v) {
                        return DropdownMenuItem<int>(
                          value: v.id,
                          child: Text(v.namaVendor),
                        );
                      }).toList(),
                      onChanged: selectedKategori == null
                          ? null
                          : (val) {
                              setState(() {
                                selectedVendorId = val;
                                selectedItemId = null; // Reset child
                              });
                            },
                    ),
                    const SizedBox(height: 16),

                    // Tier 3: Item
                    DropdownButtonFormField<int>(
                      value: selectedItemId,
                      decoration: const InputDecoration(
                        labelText: '3. Pilih Item',
                        border: OutlineInputBorder(),
                      ),
                      items: availableItems.map((i) {
                        return DropdownMenuItem<int>(
                          value: i.id,
                          child: Text(i.namaItem),
                        );
                      }).toList(),
                      onChanged: selectedVendorId == null
                          ? null
                          : (val) {
                              setState(() {
                                selectedItemId = val;
                              });
                            },
                    ),
                    const SizedBox(height: 16),

                    ElevatedButton(
                      onPressed: selectedItemId == null
                          ? null
                          : () {
                              controller.addItemToPaket(
                                paketId,
                                selectedItemId!,
                              );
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
      },
    );
  }
}
