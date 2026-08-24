import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/views/paket_vendor_detail_page.dart';

class PaketVendorPage extends StatefulWidget {
  const PaketVendorPage({Key? key}) : super(key: key);

  @override
  State<PaketVendorPage> createState() => _PaketVendorPageState();
}

class _PaketVendorPageState extends State<PaketVendorPage> {
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF0F3D68)),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    String title,
    String content,
    VoidCallback onConfirm,
  ) {
    Get.defaultDialog(
      backgroundColor: Colors.white,
      radius: 12,
      title: title,
      titleStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      middleText: content,
      middleTextStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
      textConfirm: 'Hapus',
      textCancel: 'Batal',
      cancelTextColor: Colors.grey.shade700,
      confirmTextColor: Colors.white,
      buttonColor: Colors.red.shade600,
      onConfirm: () {
        onConfirm();
        Get.back();
      },
    );
  }

  void _showPaketVendorForm(
    BuildContext context,
    PaketVendorController controller,
    VendorController vendorController,
    PaketVendorModel? paket,
  ) {
    final bool isEdit = paket != null;
    final namaCtrl = TextEditingController(
      text: isEdit ? paket.namaPaketVendor : '',
    );
    int? selectedVendorId = paket?.vendorId;

    String localCategory = paket != null
        ? (vendorController.vendorList
                  .firstWhereOrNull((v) => v.id == paket.vendorId)
                  ?.kategori ??
              vendorController.staticVendorCategories.first)
        : vendorController.staticVendorCategories.first;

    if (!vendorController.staticVendorCategories.contains(localCategory)) {
      localCategory = vendorController.staticVendorCategories.first;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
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
                    Text(
                      isEdit ? 'Edit Paket Vendor' : 'Tambah Paket Vendor',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<String>(
                      value: localCategory,
                      decoration: _inputDecoration('Kategori Vendor'),
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      elevation: 4,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Color(0xFF0F3D68),
                      ),
                      items: vendorController.staticVendorCategories.map((
                        String category,
                      ) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(
                            category,
                            style: const TextStyle(
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            localCategory = val;
                            selectedVendorId = null; // Reset vendor
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: selectedVendorId,
                      decoration: _inputDecoration('Vendor'),
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      elevation: 4,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Color(0xFF0F3D68),
                      ),
                      items: vendorController.vendorList
                          .where((v) => v.kategori == localCategory)
                          .map((v) {
                            return DropdownMenuItem(
                              value: v.id,
                              child: Text(
                                v.namaVendor,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                            );
                          })
                          .toList(),
                      onChanged: (val) =>
                          setState(() => selectedVendorId = val),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: namaCtrl,
                      decoration: _inputDecoration('Nama Paket Vendor'),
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
                          if (selectedVendorId == null) {
                            Get.snackbar('Error', 'Vendor wajib dipilih');
                            return;
                          }
                          String nama = namaCtrl.text.trim();
                          if (nama.isEmpty) {
                            Get.snackbar(
                              'Error',
                              'Nama Paket tidak boleh kosong',
                            );
                            return;
                          }
                          final model = PaketVendorModel(
                            id: paket?.id,
                            vendorId: selectedVendorId!,
                            namaPaketVendor: nama,
                            hargaCollab: paket?.hargaCollab ?? 0,
                            hargaPublish: paket?.hargaPublish ?? 0,
                          );
                          if (isEdit) {
                            await controller.updatePaketVendor(model);
                            Get.back();
                          } else {
                            int newId = await controller.addPaketVendor(model);
                            Get.back();

                            // Navigate to detail page
                            final insertedPaket = controller.paketVendorList
                                .firstWhereOrNull((p) => p.id == newId);
                            if (insertedPaket != null) {
                              Get.to(
                                () => const PaketVendorDetailPage(),
                                arguments: insertedPaket,
                              );
                            }
                          }
                        },
                        child: const Text(
                          'Simpan',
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final PaketVendorController controller = Get.find<PaketVendorController>();
    final VendorController vendorCtrl = Get.find<VendorController>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const AppDrawer(currentRoute: '/master-paket-vendor'),
      appBar: AppBar(
        title: const Text(
          'Paket Vendor',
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
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) {
                controller.searchPaketQuery.value = value;
                controller.currentPaketVendorPage.value = 1;
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Cari nama paket...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
          Builder(
            builder: (context) {
              final categories = [
                'Semua',
                ...vendorCtrl.staticVendorCategories,
              ];
              return SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Obx(() {
                        final isSelected =
                            controller.selectedPaketCategory.value == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          selectedColor: const Color(0xFF0F3D68),
                          backgroundColor: Colors.grey.shade100,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          onSelected: (bool selected) {
                            controller.selectedPaketCategory.value = cat;
                            controller.selectedPaketVendor.value =
                                'Semua Vendor';
                            controller.currentPaketVendorPage.value = 1;
                          },
                        );
                      }),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Obx(() {
              final availableVendors = controller.availableVendorsForFilter;
              return DropdownButtonFormField<String>(
                value:
                    availableVendors.contains(
                      controller.selectedPaketVendor.value,
                    )
                    ? controller.selectedPaketVendor.value
                    : 'Semua Vendor',
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                elevation: 4,
                icon: const Icon(
                  Icons.arrow_drop_down,
                  color: Color(0xFF0F3D68),
                ),
                items: availableVendors.map((String vendor) {
                  return DropdownMenuItem<String>(
                    value: vendor,
                    child: Text(
                      vendor,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (newValue) {
                  if (newValue != null) {
                    controller.selectedPaketVendor.value = newValue;
                    controller.currentPaketVendorPage.value = 1;
                  }
                },
              );
            }),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Obx(() {
              final pakets = controller.paginatedPaketVendorList;
              if (pakets.isEmpty) {
                return const Center(
                  child: Text('Tidak ada data paket vendor.'),
                );
              }
              return ListView.builder(
                itemCount: pakets.length,
                itemBuilder: (context, index) {
                  final paket = pakets[index];
                  final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                    (v) => v.id == paket.vendorId,
                  );
                  final paketCategory = vendor?.kategori ?? 'Lainnya';
                  final paketVendorName = vendor?.namaVendor ?? 'Unknown';

                  return Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                paket.namaPaketVendor,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    paketVendorName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      paketCategory,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Collab: Rp ${ThousandSeparatorFormatter.format(paket.hargaCollab)}',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    '|',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Publish: Rp ${ThousandSeparatorFormatter.format(paket.hargaPublish)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F3D68),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(80, 36),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: () {
                                Get.toNamed(
                                  '/paket-vendor-detail',
                                  arguments: paket,
                                );
                              },
                              child: const Text(
                                'Edit Paket',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            const SizedBox(height: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmDelete(
                                context,
                                'Hapus Paket Vendor',
                                'Yakin menghapus paket ${paket.namaPaketVendor}?',
                                () => controller.deletePaketVendor(paket.id!),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ),
          Obx(() {
            if (controller.paketVendorList.isEmpty)
              return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 80, bottom: 16, top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: controller.currentPaketVendorPage.value > 1
                        ? () => controller.currentPaketVendorPage.value--
                        : null,
                  ),
                  Text(
                    'Halaman ${controller.currentPaketVendorPage.value} dari ${controller.totalPaketVendorPages}',
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed:
                        controller.currentPaketVendorPage.value <
                            controller.totalPaketVendorPages
                        ? () => controller.currentPaketVendorPage.value++
                        : null,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabPaketVendor',
        backgroundColor: const Color(0xFF0F3D68),
        onPressed: () =>
            _showPaketVendorForm(context, controller, vendorCtrl, null),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
