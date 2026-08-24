import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

class ItemPage extends StatefulWidget {
  const ItemPage({Key? key}) : super(key: key);

  @override
  State<ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends State<ItemPage> {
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

  void _showItemForm(
    BuildContext context,
    ItemController controller,
    VendorController vendorController, {
    ItemModel? item,
  }) {
    final isEdit = item != null;
    final namaCtrl = TextEditingController(text: item?.namaItem ?? '');
    final hargaCollabCtrl = TextEditingController(
      text: item != null
          ? ThousandSeparatorFormatter.format(item.hargaCollab ?? 0)
          : '',
    );
    final hargaPublishCtrl = TextEditingController(
      text: item != null
          ? ThousandSeparatorFormatter.format(item.hargaPublish ?? 0)
          : '',
    );
    int? selectedVendorId = item?.vendorId;

    String localCategory = item != null
        ? (vendorController.vendorList
                  .firstWhereOrNull((v) => v.id == item.vendorId)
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
                      isEdit ? 'Edit Item' : 'Tambah Item',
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
                      decoration: _inputDecoration('Nama Item'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: hargaCollabCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: _inputDecoration(
                        'Harga Beli / Modal (Internal)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: hargaPublishCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandSeparatorFormatter()],
                      decoration: _inputDecoration(
                        'Harga Jual / Publish (Klien)',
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
                        onPressed: () {
                          if (selectedVendorId == null) {
                            Get.snackbar('Error', 'Vendor wajib dipilih');
                            return;
                          }
                          final model = ItemModel(
                            id: item?.id,
                            vendorId: selectedVendorId!,
                            namaItem: namaCtrl.text.trim(),
                            hargaDasar: ThousandSeparatorFormatter.parse(
                              hargaCollabCtrl.text,
                            ),
                            hargaCollab: ThousandSeparatorFormatter.parse(
                              hargaCollabCtrl.text,
                            ),
                            hargaPublish: ThousandSeparatorFormatter.parse(
                              hargaPublishCtrl.text,
                            ),
                          );
                          if (isEdit) {
                            controller.updateItem(model);
                          } else {
                            controller.addItem(model);
                          }
                          Get.back();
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
    final ItemController controller = Get.find<ItemController>();
    final VendorController vendorController = Get.find<VendorController>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const AppDrawer(currentRoute: '/master-item'),
      appBar: AppBar(
        title: const Text(
          'Data Item',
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
                controller.searchItemQuery.value = value;
                controller.currentItemPage.value = 1;
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Cari nama item...',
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
                ...vendorController.staticVendorCategories,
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
                            controller.selectedItemCategory.value == cat;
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
                            controller.selectedItemCategory.value = cat;
                            controller.selectedItemVendor.value =
                                'Semua Vendor';
                            controller.currentItemPage.value = 1;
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
                      controller.selectedItemVendor.value,
                    )
                    ? controller.selectedItemVendor.value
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
                    controller.selectedItemVendor.value = newValue;
                    controller.currentItemPage.value = 1;
                  }
                },
              );
            }),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Obx(() {
              final items = controller.paginatedItemList;
              if (items.isEmpty) {
                return const Center(child: Text('Tidak ada data item.'));
              }
              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final vendor = vendorController.vendorList.firstWhereOrNull(
                    (v) => v.id == item.vendorId,
                  );
                  final itemCategory = vendor?.kategori ?? 'Lainnya';
                  final itemVendorName = vendor?.namaVendor ?? 'Unknown';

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
                                item.namaItem,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    itemVendorName,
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
                                      itemCategory,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    'Collab: Rp ${ThousandSeparatorFormatter.format(item.hargaCollab ?? 0)}',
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
                                    'Publish: Rp ${ThousandSeparatorFormatter.format(item.hargaPublish ?? 0)}',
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
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showItemForm(
                                context,
                                controller,
                                vendorController,
                                item: item,
                              ),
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
                      ],
                    ),
                  );
                },
              );
            }),
          ),
          Obx(() {
            if (controller.itemList.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 80, bottom: 16, top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: controller.currentItemPage.value > 1
                        ? () => controller.currentItemPage.value--
                        : null,
                  ),
                  Text(
                    'Halaman ${controller.currentItemPage.value} dari ${controller.totalItemPages}',
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed:
                        controller.currentItemPage.value <
                            controller.totalItemPages
                        ? () => controller.currentItemPage.value++
                        : null,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0F3D68),
        onPressed: () => _showItemForm(context, controller, vendorController),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
