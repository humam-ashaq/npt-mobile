import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';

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
                                Get.back();
                                _showAddConfigDialog(item);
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

  void _showAddConfigDialog(ItemModel item) {
    final kuantitasCtrl = TextEditingController(text: '1');
    final satuanCtrl = TextEditingController();

    final vendor = _vendorController.vendorList.firstWhereOrNull(
      (v) => v.id == paket?.vendorId,
    );
    final vendorKategori = vendor?.kategori ?? 'Lainnya';

    final panjangCtrl = TextEditingController();
    final lebarCtrl = TextEditingController();
    bool isPerMeter = false;

    void calculateLuas() {
      if (isPerMeter) {
        final p = double.tryParse(panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
        final l = double.tryParse(lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
        final area = (p * l).ceil();
        if (area > 0) kuantitasCtrl.text = area.toString();
        satuanCtrl.text = '${panjangCtrl.text}x${lebarCtrl.text}';
      }
    }

    panjangCtrl.addListener(calculateLuas);
    lebarCtrl.addListener(calculateLuas);

    String labelKuantitas = 'Kuantitas';
    String labelSatuan = 'Satuan (Pax, Unit, dll)';
    if (vendorKategori == 'Tent') {
      labelKuantitas = 'Jumlah Tenda';
      labelSatuan = 'Ukuran (Cth: 6x10)';
    } else if (vendorKategori == 'Catering') {
      labelKuantitas = 'Jumlah (Pax)';
      labelSatuan = 'Satuan (Ketik: Pax)';
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(
          'Konfigurasi ${item.namaItem}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (vendorKategori == 'Tent') ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: panjangCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          decoration: const InputDecoration(
                            labelText: 'Panjang (m)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: lebarCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          decoration: const InputDecoration(
                            labelText: 'Lebar (m)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    title: const Text('Harga Meteran (Hitung Luas)', style: TextStyle(fontSize: 14)),
                    value: isPerMeter,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setState(() {
                        isPerMeter = val ?? false;
                        if (isPerMeter) {
                          calculateLuas();
                        } else {
                          kuantitasCtrl.text = '1';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: kuantitasCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  readOnly: isPerMeter,
                  decoration: InputDecoration(
                    labelText: labelKuantitas,
                    border: const OutlineInputBorder(),
                    filled: isPerMeter,
                    fillColor: isPerMeter ? Colors.grey.shade200 : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: satuanCtrl,
                  decoration: InputDecoration(
                    labelText: labelSatuan,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3D68),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (paket != null) {
                final kuantitas = int.tryParse(kuantitasCtrl.text) ?? 1;
                if (kuantitas <= 0) {
                  Get.snackbar('Error', 'Kuantitas tidak boleh 0');
                  return;
                }
                if (vendorKategori == 'Tent' && isPerMeter) {
                  final p = double.tryParse(panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
                  final l = double.tryParse(lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
                  if (p <= 0 || l <= 0) {
                    Get.snackbar('Error', 'Panjang dan Lebar tidak boleh 0');
                    return;
                  }
                }
                final satuan = satuanCtrl.text.isEmpty ? null : satuanCtrl.text;
                _controller.addItemToPaketVendor(
                  paket!.id!,
                  item.id!,
                  kuantitas: kuantitas,
                  satuan: satuan,
                );
              }
              Get.back();
            },
            child: const Text('Simpan & Tambah'),
          ),
        ],
      ),
    );
  }

  void _showEditConfigDialog(Map<String, dynamic> item) {
    final kuantitasCtrl = TextEditingController(
      text: item['kuantitas']?.toString() ?? '1',
    );
    final satuanCtrl = TextEditingController(
      text: item['satuan']?.toString() ?? '',
    );

    final vendor = _vendorController.vendorList.firstWhereOrNull(
      (v) => v.id == paket?.vendorId,
    );
    final vendorKategori = vendor?.kategori ?? 'Lainnya';

    final panjangCtrl = TextEditingController();
    final lebarCtrl = TextEditingController();
    bool isPerMeter = false;

    // Initialization logic for Edit form
    if (vendorKategori == 'Tent' && satuanCtrl.text.contains('x')) {
      final parts = satuanCtrl.text.split('x');
      if (parts.length == 2) {
        final p = double.tryParse(parts[0].trim().replaceAll(',', '.'));
        final l = double.tryParse(parts[1].trim().replaceAll(',', '.'));
        if (p != null && l != null) {
          panjangCtrl.text = parts[0].trim();
          lebarCtrl.text = parts[1].trim();
          final area = (p * l).ceil();
          if (item['kuantitas'] == area) {
            isPerMeter = true;
          }
        }
      }
    }

    void calculateLuas() {
      if (isPerMeter) {
        final p = double.tryParse(panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
        final l = double.tryParse(lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
        final area = (p * l).ceil();
        if (area > 0) kuantitasCtrl.text = area.toString();
        satuanCtrl.text = '${panjangCtrl.text}x${lebarCtrl.text}';
      }
    }

    panjangCtrl.addListener(calculateLuas);
    lebarCtrl.addListener(calculateLuas);

    String labelKuantitas = 'Kuantitas';
    String labelSatuan = 'Satuan (Pax, Unit, dll)';
    if (vendorKategori == 'Tent') {
      labelKuantitas = 'Jumlah Tenda';
      labelSatuan = 'Ukuran (Cth: 6x10)';
    } else if (vendorKategori == 'Catering') {
      labelKuantitas = 'Jumlah (Pax)';
      labelSatuan = 'Satuan (Ketik: Pax)';
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(
          'Edit Konfigurasi ${item['nama_item']}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (vendorKategori == 'Tent') ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: panjangCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          decoration: const InputDecoration(
                            labelText: 'Panjang (m)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: lebarCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          decoration: const InputDecoration(
                            labelText: 'Lebar (m)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    title: const Text('Harga Meteran (Hitung Luas)', style: TextStyle(fontSize: 14)),
                    value: isPerMeter,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setState(() {
                        isPerMeter = val ?? false;
                        if (isPerMeter) {
                          calculateLuas();
                        } else {
                          kuantitasCtrl.text = '1';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: kuantitasCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  readOnly: isPerMeter,
                  decoration: InputDecoration(
                    labelText: labelKuantitas,
                    border: const OutlineInputBorder(),
                    filled: isPerMeter,
                    fillColor: isPerMeter ? Colors.grey.shade200 : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: satuanCtrl,
                  decoration: InputDecoration(
                    labelText: labelSatuan,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3D68),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (paket != null) {
                final kuantitas = int.tryParse(kuantitasCtrl.text) ?? 1;
                if (kuantitas <= 0) {
                  Get.snackbar('Error', 'Kuantitas tidak boleh 0');
                  return;
                }
                if (vendorKategori == 'Tent' && isPerMeter) {
                  final p = double.tryParse(panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
                  final l = double.tryParse(lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
                  if (p <= 0 || l <= 0) {
                    Get.snackbar('Error', 'Panjang dan Lebar tidak boleh 0');
                    return;
                  }
                }
                final satuan = satuanCtrl.text.isEmpty ? null : satuanCtrl.text;
                _controller.updateItemInPaketVendor(
                  item['detail_id'],
                  kuantitas,
                  satuan,
                  paket!.id!,
                );
              }
              Get.back();
            },
            child: const Text('Simpan Perubahan'),
          ),
        ],
      ),
    );
  }

  void _showEditInfoForm() {
    if (paket == null) return;
    final namaCtrl = TextEditingController(text: paket!.namaPaketVendor);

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
                        hargaCollab: paket!.hargaCollab,
                        hargaPublish: paket!.hargaPublish,
                      );
                      await _controller.updatePaketVendor(model);

                      // Refresh the local variable so UI reflects the new name/price immediately
                      final updatedList = _controller.paketVendorList;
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
          Obx(() {
            final reactivePaket =
                _controller.paketVendorList.firstWhereOrNull(
                  (p) => p.id == paket!.id,
                ) ??
                paket!;
            return Container(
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
                          reactivePaket.namaPaketVendor,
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
                            'Rp ${ThousandSeparatorFormatter.format(reactivePaket.hargaCollab)}',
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
                            'Rp ${ThousandSeparatorFormatter.format(reactivePaket.hargaPublish)}',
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
            );
          }),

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
                        "${item['nama_item'] ?? 'Unknown Item'}${item['satuan'] != null && item['satuan'].toString().isNotEmpty ? ' (${item['kuantitas']} ${item['satuan']})' : (item['kuantitas'] != null && item['kuantitas'] > 1 ? ' (${item['kuantitas']})' : '')}",
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Beli: Rp ${ThousandSeparatorFormatter.format(item['harga_collab'])} | Jual: Rp ${ThousandSeparatorFormatter.format(item['harga_publish'])}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showEditConfigDialog(item),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: Colors.red,
                            ),
                            onPressed: () => _confirmRemoveItem(
                              item['detail_id'],
                              item['nama_item'],
                            ),
                          ),
                        ],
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
