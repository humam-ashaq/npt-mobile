import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';

class PaketWoDetailPage extends StatefulWidget {
  const PaketWoDetailPage({Key? key}) : super(key: key);

  @override
  State<PaketWoDetailPage> createState() => _PaketWoDetailPageState();
}

class _PaketWoDetailPageState extends State<PaketWoDetailPage> {
  PaketModel? paket;
  final PaketController _controller = Get.find<PaketController>();
  final PaketVendorController _paketVendorController = Get.find<PaketVendorController>();
  final ItemController _itemController = Get.find<ItemController>();
  final VendorController _vendorController = Get.find<VendorController>();

  @override
  void initState() {
    super.initState();
    if (Get.arguments != null && Get.arguments is PaketModel) {
      paket = Get.arguments as PaketModel;
      _controller.loadPaketItems(paket!.id!);
      _controller.loadPaketVendors(paket!.id!);
    }
  }

  void _confirmRemoveItem(int detailId, String itemName, bool isVendorPaket) {
    Get.defaultDialog(
      backgroundColor: Colors.white,
      radius: 12,
      title: 'Keluarkan Item',
      titleStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
      middleText: 'Keluarkan $itemName dari paket WO ini?',
      middleTextStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
      textConfirm: 'Keluarkan',
      textCancel: 'Batal',
      cancelTextColor: Colors.grey.shade700,
      confirmTextColor: Colors.white,
      buttonColor: Colors.red.shade600,
      onConfirm: () {
        if (paket != null) {
          if (isVendorPaket) {
            _controller.removePaketVendorFromPaket(detailId, paket!.id!);
          } else {
            _controller.removeItemFromPaket(detailId, paket!.id!);
          }
        }
        Get.back();
      },
    );
  }

