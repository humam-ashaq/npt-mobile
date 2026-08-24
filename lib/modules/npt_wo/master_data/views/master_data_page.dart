import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/klien_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/profile/controllers/pengaturan_wo_controller.dart';
import 'package:npt_mobile/modules/npt_wo/profile/models/pengaturan_wo_model.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';

class MasterDataPage extends StatelessWidget {
  const MasterDataPage({Key? key}) : super(key: key);

  Future<void> _seedDummyData(BuildContext context) async {
    final confirm = await Get.defaultDialog<bool>(
      title: 'Konfirmasi',
      middleText: 'Ini akan menambahkan data dummy ke database. Lanjutkan?',
      textConfirm: 'Ya',
      textCancel: 'Batal',
      confirmTextColor: Colors.white,
      onConfirm: () => Get.back(result: true),
      onCancel: () => Get.back(result: false),
    );

    if (confirm != true) return;

    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      await DbHelper.instance.seedDummyData();
      
      Get.find<KlienController>().loadKlienList();
      Get.find<VendorController>().loadVendorList();
      Get.find<ItemController>().loadItemList();
      Get.find<AcaraController>().loadAcaraList();
      Get.find<PengaturanWoController>().loadSettings();
      
      Get.back(); // Close loading
      Get.snackbar('Berhasil', '✅ Data dummy berhasil ditambahkan!', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.back(); // Close loading
      Get.snackbar('Gagal', 'Terjadi kesalahan: $e', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Master Data'),
          actions: [
            IconButton(
              icon: const Icon(Icons.bug_report),
              tooltip: 'Generate Dummy Data',
              onPressed: () => _seedDummyData(context),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Klien'),
              Tab(text: 'Vendor'),
              Tab(text: 'Item'),
              Tab(text: 'Paket (WO)'),
              Tab(text: 'Paket Vendor'),
              Tab(text: 'Profil WO'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _KlienTab(),
            _VendorTab(),
            _ItemTab(),
            _PaketTab(),
            _PaketVendorTab(),
            _ProfilWOTab(),
          ],
        ),
      ),
    );
  }
}

class _ProfilWOTab extends StatefulWidget {
  const _ProfilWOTab();

  @override
  State<_ProfilWOTab> createState() => _ProfilWOTabState();
}

class _ProfilWOTabState extends State<_ProfilWOTab> {
  final _formKey = GlobalKey<FormState>();
  final _bankNameCtrl = TextEditingController();
  final _bankAccountNumCtrl = TextEditingController();
  final _bankAccountNameCtrl = TextEditingController();
  final _syaratKetentuanCtrl = TextEditingController();

  final PengaturanWoController _controller = Get.find<PengaturanWoController>();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final data = _controller.settings.value;
    if (data != null) {
      _bankNameCtrl.text = data.bankName;
      _bankAccountNumCtrl.text = data.bankAccountNumber;
      _bankAccountNameCtrl.text = data.bankAccountName;
      _syaratKetentuanCtrl.text = data.syaratKetentuan;
    }
  }

  void _saveData() async {
    if (_formKey.currentState!.validate()) {
      final updated = PengaturanWoModel(
        id: 1,
        bankName: _bankNameCtrl.text.trim(),
        bankAccountNumber: _bankAccountNumCtrl.text.trim(),
        bankAccountName: _bankAccountNameCtrl.text.trim(),
        syaratKetentuan: _syaratKetentuanCtrl.text.trim(),
        kalimatTerimakasih: _controller.settings.value?.kalimatTerimakasih ?? 'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
      );
      await _controller.updateSettings(updated);
      Get.snackbar('Sukses', 'Pengaturan WO berhasil disimpan', snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        if (_controller.settings.value == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Informasi Rekening', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _bankNameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Bank (contoh: Bank BCA)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _bankAccountNumCtrl,
                  decoration: const InputDecoration(labelText: 'No. Rekening', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _bankAccountNameCtrl,
                  decoration: const InputDecoration(labelText: 'Atas Nama', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 32),
                const Text('Syarat & Ketentuan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _syaratKetentuanCtrl,
                  decoration: const InputDecoration(labelText: 'Syarat & Ketentuan', border: OutlineInputBorder()),
                  maxLines: 5,
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _saveData,
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: const Text('Simpan Pengaturan', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        );
      }),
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
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(klien.kontak),
                  Text(
                    klien.alamat?.isNotEmpty == true ? klien.alamat! : 'Alamat belum diisi',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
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
    final alamatCtrl = TextEditingController(text: klien?.alamat ?? '');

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
                Text(isEdit ? 'Edit Klien' : 'Tambah Klien', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(controller: namaPriaCtrl, decoration: const InputDecoration(labelText: 'Nama Pria')),
                TextField(controller: namaWanitaCtrl, decoration: const InputDecoration(labelText: 'Nama Wanita')),
                TextField(controller: kontakCtrl, decoration: const InputDecoration(labelText: 'Kontak')),
                TextField(controller: alamatCtrl, decoration: const InputDecoration(labelText: 'Alamat (Opsional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                  String pria = namaPriaCtrl.text.trim();
                  String wanita = namaWanitaCtrl.text.trim();
                  if (pria.isEmpty && wanita.isEmpty) {
                    Get.snackbar('Error', 'Minimal isi salah satu nama (CPP atau CPW)');
                    return;
                  }
                  final model = KlienModel(
                    id: klien?.id,
                    namaPria: pria,
                    namaWanita: wanita,
                    kontak: kontakCtrl.text.trim(),
                    alamat: alamatCtrl.text.trim().isEmpty ? null : alamatCtrl.text.trim(),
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
        final grouped = controller.groupedVendors;
        final categories = grouped.keys.toList();
        categories.sort(); // Optional: sort alphabetically

        return ListView.builder(
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final kategori = categories[index];
            final vendors = grouped[kategori]!;
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.grey.shade200,
                  child: Text(
                    'KATEGORI: ${kategori.toUpperCase()}', 
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)
                  ),
                ),
                ...vendors.map((vendor) {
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
                }).toList(),
              ],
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

class _PaketTab extends StatelessWidget {
  const _PaketTab();

  @override
  Widget build(BuildContext context) {
    final PaketController controller = Get.find<PaketController>();
    return Scaffold(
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
}

class _PaketVendorTab extends StatelessWidget {
  const _PaketVendorTab();

  @override
  Widget build(BuildContext context) {
    final PaketVendorController controller = Get.find<PaketVendorController>();
    final VendorController vendorCtrl = Get.find<VendorController>();
    
    return Scaffold(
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
                    'VENDOR: \${vName.toUpperCase()}', 
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)
                  ),
                ),
                ...pakets.map((paket) {
                  return ListTile(
                    title: Text(paket.namaPaketVendor),
                    subtitle: Text('Beli: Rp \${ThousandSeparatorFormatter.format(paket.hargaCollab)} | Jual: Rp \${ThousandSeparatorFormatter.format(paket.hargaPublish)}'),
                    onTap: () {
                      // Currently no detail page for Paket Vendor, just inline edit or delete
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
                              middleText: 'Yakin ingin menghapus \${paket.namaPaketVendor}?',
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
}