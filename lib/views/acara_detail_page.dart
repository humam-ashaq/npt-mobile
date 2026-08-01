import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';
import '../controllers/acara_controller.dart';
import '../controllers/item_controller.dart';
import '../controllers/vendor_controller.dart';
import '../utils/date_formatter.dart';
import '../controllers/klien_controller.dart';
import '../controllers/paket_controller.dart';
import '../controllers/paket_vendor_controller.dart';
import '../controllers/pengaturan_wo_controller.dart';
import 'package:flutter/services.dart';
import '../utils/pdf_generator.dart';
import '../models/acara_detail_item_model.dart';
import '../utils/thousand_formatter.dart';

class AcaraDetailPage extends StatefulWidget {
  const AcaraDetailPage({Key? key}) : super(key: key);

  @override
  State<AcaraDetailPage> createState() => _AcaraDetailPageState();
}

class _AcaraDetailPageState extends State<AcaraDetailPage> {
  final AcaraController controller = Get.find<AcaraController>();
  late int acaraId;
  bool _isSummaryExpanded = false;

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
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Acara',
              onPressed: () {
                final acara = controller.currentAcara.value;
                if (acara != null) {
                  _showEditAcaraForm(context, acara);
                }
              },
            ),
          ],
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
                    if (acara.waktuAcara != null && acara.waktuAcara!.isNotEmpty)
                      Text('Waktu: ${acara.waktuAcara}'),
                    if (acara.tempatAcara != null && acara.tempatAcara!.isNotEmpty)
                      Text('Tempat: ${acara.tempatAcara}'),
                    const SizedBox(height: 8),
                    const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _isSummaryExpanded = !_isSummaryExpanded;
                                });
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '📊 Harga Deal: Rp ${ThousandSeparatorFormatter.format(controller.hargaJualDeal.value)} | ${acara.isLunas ? "LUNAS" : "BELUM LUNAS"}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: acara.isLunas ? Colors.green.shade800 : Colors.orange.shade800,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      _isSummaryExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                      color: Colors.grey.shade700,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeInOut,
                              alignment: Alignment.topCenter,
                              child: _isSummaryExpanded
                                  ? Padding(
                                      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Divider(),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Total Modal (Beli)'),
                                              Text('Rp ${ThousandSeparatorFormatter.format(controller.totalCollab.value)}'),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text('+ Margin WO (${acara.tipeMargin == 'persentase' ? '${acara.marginWo ?? 0}%' : 'Nominal'})'),
                                              Text('Rp ${ThousandSeparatorFormatter.format(acara.tipeMargin == 'persentase' ? (controller.totalCollab.value * (acara.marginWo ?? 0) ~/ 100) : (acara.marginWo ?? 0))}'),
                                            ],
                                          ),
                                          const Divider(),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('= Harga Jual Deal', style: TextStyle(fontWeight: FontWeight.bold)),
                                              Text('Rp ${ThousandSeparatorFormatter.format(controller.hargaJualDeal.value)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Total Jual (Pasaran)'),
                                              Text('Rp ${ThousandSeparatorFormatter.format(controller.totalPublish.value)}'),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Diskon Berkah NPT'),
                                              Text(
                                                'Rp ${ThousandSeparatorFormatter.format(controller.diskonBerkahNPT.value)}',
                                                style: TextStyle(
                                                  color: controller.diskonBerkahNPT.value < 0 ? Colors.red : Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const Divider(),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Status Pembayaran:'),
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
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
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
    final PaketVendorController paketVendorCtrl = Get.find<PaketVendorController>();
    
    return Stack(
      children: [
        Obx(() {
          final acara = controller.currentAcara.value;
          if (acara == null) return const SizedBox();

          Widget content;
          if (controller.currentDetailItems.isEmpty) {
            content = const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Belum ada item ditambahkan.')));
          } else {
            // In-memory grouping by category
            final groupedDetails = <String, List<dynamic>>{};
            for (var detail in controller.currentDetailItems) {
              String kategori = 'Lainnya';
              if (detail.isPaketParent) {
                final pv = paketVendorCtrl.paketVendorList.firstWhereOrNull((p) => p.id == detail.paketVendorRefId);
                final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == pv?.vendorId);
                kategori = vendor?.kategori ?? 'Lainnya';
              } else {
                final itemMaster = itemCtrl.itemList.firstWhereOrNull((i) => i.id == detail.itemId);
                final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == itemMaster?.vendorId);
                kategori = vendor?.kategori ?? 'Lainnya';
              }
              groupedDetails.putIfAbsent(kategori, () => []).add(detail);
            }

            final categories = groupedDetails.keys.toList();
            categories.sort();

            content = ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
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
                      if (detail.isPaketParent) {
                        final pv = paketVendorCtrl.paketVendorList.firstWhereOrNull((p) => p.id == detail.paketVendorRefId);
                        final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == pv?.vendorId);
                        return _InlineEditableItemTile(
                          detail: detail,
                          itemName: '[Paket] ${pv?.namaPaketVendor ?? "Unknown"}',
                          vendorName: vendor?.namaVendor ?? '-',
                          onSave: (updatedDetail) { controller.updateItemInAcara(updatedDetail); },
                          onDelete: () {
                             Get.defaultDialog(
                              title: 'Hapus Paket Vendor',
                              middleText: 'Hapus paket ini beserta isinya dari acara?',
                              textConfirm: 'Hapus',
                              textCancel: 'Batal',
                              confirmTextColor: Colors.white,
                              onConfirm: () {
                                controller.removePaketVendorFromAcara(acaraId, detail.paketVendorRefId!);
                                Get.back();
                              },
                            );
                          },
                        );
                      } else if (detail.paketVendorRefId != null) {
                        final itemMaster = itemCtrl.itemList.firstWhereOrNull((i) => i.id == detail.itemId);
                        return ListTile(
                          title: Text('  • ${itemMaster?.namaItem ?? "Unknown"}', style: const TextStyle(fontSize: 14)),
                          subtitle: const Text('    (Item Printilan)'),
                          trailing: IconButton(
                             icon: const Icon(Icons.delete, color: Colors.red),
                             onPressed: () {
                                controller.removeItemFromAcara(detail.id!, acaraId);
                             }
                          ),
                        );
                      } else {
                        final itemMaster = itemCtrl.itemList.firstWhereOrNull((i) => i.id == detail.itemId);
                        final vendor = vendorCtrl.vendorList.firstWhereOrNull((v) => v.id == itemMaster?.vendorId);
                        
                        return _InlineEditableItemTile(
                          detail: detail,
                          itemName: itemMaster?.namaItem ?? 'Item Tidak Ditemukan',
                          vendorName: vendor?.namaVendor ?? '-',
                          onSave: (updatedDetail) {
                            controller.updateItemInAcara(updatedDetail);
                          },
                          onDelete: () {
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
                        );
                      }
                    }).toList(),
                  ],
                );
              },
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: [
              // Margin Input Section
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.grey.shade100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pengaturan Margin WO', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            value: acara.tipeMargin,
                            decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12)),
                            items: const [
                              DropdownMenuItem(value: 'nominal', child: Text('Nominal (Rp)')),
                              DropdownMenuItem(value: 'persentase', child: Text('Persentase (%)')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                controller.updateMargin(acaraId, acara.marginWo ?? 0, val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            key: ValueKey('${acara.id}_${acara.marginWo}_${acara.tipeMargin}'),
                            initialValue: ThousandSeparatorFormatter.format(acara.marginWo ?? 0),
                            keyboardType: TextInputType.number,
                            inputFormatters: [ThousandSeparatorFormatter()],
                            decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12)),
                            onFieldSubmitted: (val) {
                              int margin = ThousandSeparatorFormatter.parse(val);
                              controller.updateMargin(acaraId, margin, acara.tipeMargin);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text('Tekan Enter/Submit pada keyboard untuk menyimpan margin.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              const Divider(height: 1),
              content,
            ],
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
                heroTag: 'fabPaketVendor',
                onPressed: () => _showPaketVendorPicker(context),
                icon: const Icon(Icons.business_center),
                label: const Text('Paket Vendor'),
                backgroundColor: Colors.orange.shade800,
                foregroundColor: Colors.white,
              ),
              const SizedBox(height: 16),
              FloatingActionButton.extended(
                heroTag: 'fabPaketWO',
                onPressed: () => _showPaketPicker(context),
                icon: const Icon(Icons.inventory),
                label: const Text('Paket WO'),
              ),
              const SizedBox(height: 16),
              FloatingActionButton.extended(
                heroTag: 'fabItem',
                onPressed: () => _showAddItemForm(context),
                icon: const Icon(Icons.add),
                label: const Text('Item Satuan'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showPaketVendorPicker(BuildContext context) {
    final paketCtrl = Get.find<PaketVendorController>();
    if (paketCtrl.paketVendorList.isEmpty) {
      Get.snackbar('Info', 'Belum ada data Paket Vendor di Master Data.');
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
                child: Text('Pilih Paket Vendor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: paketCtrl.paketVendorList.length,
                  itemBuilder: (context, index) {
                    final paket = paketCtrl.paketVendorList[index];
                    return ListTile(
                      title: Text(paket.namaPaketVendor),
                      subtitle: Text('Rp ${ThousandSeparatorFormatter.format(paket.hargaPublish)}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Get.back();
                        Get.defaultDialog(
                          title: 'Terapkan Paket Vendor?',
                          middleText: 'Semua item dari ${paket.namaPaketVendor} akan ditambahkan ke acara ini.',
                          textConfirm: 'Terapkan',
                          textCancel: 'Batal',
                          confirmTextColor: Colors.white,
                          onConfirm: () {
                            controller.addPaketVendorToAcara(acaraId, paket.id!);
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


  void _showEditAcaraForm(BuildContext context, dynamic acara) {
    final tanggalCtrl = TextEditingController(text: acara.tanggalAcara);
    final waktuCtrl = TextEditingController(text: acara.waktuAcara ?? '');
    final tempatCtrl = TextEditingController(text: acara.tempatAcara ?? '');
    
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Edit Informasi Acara', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: tanggalCtrl,
                  decoration: const InputDecoration(labelText: 'Tanggal Acara', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: waktuCtrl,
                  decoration: const InputDecoration(labelText: 'Waktu Acara (contoh: 07.00-14.00 WIB)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: tempatCtrl,
                  decoration: const InputDecoration(labelText: 'Tempat Acara', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    controller.updateAcara(
                      acara.id, 
                      acara.klienId, 
                      tanggalCtrl.text.trim(),
                      waktuAcara: waktuCtrl.text.trim().isEmpty ? null : waktuCtrl.text.trim(),
                      tempatAcara: tempatCtrl.text.trim().isEmpty ? null : tempatCtrl.text.trim(),
                      masterPaketId: acara.masterPaketId,
                    );
                    Get.back();
                  },
                  child: const Text('Simpan Perubahan'),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddItemForm(BuildContext context) {
    final ItemController itemCtrl = Get.find<ItemController>();
    final VendorController vendorCtrl = Get.find<VendorController>();

    String? selectedKategori;
    int? selectedVendorId;
    int? selectedItemId;
    final hargaCollabCtrl = TextEditingController();
    final hargaPublishCtrl = TextEditingController();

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
                          hargaCollabCtrl.text = '';
                          hargaPublishCtrl.text = '';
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
                          hargaCollabCtrl.text = '';
                          hargaPublishCtrl.text = '';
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
                            hargaCollabCtrl.text = ThousandSeparatorFormatter.format(item.hargaCollab ?? 0);
                            hargaPublishCtrl.text = ThousandSeparatorFormatter.format(item.hargaPublish ?? 0);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: hargaCollabCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Beli (Modal)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: hargaPublishCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Jual (Pasaran)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: selectedItemId == null ? null : () {
                        int hargaCollab = ThousandSeparatorFormatter.parse(hargaCollabCtrl.text);
                        int hargaPublish = ThousandSeparatorFormatter.parse(hargaPublishCtrl.text);
                        controller.addItemToAcara(acaraId, selectedItemId!, hargaCollab, hargaPublish);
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

  Future<void> _printPdf({required bool isInternal}) async {
    final acara = controller.currentAcara.value!;
    final klien = Get.find<KlienController>().klienList.firstWhereOrNull((k) => k.id == acara.klienId);
    if (klien == null) return;
    
    final itemCtrl = Get.find<ItemController>();
    final details = controller.currentDetailItems.toList();
    
    int urutanInvoice = controller.currentTerminList.length + 1;
    String autoInvoiceNo = 'INV-${acara.id.toString().padLeft(3, '0')}-${urutanInvoice.toString().padLeft(2, '0')}';

    final pdfBytes = await PdfGenerator.generateInvoiceV2(
      acara, 
      klien, 
      details, 
      controller.currentTerminList.toList(),
      itemCtrl.itemList.toList(),
      totalPublish: controller.totalPublish.value,
      hargaJualDeal: controller.hargaJualDeal.value,
      diskonBerkahNPT: controller.diskonBerkahNPT.value,
      isInternal: isInternal,
      vendors: VendorController.to.vendorList.toList(),
      paketVendors: Get.find<PaketVendorController>().paketVendorList.toList(),
      noInvoice: autoInvoiceNo,
      woSettings: Get.find<PengaturanWoController>().settings.value,
    );
    final prefix = isInternal ? 'Rekap_Internal' : 'Invoice_Klien';
    await Printing.layoutPdf(
      onLayout: (format) => pdfBytes,
      name: '${prefix}_WO_${klien.namaPria}_${acara.id}',
    );
  }

  Widget _buildActionTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            label: const Text('Cetak Invoice Klien'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () => _printPdf(isInternal: false),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.description, color: Colors.white),
            label: const Text('Cetak Rekap Internal'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade800,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () => _printPdf(isInternal: true),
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

class _InlineEditableItemTile extends StatefulWidget {
  final AcaraDetailItemModel detail;
  final String itemName;
  final String vendorName;
  final Function(AcaraDetailItemModel) onSave;
  final VoidCallback onDelete;

  const _InlineEditableItemTile({
    Key? key,
    required this.detail,
    required this.itemName,
    required this.vendorName,
    required this.onSave,
    required this.onDelete,
  }) : super(key: key);

  @override
  State<_InlineEditableItemTile> createState() => _InlineEditableItemTileState();
}

class _InlineEditableItemTileState extends State<_InlineEditableItemTile> {
  bool _isEditing = false;
  late TextEditingController _beliCtrl;
  late TextEditingController _jualCtrl;

  @override
  void initState() {
    super.initState();
    _beliCtrl = TextEditingController(text: ThousandSeparatorFormatter.format(widget.detail.hargaCollab));
    _jualCtrl = TextEditingController(text: ThousandSeparatorFormatter.format(widget.detail.hargaPublish));
  }

  @override
  void didUpdateWidget(covariant _InlineEditableItemTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      if (oldWidget.detail.hargaCollab != widget.detail.hargaCollab) {
        _beliCtrl.text = ThousandSeparatorFormatter.format(widget.detail.hargaCollab);
      }
      if (oldWidget.detail.hargaPublish != widget.detail.hargaPublish) {
        _jualCtrl.text = ThousandSeparatorFormatter.format(widget.detail.hargaPublish);
      }
    }
  }

  @override
  void dispose() {
    _beliCtrl.dispose();
    _jualCtrl.dispose();
    super.dispose();
  }

  void _save() {
    int beli = ThousandSeparatorFormatter.parse(_beliCtrl.text);
    int jual = ThousandSeparatorFormatter.parse(_jualCtrl.text);

    final updated = AcaraDetailItemModel(
      id: widget.detail.id,
      acaraId: widget.detail.acaraId,
      itemId: widget.detail.itemId,
      hargaDeal: jual, // Legacy sync
      hargaCollab: beli,
      hargaPublish: jual,
    );
    widget.onSave(updated);
    setState(() {
      _isEditing = false;
    });
  }

  void _cancel() {
    _beliCtrl.text = ThousandSeparatorFormatter.format(widget.detail.hargaCollab);
    _jualCtrl.text = ThousandSeparatorFormatter.format(widget.detail.hargaPublish);
    setState(() {
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(widget.itemName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                IconButton(
                  icon: const Icon(Icons.save, color: Colors.green),
                  onPressed: _save,
                  tooltip: 'Simpan',
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: _cancel,
                  tooltip: 'Batal',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _beliCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandSeparatorFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Harga Beli (Modal)',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _jualCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandSeparatorFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Harga Jual (Pasaran)',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Vendor: ${widget.vendorName}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const Divider(),
          ],
        ),
      );
    }
  
    String jualDisplay = widget.detail.hargaPublish == 0 
        ? 'FREE' 
        : 'Rp ${ThousandSeparatorFormatter.format(widget.detail.hargaPublish)}';
    String beliDisplay = widget.detail.hargaCollab == 0 
        ? 'FREE' 
        : 'Rp ${ThousandSeparatorFormatter.format(widget.detail.hargaCollab)}';

    return ListTile(
      title: Text(widget.itemName, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Beli: $beliDisplay | Jual: $jualDisplay'),
          Text('Vendor: ${widget.vendorName}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue),
            onPressed: () {
              setState(() {
                _isEditing = true;
              });
            },
            tooltip: 'Edit Harga Inline',
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: widget.onDelete,
            tooltip: 'Hapus Item',
          ),
        ],
      ),
    );
  }
}