  void _showAddItemBottomSheet(bool isVendorPaket) {
    if (paket == null) return;
    _controller.resetBottomSheetFilters();
    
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
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 8,
          ),
          child: Column(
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
              Text(isVendorPaket ? 'Pilih Paket Vendor' : 'Pilih Item Satuan', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              
              Obx(() {
                final categories = ['Pilih Kategori', ..._vendorController.staticVendorCategories];
                return DropdownButtonFormField<String>(
                  value: categories.contains(_controller.bsSelectedCategory.value) 
                      ? _controller.bsSelectedCategory.value 
                      : 'Pilih Kategori',
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 4,
                  icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF0F3D68)),
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
                  ),
                  items: categories.map((cat) => DropdownMenuItem(
                    value: cat, 
                    child: Text(cat, style: const TextStyle(fontSize: 15, color: Colors.black87))
                  )).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      _controller.bsSelectedCategory.value = val;
                      _controller.bsSelectedVendor.value = 'Pilih Vendor';
                    }
                  },
                );
              }),
              
              const SizedBox(height: 8),
              
              Obx(() {
                final vendors = _controller.bsAvailableVendors;
                return DropdownButtonFormField<String>(
                  value: vendors.contains(_controller.bsSelectedVendor.value) 
                      ? _controller.bsSelectedVendor.value 
                      : 'Pilih Vendor',
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 4,
                  icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF0F3D68)),
                  decoration: InputDecoration(
                    labelText: 'Vendor',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
                  ),
                  items: vendors.map((v) => DropdownMenuItem(
                    value: v, 
                    child: Text(v, style: const TextStyle(fontSize: 15, color: Colors.black87))
                  )).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      _controller.bsSelectedVendor.value = val;
                    }
                  },
                );
              }),
              
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              
              Expanded(
                child: Obx(() {
                  if (_controller.bsSelectedVendor.value == 'Pilih Vendor') {
                    return const Center(child: Text('Silakan pilih Kategori dan Vendor terlebih dahulu', style: TextStyle(color: Colors.grey)));
                  }
                  
                  if (isVendorPaket) {
                    final filteredPakets = _controller.bsFilteredPaketVendors;
                    if (filteredPakets.isEmpty) return const Center(child: Text('Tidak ada paket vendor untuk vendor ini.'));
                    return ListView.builder(
                      itemCount: filteredPakets.length,
                      itemBuilder: (context, index) {
                        final pv = filteredPakets[index];
                        return ListTile(
                          title: Text(pv.namaPaketVendor, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('Harga: Rp ${ThousandSeparatorFormatter.format(pv.hargaPublish)}'),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F3D68),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              _controller.addPaketVendorToPaket(paket!.id!, pv.id!);
                              Get.back();
                            },
                            child: const Text('Tambah'),
                          ),
                        );
                      },
                    );
                  } else {
                    final filteredItems = _controller.bsFilteredItems;
                    if (filteredItems.isEmpty) return const Center(child: Text('Tidak ada item untuk vendor ini.'));
                    return ListView.builder(
                      itemCount: filteredItems.length,
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        return ListTile(
                          title: Text(item.namaItem, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('Harga: Rp ${ThousandSeparatorFormatter.format(item.hargaPublish ?? 0)}'),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F3D68),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              _controller.addItemToPaket(paket!.id!, item.id!);
                              Get.back();
                            },
                            child: const Text('Tambah'),
                          ),
                        );
                      },
                    );
                  }
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditInfoForm() {
    if (paket == null) return;
    final namaCtrl = TextEditingController(text: paket!.namaPaket);
    final hargaCtrl = TextEditingController(text: ThousandSeparatorFormatter.format(paket!.hargaPaket));
    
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
                const Text('Edit Info Paket WO', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                TextFormField(
                  controller: namaCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nama Paket WO',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: hargaCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandSeparatorFormatter()],
                  decoration: InputDecoration(
                    labelText: 'Harga Jual (Publish)',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () async {
                      String nama = namaCtrl.text.trim();
                      if (nama.isEmpty) {
                        Get.snackbar('Error', 'Nama Paket tidak boleh kosong');
                        return;
                      }
                      if (paket == null) return;
                      final model = PaketModel(
                        id: paket!.id,
                        namaPaket: nama,
                        hargaPaket: ThousandSeparatorFormatter.parse(hargaCtrl.text),
                      );
                      await _controller.updatePaket(model);
                      
                      final updatedList = await _controller.paketList;
                      setState(() {
                        paket = updatedList.firstWhere((p) => p.id == paket!.id);
                      });
                      Get.back();
                    },
                    child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Detail Paket WO', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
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
          // Header Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        paket!.namaPaket,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F3D68)),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: _showEditInfoForm,
                      tooltip: 'Edit Info Paket',
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Harga Jual (Publish)', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    Text('Rp ${ThousandSeparatorFormatter.format(paket!.hargaPaket)}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade700, fontSize: 16)),
                  ],
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text('Isi Paket (Paket Vendor & Item)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
          ),

          Expanded(
            child: Obx(() {
              final items = _controller.currentPaketItems;
              final paketVendors = _controller.currentPaketVendors;
              
              if (items.isEmpty && paketVendors.isEmpty) {
                return const Center(child: Text('Belum ada isi di dalam paket ini.'));
              }
              
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  if (paketVendors.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0, top: 8.0),
                      child: Text('Paket Vendor', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F3D68))),
                    ),
                  ...paketVendors.map((pv) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.grey.shade200)),
                      color: Colors.white,
                      child: ListTile(
                        leading: const Icon(Icons.inventory_2, color: Colors.blueGrey),
                        title: Text(pv['nama_paket_vendor'] ?? 'Unknown Paket', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('Vendor: ${pv['vendor_name']} | Jual: Rp ${ThousandSeparatorFormatter.format(pv['harga_publish'])}', style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          onPressed: () => _confirmRemoveItem(pv['detail_id'], pv['nama_paket_vendor'], true),
                        ),
                      ),
                    );
                  }),

                  if (items.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0, top: 16.0),
                      child: Text('Item Satuan', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F3D68))),
                    ),
                  ...items.map((item) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.grey.shade200)),
                      color: Colors.white,
                      child: ListTile(
                        leading: const Icon(Icons.category, color: Colors.blueGrey),
                        title: Text(item['nama_item'] ?? 'Unknown Item', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text('Vendor: ${item['vendor_name']} | Jual: Rp ${ThousandSeparatorFormatter.format(item['harga_publish'])}', style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          onPressed: () => _confirmRemoveItem(item['detail_id'], item['nama_item'], false),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 80),
                ],
              );
            }),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), offset: const Offset(0, -4), blurRadius: 8)],
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F3D68),
                  side: const BorderSide(color: Color(0xFF0F3D68)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.inventory_2, size: 18),
                label: const Text('Paket Vendor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                onPressed: () => _showAddItemBottomSheet(true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F3D68),
                  side: const BorderSide(color: Color(0xFF0F3D68)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.category, size: 18),
                label: const Text('Item Satuan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                onPressed: () => _showAddItemBottomSheet(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
