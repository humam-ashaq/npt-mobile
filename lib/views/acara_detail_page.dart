import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';
import '../controllers/acara_controller.dart';
import '../controllers/item_controller.dart';
import '../controllers/vendor_controller.dart';
import '../utils/date_formatter.dart';
import '../controllers/klien_controller.dart';
import '../controllers/paket_controller.dart';
import '../utils/pdf_generator.dart';

class AcaraDetailPage extends StatefulWidget {
  const AcaraDetailPage({Key? key}) : super(key: key);

  @override
  State<AcaraDetailPage> createState() => _AcaraDetailPageState();
}

class _AcaraDetailPageState extends State<AcaraDetailPage> {
  final AcaraController controller = Get.find<AcaraController>();
  late int acaraId;

  @override
  void initState() {
    super.initState();
    acaraId = Get.arguments as int;
    controller.loadAcaraDetail(acaraId);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Acara'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Item Layanan'),
              Tab(text: 'Termin Pembayaran'),
              Tab(text: 'Aksi Cepat'),
            ],
          ),
        ),
        body: Obx(() {
          if (controller.currentAcara.value == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final acara = controller.currentAcara.value!;
          return Column(
            children: [
              // Header Info
              Container(
                padding: const EdgeInsets.all(16.0),
                color: Theme.of(context).colorScheme.primaryContainer,
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Acara ID: #${acara.id}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('Tanggal: ${DateFormatter.format(acara.tanggalAcara)}'),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Biaya: Rp ${acara.totalBiaya}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: acara.isLunas ? Colors.green.shade100 : Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            acara.isLunas ? 'LUNAS' : 'BELUM LUNAS',
                            style: TextStyle(
                              color: acara.isLunas ? Colors.green.shade800 : Colors.orange.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildItemTab(),
                    _buildTerminTab(acara.totalBiaya),
                    _buildActionTab(),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildItemTab() {
    final ItemController itemCtrl = Get.find<ItemController>();
    final VendorController vendorCtrl = Get.find<VendorController>();
    
    return Stack(
      children: [
        Obx(() {
          if (controller.currentDetailItems.isEmpty) {
            return const Center(child: Text('Belum ada item ditambahkan.'));
          }

          // In-memory grouping by category
          final groupedDetails = <String, List<dynamic>>{};
          for (var detail in controller.currentDetailItems) {
            final itemMaster = itemCtrl.itemList.firstWhereOrNull((i) => i.id == detail.itemId);
            final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == itemMaster?.vendorId);
            final kategori = vendor?.kategori ?? 'Lainnya';
            groupedDetails.putIfAbsent(kategori, () => []).add(detail);
          }

          final categories = groupedDetails.keys.toList();
          categories.sort();

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final kategori = categories[index];
              final details = groupedDetails[kategori]!;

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
                  ...details.map((detail) {
                    final itemMaster = itemCtrl.itemList.firstWhereOrNull((i) => i.id == detail.itemId);
                    final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == itemMaster?.vendorId);
                    
                    return ListTile(
                      title: Text(itemMaster?.namaItem ?? 'Item Tidak Ditemukan'),
                      subtitle: Text('Vendor: ${vendor?.namaVendor ?? "-"} | Harga Deal: Rp ${detail.hargaDeal}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          Get.defaultDialog(
                            title: 'Hapus Item',
                            middleText: 'Hapus item ini dari daftar acara?',
                            textConfirm: 'Hapus',
                            textCancel: 'Batal',
                            confirmTextColor: Colors.white,
                            onConfirm: () {
                              controller.removeItemFromAcara(detail.id!, acaraId);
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
        Positioned(
          bottom: 16,
          right: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.extended(
                heroTag: 'fabPaket',
                onPressed: () => _showPaketPicker(context),
                icon: const Icon(Icons.inventory),
                label: const Text('Pilih dari Paket'),
              ),
              const SizedBox(height: 16),
              FloatingActionButton(
                heroTag: 'fabItem',
                onPressed: () => _showAddItemForm(context),
                child: const Icon(Icons.add),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddItemForm(BuildContext context) {
    final ItemController itemCtrl = Get.find<ItemController>();
    final VendorController vendorCtrl = Get.find<VendorController>();

    String? selectedKategori;
    int? selectedVendorId;
    int? selectedItemId;
    final hargaCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            
            final availableCategories = vendorCtrl.groupedVendors.keys.toList()..sort();
            
            final availableVendors = selectedKategori != null 
                ? vendorCtrl.groupedVendors[selectedKategori] ?? [] 
                : [];
                
            final availableItems = selectedVendorId != null
                ? itemCtrl.itemList.where((i) => i.vendorId == selectedVendorId).toList()
                : [];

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
                    const Text('Tambah Item Layanan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    
                    // Tier 1: Kategori
                    DropdownButtonFormField<String>(
                      value: selectedKategori,
                      decoration: const InputDecoration(labelText: '1. Pilih Kategori', border: OutlineInputBorder()),
                      items: availableCategories.map((cat) {
                        return DropdownMenuItem<String>(value: cat, child: Text(cat));
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedKategori = val;
                          selectedVendorId = null;
                          selectedItemId = null;
                          hargaCtrl.text = '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Tier 2: Vendor
                    DropdownButtonFormField<int>(
                      value: selectedVendorId,
                      decoration: const InputDecoration(labelText: '2. Pilih Vendor', border: OutlineInputBorder()),
                      items: availableVendors.map((v) {
                        return DropdownMenuItem<int>(value: v.id, child: Text(v.namaVendor));
                      }).toList(),
                      onChanged: selectedKategori == null ? null : (val) {
                        setState(() {
                          selectedVendorId = val;
                          selectedItemId = null;
                          hargaCtrl.text = '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Tier 3: Item
                    DropdownButtonFormField<int>(
                      value: selectedItemId,
                      decoration: const InputDecoration(labelText: '3. Pilih Item', border: OutlineInputBorder()),
                      items: availableItems.map((i) {
                        return DropdownMenuItem<int>(value: i.id, child: Text(i.namaItem));
                      }).toList(),
                      onChanged: selectedVendorId == null ? null : (val) {
                        setState(() {
                          selectedItemId = val;
                          final item = itemCtrl.itemList.firstWhereOrNull((i) => i.id == val);
                          if (item != null) {
                            hargaCtrl.text = item.hargaDasar.toString();
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextField(controller: hargaCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Deal', border: OutlineInputBorder())),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: selectedItemId == null ? null : () {
                        int hargaDeal = int.tryParse(hargaCtrl.text.trim()) ?? 0;
                        controller.addItemToAcara(acaraId, selectedItemId!, hargaDeal);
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

  void _showPaketPicker(BuildContext context) {
    final paketCtrl = Get.find<PaketController>();
    if (paketCtrl.paketList.isEmpty) {
      Get.snackbar('Info', 'Belum ada data Paket di Master Data.');
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text('Pilih Paket Master', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: paketCtrl.paketList.length,
                  itemBuilder: (context, index) {
                    final paket = paketCtrl.paketList[index];
                    return ListTile(
                      title: Text(paket.namaPaket),
                      subtitle: Text('Rp \${paket.hargaPaket}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Get.back();
                        Get.defaultDialog(
                          title: 'Terapkan Paket?',
                          middleText: 'Semua item dari \${paket.namaPaket} akan ditambahkan ke acara ini.',
                          textConfirm: 'Terapkan',
                          textCancel: 'Batal',
                          confirmTextColor: Colors.white,
                          onConfirm: () {
                            controller.explodePackageIntoAcara(acaraId, paket.id!);
                            Get.back();
                          },
                        );
                      },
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

  Widget _buildTerminTab(int totalBiaya) {
    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Obx(() {
                int sisa = totalBiaya - controller.totalDibayar.value;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Dibayar: Rp ${controller.totalDibayar.value}'),
                    Text('Sisa: Rp ${sisa > 0 ? sisa : 0}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                );
              }),
            ),
            const Divider(height: 1),
            Expanded(
              child: Obx(() {
                if (controller.currentTerminList.isEmpty) {
                  return const Center(child: Text('Belum ada riwayat pembayaran.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: controller.currentTerminList.length,
                  itemBuilder: (context, index) {
                    final termin = controller.currentTerminList[index];
                    return ListTile(
                      title: Text(termin.keterangan),
                      subtitle: Text(termin.tanggalBayar.toLocal().toString().split(' ')[0]),
                      trailing: Text('+ Rp ${termin.nominal}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      onLongPress: () {
                        Get.defaultDialog(
                          title: 'Hapus Termin',
                          middleText: 'Hapus pembayaran ini?',
                          textConfirm: 'Hapus',
                          textCancel: 'Batal',
                          confirmTextColor: Colors.white,
                          onConfirm: () {
                            controller.removeTermin(termin.id!, acaraId);
                            Get.back();
                          },
                        );
                      },
                    );
                  },
                );
              }),
            ),
          ],
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton(
            heroTag: 'fabTermin',
            onPressed: () => _showAddTerminForm(context, totalBiaya),
            child: const Icon(Icons.payment),
          ),
        ),
      ],
    );
  }

  void _showAddTerminForm(BuildContext context, int totalBiaya) {
    final nominalCtrl = TextEditingController();
    final ketCtrl = TextEditingController();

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
                const Text('Tambah Pembayaran', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(controller: nominalCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                TextField(controller: ketCtrl, decoration: const InputDecoration(labelText: 'Keterangan (misal: DP, Pelunasan)', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    int nominal = int.tryParse(nominalCtrl.text.trim()) ?? 0;
                    if (nominal <= 0) {
                      Get.snackbar('Error', 'Nominal tidak valid');
                      return;
                    }
                    
                    int sisa = totalBiaya - controller.totalDibayar.value;
                    if (nominal > sisa) {
                      Get.defaultDialog(
                        title: 'Peringatan',
                        middleText: 'Nominal melebihi sisa tagihan. Lanjutkan?',
                        textConfirm: 'Ya, Lanjutkan',
                        textCancel: 'Batal',
                        confirmTextColor: Colors.white,
                        onConfirm: () {
                          controller.addTermin(acaraId, nominal, ketCtrl.text.trim());
                          Get.back(); // close dialog
                          Get.back(); // close bottom sheet
                        },
                      );
                    } else {
                      controller.addTermin(acaraId, nominal, ketCtrl.text.trim());
                      Get.back();
                    }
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

  Widget _buildActionTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
            label: const Text('Cetak Invoice / PDF'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
            onPressed: () async {
              final acara = controller.currentAcara.value!;
              final klien = Get.find<KlienController>().klienList.firstWhereOrNull((k) => k.id == acara.klienId);
              if (klien == null) return;
              
              final itemCtrl = Get.find<ItemController>();
              final details = controller.currentDetailItems.toList();
              
              final pdfBytes = await PdfGenerator.generateInvoiceV2(
                acara, 
                klien, 
                details, 
                controller.currentTerminList.toList(),
                itemCtrl.itemList.toList(),
              );
              await Printing.layoutPdf(
                onLayout: (format) => pdfBytes,
                name: 'Invoice_WO_${klien.namaPria}_${acara.id}',
              );
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.menu_book, color: Colors.blue),
            label: const Text('Buku Tamu'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
            onPressed: () {
              Get.toNamed('/buku-tamu', arguments: acaraId);
            },
          ),
        ],
      ),
    );
  }
}
