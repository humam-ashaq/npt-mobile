import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/item_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/vendor_controller.dart';
import 'package:npt_mobile/utils/date_formatter.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_vendor_controller.dart';
import 'package:npt_mobile/modules/npt_wo/profile/controllers/pengaturan_wo_controller.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/core/utils/pdf_generator.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_detail_item_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';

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
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 1,
          shadowColor: Colors.black.withValues(alpha: 0.2),
          iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
          title: const Text(
            'Detail Acara',
            style: TextStyle(color: Colors.black87),
          ),
          bottom: TabBar(
            indicatorColor: const Color(0xFF0F3D68),
            labelColor: const Color(0xFF0F3D68),
            unselectedLabelColor: Colors.grey.shade600,
            tabs: const [
              Tab(text: 'Item Layanan'),
              Tab(text: 'Termin Pembayaran'),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.print, color: Color(0xFF0F3D68)),
              tooltip: 'Cetak Dokumen',
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
              onSelected: (value) {
                if (value == 'invoice') _printPdf(isInternal: false);
                if (value == 'internal') _printPdf(isInternal: true);
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: 'invoice',
                  child: Text('📄 Cetak Invoice Klien'),
                ),
                const PopupMenuItem(
                  value: 'internal',
                  child: Text('📊 Cetak Rekap Internal'),
                ),
              ],
            ),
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
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Klien: ${controller.currentAcara.value?.klienId != null ? (Get.find<KlienController>().klienList.firstWhereOrNull((k) => k.id == controller.currentAcara.value?.klienId)?.displayName ?? "Klien Tidak Diketahui") : "Klien Tidak Diketahui"}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tanggal: ${DateFormatter.format(acara.tanggalAcara)}',
                    ),
                    if (acara.waktuAcara != null &&
                        acara.waktuAcara!.isNotEmpty)
                      Text('Waktu: ${acara.waktuAcara}'),
                    if (acara.tempatAcara != null &&
                        acara.tempatAcara!.isNotEmpty)
                      Text('Tempat: ${acara.tempatAcara}'),
                    const SizedBox(height: 8),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '📊 Harga Deal: Rp ${ThousandSeparatorFormatter.format(controller.hargaJualDeal.value)} | ${acara.isLunas ? "LUNAS" : "BELUM LUNAS"}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: acara.isLunas
                                            ? Colors.green.shade800
                                            : Colors.orange.shade800,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    _isSummaryExpanded
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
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
                                    padding: const EdgeInsets.only(
                                      left: 12,
                                      right: 12,
                                      bottom: 12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Divider(),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text('Total Modal (Beli)'),
                                            Text(
                                              'Rp ${ThousandSeparatorFormatter.format(controller.totalCollab.value)}',
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '+ Margin WO (${acara.tipeMargin == 'persentase' ? '${acara.marginWo ?? 0}%' : 'Nominal'})',
                                            ),
                                            Text(
                                              'Rp ${ThousandSeparatorFormatter.format(acara.tipeMargin == 'persentase' ? (controller.totalCollab.value * (acara.marginWo ?? 0) ~/ 100) : (acara.marginWo ?? 0))}',
                                            ),
                                          ],
                                        ),
                                        const Divider(),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text(
                                              '= Harga Jual Deal',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              'Rp ${ThousandSeparatorFormatter.format(controller.hargaJualDeal.value)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text('Total Jual (Pasaran)'),
                                            Text(
                                              'Rp ${ThousandSeparatorFormatter.format(controller.totalPublish.value)}',
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(Get.find<PengaturanWoController>().settings.value?.namaDiskon ?? 'Diskon Spesial'),
                                            Text(
                                              'Rp ${ThousandSeparatorFormatter.format(controller.diskonBerkahNPT.value)}',
                                              style: TextStyle(
                                                color:
                                                    controller
                                                            .diskonBerkahNPT
                                                            .value <
                                                        0
                                                    ? Colors.red
                                                    : Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text('Status Pembayaran:'),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: acara.isLunas
                                                    ? Colors.green.shade100
                                                    : Colors.orange.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                acara.isLunas
                                                    ? 'LUNAS'
                                                    : 'BELUM LUNAS',
                                                style: TextStyle(
                                                  color: acara.isLunas
                                                      ? Colors.green.shade800
                                                      : Colors.orange.shade800,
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
    final PaketVendorController paketVendorCtrl =
        Get.find<PaketVendorController>();

    return Stack(
      children: [
        Obx(() {
          final acara = controller.currentAcara.value;
          if (acara == null) return const SizedBox();

          Widget content;
          if (controller.currentDetailItems.isEmpty) {
            content = const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Belum ada item ditambahkan.'),
              ),
            );
          } else {
            // In-memory grouping by category
            final groupedDetails = <String, List<dynamic>>{};
            for (var detail in controller.currentDetailItems) {
              String kategori = 'Lainnya';
              if (detail.isPaketParent) {
                final pv = paketVendorCtrl.paketVendorList.firstWhereOrNull(
                  (p) => p.id == detail.paketVendorRefId,
                );
                final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                  (v) => v.id == pv?.vendorId,
                );
                kategori = vendor?.kategori ?? 'Lainnya';
              } else {
                final itemMaster = itemCtrl.itemList.firstWhereOrNull(
                  (i) => i.id == detail.itemId,
                );
                final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                  (v) => v.id == itemMaster?.vendorId,
                );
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
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16,
                        top: 16,
                        bottom: 8,
                      ),
                      child: Text(
                        kategori.toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    ...details.map((detail) {
                      if (detail.isPaketParent) {
                        final pv = paketVendorCtrl.paketVendorList
                            .firstWhereOrNull(
                              (p) => p.id == detail.paketVendorRefId,
                            );
                        final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                          (v) => v.id == pv?.vendorId,
                        );
                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: _InlineEditableItemTile(
                            detail: detail,
                            itemName:
                                '[Paket] ${pv?.namaPaketVendor ?? "Unknown"}',
                            vendorName: vendor?.namaVendor ?? '-',
                            onSave: (updatedDetail) {
                              controller.updateItemInAcara(updatedDetail);
                            },
                            onDelete: () {
                              Get.defaultDialog(
                                title: 'Hapus Paket Vendor',
                                middleText:
                                    'Hapus paket ini beserta isinya dari acara?',
                                textConfirm: 'Hapus',
                                textCancel: 'Batal',
                                confirmTextColor: Colors.white,
                                onConfirm: () {
                                  controller.removePaketVendorFromAcara(
                                    acaraId,
                                    detail.paketVendorRefId!,
                                  );
                                  Get.back();
                                },
                              );
                            },
                          ),
                        );
                      } else if (detail.paketVendorRefId != null) {
                        final itemMaster = itemCtrl.itemList.firstWhereOrNull(
                          (i) => i.id == detail.itemId,
                        );
                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '• ${itemMaster?.namaItem ?? "Unknown"}',
                              style: const TextStyle(fontSize: 14),
                            ),
                            subtitle: Text(
                              (detail.satuan != null &&
                                      detail.satuan!.isNotEmpty)
                                  ? '(Item Printilan) | ${detail.kuantitas} ${detail.satuan}'
                                  : (detail.kuantitas > 1
                                        ? '(Item Printilan) | Qty: ${detail.kuantitas}'
                                        : '(Item Printilan)'),
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                controller.removeItemFromAcara(
                                  detail.id!,
                                  acaraId,
                                );
                              },
                            ),
                          ),
                        );
                      } else {
                        final itemMaster = itemCtrl.itemList.firstWhereOrNull(
                          (i) => i.id == detail.itemId,
                        );
                        final vendor = vendorCtrl.vendorList.firstWhereOrNull(
                          (v) => v.id == itemMaster?.vendorId,
                        );

                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: _InlineEditableItemTile(
                            detail: detail,
                            itemName:
                                itemMaster?.namaItem ?? 'Item Tidak Ditemukan',
                            vendorName: vendor?.namaVendor ?? '-',
                            onSave: (updatedDetail) {
                              controller.updateItemInAcara(updatedDetail);
                            },
                            onDelete: () {
                              Get.defaultDialog(
                                title: 'Hapus Item',
                                middleText: 'Hapus item ini dari acara?',
                                textConfirm: 'Hapus',
                                textCancel: 'Batal',
                                confirmTextColor: Colors.white,
                                onConfirm: () {
                                  controller.removeItemFromAcara(
                                    detail.id!,
                                    acaraId,
                                  );
                                  Get.back();
                                },
                              );
                            },
                          ),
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
                    const Text(
                      'Pengaturan Margin WO',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: acara.tipeMargin,
                            dropdownColor: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            elevation: 4,
                            icon: const Icon(
                              Icons.arrow_drop_down,
                              color: Color(0xFF0F3D68),
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'nominal',
                                child: Text(
                                  'Nominal (Rp)',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'persentase',
                                child: Text(
                                  'Persentase (%)',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                controller.updateMargin(
                                  acaraId,
                                  acara.marginWo ?? 0,
                                  val,
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: TextFormField(
                            key: ValueKey(
                              '${acara.id}_${acara.marginWo}_${acara.tipeMargin}',
                            ),
                            initialValue: ThousandSeparatorFormatter.format(
                              acara.marginWo ?? 0,
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: [ThousandSeparatorFormatter()],
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            onFieldSubmitted: (val) {
                              int margin = ThousandSeparatorFormatter.parse(
                                val,
                              );
                              controller.updateMargin(
                                acaraId,
                                margin,
                                acara.tipeMargin,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tekan Enter/Submit pada keyboard untuk menyimpan margin.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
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
          child: FloatingActionButton(
            heroTag: 'fabAddItem',
            backgroundColor: const Color(0xFF0F3D68),
            onPressed: () => _showAddOptionsSheet(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF0F3D68)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _showAddOptionsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Tambah Item ke Acara',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildOptionTile(
                      Icons.inventory,
                      'Tambah Paket WO',
                      'Seluruh isi paket WO akan ditambahkan ke acara',
                      () {
                        Get.back();
                        _showPaketPicker(context);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildOptionTile(
                      Icons.business_center,
                      'Tambah Paket Vendor',
                      'Pilih berdasarkan Kategori → Vendor',
                      () {
                        Get.back();
                        _showPaketVendorPicker(context);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildOptionTile(
                      Icons.add_circle_outline,
                      'Tambah Item Satuan',
                      'Pilih berdasarkan Kategori → Vendor → Item',
                      () {
                        Get.back();
                        _showAddItemForm(context);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF0F3D68)),
      ),
    );
  }

  void _showEditAcaraForm(BuildContext context, dynamic acara) {
    final tanggalCtrl = TextEditingController(text: acara.tanggalAcara);
    final waktuCtrl = TextEditingController(text: acara.waktuAcara ?? '');
    final tempatCtrl = TextEditingController(text: acara.tempatAcara ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                  top: 24,
                  left: 16,
                  right: 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const Text(
                        'Edit Informasi Acara',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: tanggalCtrl,
                        readOnly: true,
                        decoration: _inputDecoration('Tanggal Acara').copyWith(
                          suffixIcon: const Icon(
                            Icons.calendar_today,
                            color: Color(0xFF0F3D68),
                          ),
                        ),
                        onTap: () async {
                          DateTime? initialDate;
                          try {
                            initialDate = DateTime.parse(tanggalCtrl.text);
                          } catch (_) {}
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: initialDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            tanggalCtrl.text = picked.toIso8601String().split(
                              'T',
                            )[0];
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: waktuCtrl,
                        decoration: _inputDecoration('Waktu Acara').copyWith(
                          suffixIcon: const Icon(
                            Icons.access_time,
                            color: Color(0xFF0F3D68),
                          ),
                        ),
                        onTap: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                          );
                          if (picked != null) {
                            if (!context.mounted) return;
                            final timeStr = picked.format(context);
                            // Hybrid approach: We don't overwrite if there's already a range, just append or set start time
                            if (waktuCtrl.text.isEmpty) {
                              waktuCtrl.text = timeStr;
                            } else if (!waktuCtrl.text.contains('-')) {
                              waktuCtrl.text = timeStr;
                            }
                            // If it already contains a range, we let the user manually edit it via the keyboard instead of overriding.
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: tempatCtrl,
                        decoration: _inputDecoration('Tempat Acara'),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {
                          controller.updateAcara(
                            acara.id,
                            acara.klienId,
                            tanggalCtrl.text.trim(),
                            waktuAcara: waktuCtrl.text.trim().isEmpty
                                ? null
                                : waktuCtrl.text.trim(),
                            tempatAcara: tempatCtrl.text.trim().isEmpty
                                ? null
                                : tempatCtrl.text.trim(),
                            masterPaketId: acara.masterPaketId,
                          );
                          Get.back();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F3D68),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Simpan Perubahan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPaketVendorPicker(BuildContext context) {
    final pvCtrl = Get.find<PaketVendorController>();
    if (pvCtrl.paketVendorList.isEmpty) {
      Get.snackbar('Info', 'Belum ada data Paket Vendor di Master Data.');
      return;
    }

    controller.resetBottomSheetFilters();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            top: 24,
            left: 16,
            right: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tambah Paket Vendor',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              Obx(() {
                final categories = [
                  'Pilih Kategori',
                  ...Get.find<VendorController>().vendorCategories.where(
                    (c) => c != 'Semua',
                  ),
                ];
                final vendors = controller.bsAvailableVendors;
                return Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value:
                          categories.contains(
                            controller.bsSelectedCategory.value,
                          )
                          ? controller.bsSelectedCategory.value
                          : 'Pilih Kategori',
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      elevation: 4,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Color(0xFF0F3D68),
                      ),
                      decoration: _inputDecoration('1. Kategori Vendor'),
                      items: categories
                          .map(
                            (cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(
                                cat,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          controller.bsSelectedCategory.value = val;
                          controller.bsSelectedVendor.value = 'Pilih Vendor';
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: vendors.contains(controller.bsSelectedVendor.value)
                          ? controller.bsSelectedVendor.value
                          : 'Pilih Vendor',
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      elevation: 4,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Color(0xFF0F3D68),
                      ),
                      decoration: _inputDecoration('2. Nama Vendor'),
                      items: vendors
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(
                                v,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged:
                          controller.bsSelectedCategory.value ==
                              'Pilih Kategori'
                          ? null
                          : (val) {
                              if (val != null) {
                                controller.bsSelectedVendor.value = val;
                              }
                            },
                    ),
                  ],
                );
              }),
              const SizedBox(height: 16),
              const Divider(height: 1),
              Expanded(
                child: Obx(() {
                  final filteredList = controller.bsFilteredPaketVendors;
                  if (controller.bsSelectedVendor.value == 'Pilih Vendor') {
                    return const Center(
                      child: Text(
                        'Silakan pilih Kategori dan Vendor terlebih dahulu.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }
                  if (filteredList.isEmpty) {
                    return const Center(
                      child: Text(
                        'Vendor ini belum memiliki paket.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: filteredList.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final paket = filteredList[index];
                      return ListTile(
                        title: Text(
                          paket.namaPaketVendor,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Rp ${ThousandSeparatorFormatter.format(paket.hargaPublish)}',
                        ),
                        trailing: const Icon(
                          Icons.add_circle,
                          color: Color(0xFF0F3D68),
                        ),
                        onTap: () {
                          Get.back();
                          Get.defaultDialog(
                            title: 'Terapkan Paket Vendor?',
                            middleText:
                                'Semua item dari ${paket.namaPaketVendor} akan ditambahkan ke acara ini.',
                            textConfirm: 'Terapkan',
                            textCancel: 'Batal',
                            confirmTextColor: Colors.white,
                            onConfirm: () {
                              controller.addPaketVendorToAcara(
                                acaraId,
                                paket.id!,
                              );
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
        );
      },
    );
  }

  void _showAddItemForm(BuildContext context) {
    controller.resetBottomSheetFilters();
    final hargaCollabCtrl = TextEditingController();
    final hargaPublishCtrl = TextEditingController();
    final kuantitasCtrl = TextEditingController(text: '1');
    final satuanCtrl = TextEditingController();
    final catatanCtrl = TextEditingController();
    int? selectedItemId;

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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    padding: EdgeInsets.only(
                      top: 24,
                      left: 16,
                      right: 16,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Tambah Item Satuan',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),

                        Obx(() {
                          final categories = [
                            'Pilih Kategori',
                            ...Get.find<VendorController>().vendorCategories
                                .where((c) => c != 'Semua'),
                          ];
                          final vendors = controller.bsAvailableVendors;
                          final items = controller.bsFilteredItems;

                          // Prevent invalid selection state when category/vendor changes
                          if (selectedItemId != null &&
                              !items.any((i) => i.id == selectedItemId)) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              setState(() {
                                selectedItemId = null;
                                hargaCollabCtrl.text = '';
                                hargaPublishCtrl.text = '';
                              });
                            });
                          }

                          return Column(
                            children: [
                              DropdownButtonFormField<String>(
                                value:
                                    categories.contains(
                                      controller.bsSelectedCategory.value,
                                    )
                                    ? controller.bsSelectedCategory.value
                                    : 'Pilih Kategori',
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                elevation: 4,
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: Color(0xFF0F3D68),
                                ),
                                decoration: _inputDecoration(
                                  '1. Kategori Vendor',
                                ),
                                items: categories
                                    .map(
                                      (cat) => DropdownMenuItem(
                                        value: cat,
                                        child: Text(
                                          cat,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    controller.bsSelectedCategory.value = val;
                                    controller.bsSelectedVendor.value =
                                        'Pilih Vendor';
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                value:
                                    vendors.contains(
                                      controller.bsSelectedVendor.value,
                                    )
                                    ? controller.bsSelectedVendor.value
                                    : 'Pilih Vendor',
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                elevation: 4,
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: Color(0xFF0F3D68),
                                ),
                                decoration: _inputDecoration('2. Nama Vendor'),
                                items: vendors
                                    .map(
                                      (v) => DropdownMenuItem(
                                        value: v,
                                        child: Text(
                                          v,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged:
                                    controller.bsSelectedCategory.value ==
                                        'Pilih Kategori'
                                    ? null
                                    : (val) {
                                        if (val != null) {
                                          controller.bsSelectedVendor.value =
                                              val;
                                        }
                                      },
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<int>(
                                value: selectedItemId,
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                elevation: 4,
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: Color(0xFF0F3D68),
                                ),
                                decoration: _inputDecoration('3. Nama Item'),
                                items: items
                                    .map(
                                      (i) => DropdownMenuItem<int>(
                                        value: i.id,
                                        child: Text(
                                          i.namaItem,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged:
                                    controller.bsSelectedVendor.value ==
                                        'Pilih Vendor'
                                    ? null
                                    : (val) {
                                        setState(() {
                                          selectedItemId = val;
                                          final item = items.firstWhereOrNull(
                                            (i) => i.id == val,
                                          );
                                          if (item != null) {
                                            hargaCollabCtrl.text =
                                                ThousandSeparatorFormatter.format(
                                                  item.hargaCollab ?? 0,
                                                );
                                            hargaPublishCtrl.text =
                                                ThousandSeparatorFormatter.format(
                                                  item.hargaPublish ?? 0,
                                                );
                                          }
                                        });
                                      },
                              ),
                            ],
                          );
                        }),

                        const SizedBox(height: 16),
                        TextField(
                          controller: hargaCollabCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandSeparatorFormatter()],
                          decoration: _inputDecoration('Harga Beli (Modal)'),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: hargaPublishCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandSeparatorFormatter()],
                          decoration: _inputDecoration('Harga Jual (Pasaran)'),
                        ),
                        const SizedBox(height: 16),
                        Obx(() {
                          final category = controller.bsSelectedCategory.value;
                          String labelKuantitas = 'Kuantitas';
                          String labelSatuan = 'Satuan (Pax, Unit, dll)';

                          if (category == 'Tent') {
                            labelKuantitas = 'Jumlah Tenda';
                            labelSatuan = 'Ukuran (Cth: 6x10)';
                          } else if (category == 'Catering') {
                            labelKuantitas = 'Jumlah (Pax)';
                            labelSatuan = 'Satuan (Ketik: Pax)';
                          }

                          return Column(
                            children: [
                              if (category == 'Tent') ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: panjangCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                                        decoration: _inputDecoration(
                                          'Panjang (m)',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: lebarCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                                        decoration: _inputDecoration(
                                          'Lebar (m)',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                CheckboxListTile(
                                  title: const Text(
                                    'Harga Meteran (Hitung Luas)',
                                    style: TextStyle(fontSize: 14),
                                  ),
                                  value: isPerMeter,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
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
                              Row(
                                children: [
                                  Expanded(
                                    flex: 1,
                                    child: TextField(
                                      controller: kuantitasCtrl,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                                      readOnly: isPerMeter,
                                      decoration:
                                          _inputDecoration(
                                            labelKuantitas,
                                          ).copyWith(
                                            fillColor: isPerMeter
                                                ? Colors.grey.shade200
                                                : Colors.grey.shade50,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: satuanCtrl,
                                      decoration: _inputDecoration(labelSatuan),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }),
                        const SizedBox(height: 16),
                        TextField(
                          controller: catatanCtrl,
                          maxLines: 3,
                          decoration: _inputDecoration(
                            'Catatan Item (Opsional)',
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: selectedItemId == null
                                ? null
                                : () {
                                    int hargaCollab =
                                        ThousandSeparatorFormatter.parse(
                                          hargaCollabCtrl.text,
                                        );
                                    int hargaPublish =
                                        ThousandSeparatorFormatter.parse(
                                          hargaPublishCtrl.text,
                                        );
                                    int kuantitas =
                                        int.tryParse(kuantitasCtrl.text) ?? 1;
                                    if (kuantitas <= 0) {
                                      Get.snackbar('Error', 'Kuantitas tidak boleh 0');
                                      return;
                                    }
                                    if (controller.bsSelectedCategory.value == 'Tent' && isPerMeter) {
                                      final p = double.tryParse(panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
                                      final l = double.tryParse(lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
                                      if (p <= 0 || l <= 0) {
                                        Get.snackbar('Error', 'Panjang dan Lebar tidak boleh 0');
                                        return;
                                      }
                                    }
                                    String? satuan = satuanCtrl.text.isEmpty
                                        ? null
                                        : satuanCtrl.text;
                                    controller.addItemToAcara(
                                      acaraId,
                                      selectedItemId!,
                                      hargaCollab,
                                      hargaPublish,
                                      kuantitas: kuantitas,
                                      satuan: satuan,
                                      catatanItem: catatanCtrl.text.isEmpty
                                          ? null
                                          : catatanCtrl.text,
                                    );
                                    Get.back();
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F3D68),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Simpan Item',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: EdgeInsets.only(
                  top: 24,
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pilih Paket Master',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: paketCtrl.paketList.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final paket = paketCtrl.paketList[index];
                        return ListTile(
                          title: Text(
                            paket.namaPaket,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Rp ${ThousandSeparatorFormatter.format(paket.hargaPaket)}',
                          ),
                          trailing: const Icon(
                            Icons.add_circle,
                            color: Color(0xFF0F3D68),
                          ),
                          onTap: () {
                            Get.back();
                            Get.defaultDialog(
                              title: 'Terapkan Paket?',
                              middleText:
                                  'Semua item dari ${paket.namaPaket} akan ditambahkan ke acara ini.',
                              textConfirm: 'Terapkan',
                              textCancel: 'Batal',
                              confirmTextColor: Colors.white,
                              onConfirm: () {
                                controller.explodePackageIntoAcara(
                                  acaraId,
                                  paket.id!,
                                );
                                Get.back();
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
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
                    Text('Total Dibayar: Rp ${ThousandSeparatorFormatter.format(controller.totalDibayar.value)}'),
                    if (sisa >= 0)
                      Text(
                        'Sisa: Rp ${ThousandSeparatorFormatter.format(sisa)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      )
                    else
                      Text(
                        'Lebih Bayar: Rp ${ThousandSeparatorFormatter.format(sisa.abs())}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                  ],
                );
              }),
            ),
            const Divider(height: 1),
            Expanded(
              child: Obx(() {
                if (controller.currentTerminList.isEmpty) {
                  return const Center(
                    child: Text('Belum ada riwayat pembayaran.'),
                  );
                }
                final sortedTermins = controller.currentTerminList.toList()
                  ..sort((a, b) => b.tanggalBayar.compareTo(a.tanggalBayar));
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: sortedTermins.length,
                  itemBuilder: (context, index) {
                    final termin = sortedTermins[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: ListTile(
                        title: Text(
                          termin.keterangan,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          DateFormatter.format(
                            termin.tanggalBayar.toIso8601String(),
                          ),
                        ),
                        trailing: Text(
                          '+ Rp ${ThousandSeparatorFormatter.format(termin.nominal)}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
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
                      ),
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
    final keteranganOptions = [
      'DP',
      'Termin 1',
      'Termin 2',
      'Termin 3',
      'Pelunasan',
      'Lainnya',
    ];
    String selectedKeterangan = 'DP';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    padding: EdgeInsets.only(
                      top: 24,
                      left: 16,
                      right: 16,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Tambah Pembayaran',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: nominalCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandSeparatorFormatter()],
                          decoration: _inputDecoration('Nominal'),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedKeterangan,
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          elevation: 4,
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Color(0xFF0F3D68),
                          ),
                          decoration: _inputDecoration('Keterangan'),
                          items: keteranganOptions
                              .map(
                                (k) => DropdownMenuItem(
                                  value: k,
                                  child: Text(
                                    k,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => selectedKeterangan = val);
                            }
                          },
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              int nominal = ThousandSeparatorFormatter.parse(
                                nominalCtrl.text.trim(),
                              );
                              if (nominal <= 0) {
                                Get.snackbar('Error', 'Nominal tidak valid');
                                return;
                              }

                              int sisa =
                                  totalBiaya - controller.totalDibayar.value;
                              if (nominal > sisa) {
                                Get.defaultDialog(
                                  title: 'Peringatan',
                                  middleText:
                                      'Nominal melebihi sisa tagihan. Lanjutkan?',
                                  textConfirm: 'Ya, Lanjutkan',
                                  textCancel: 'Batal',
                                  confirmTextColor: Colors.white,
                                  onConfirm: () {
                                    controller.addTermin(
                                      acaraId,
                                      nominal,
                                      selectedKeterangan,
                                    );
                                    Get.back(); // close dialog
                                    Get.back(); // close bottom sheet
                                  },
                                );
                              } else {
                                controller.addTermin(
                                  acaraId,
                                  nominal,
                                  selectedKeterangan,
                                );
                                Get.back();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F3D68),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Simpan Pembayaran',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _printPdf({required bool isInternal}) async {
    final acara = controller.currentAcara.value!;
    final klien = Get.find<KlienController>().klienList.firstWhereOrNull(
      (k) => k.id == acara.klienId,
    );
    if (klien == null) return;

    final itemCtrl = Get.find<ItemController>();
    final details = controller.currentDetailItems.toList();

    int urutanInvoice = controller.currentTerminList.length + 1;
    String autoInvoiceNo =
        'INV-${acara.id.toString().padLeft(3, '0')}-${urutanInvoice.toString().padLeft(2, '0')}';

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
  State<_InlineEditableItemTile> createState() =>
      _InlineEditableItemTileState();
}

class _InlineEditableItemTileState extends State<_InlineEditableItemTile> {
  bool _isEditing = false;
  late TextEditingController _beliCtrl;
  late TextEditingController _jualCtrl;
  late TextEditingController _kuantitasCtrl;
  late TextEditingController _satuanCtrl;
  late TextEditingController _catatanCtrl;

  late TextEditingController _panjangCtrl;
  late TextEditingController _lebarCtrl;
  bool _isPerMeter = false;

  @override
  void initState() {
    super.initState();
    _beliCtrl = TextEditingController(
      text: ThousandSeparatorFormatter.format(widget.detail.hargaCollab),
    );
    _jualCtrl = TextEditingController(
      text: ThousandSeparatorFormatter.format(widget.detail.hargaPublish),
    );
    _kuantitasCtrl = TextEditingController(
      text: widget.detail.kuantitas.toString(),
    );
    _satuanCtrl = TextEditingController(text: widget.detail.satuan ?? '');
    _catatanCtrl = TextEditingController(text: widget.detail.catatanItem ?? '');

    _panjangCtrl = TextEditingController();
    _lebarCtrl = TextEditingController();

    // Try to parse existing dimension from satuan if it's a Tent
    final vendor = Get.find<VendorController>().vendorList.firstWhereOrNull(
      (v) => v.namaVendor == widget.vendorName,
    );
    if (vendor?.kategori == 'Tent' && _satuanCtrl.text.contains('x')) {
      final parts = _satuanCtrl.text.split('x');
      if (parts.length == 2) {
        final p = double.tryParse(parts[0].trim().replaceAll(',', '.'));
        final l = double.tryParse(parts[1].trim().replaceAll(',', '.'));
        if (p != null && l != null) {
          _panjangCtrl.text = parts[0].trim();
          _lebarCtrl.text = parts[1].trim();
          final area = (p * l).ceil();
          if (widget.detail.kuantitas == area) {
            _isPerMeter = true;
          }
        }
      }
    }

    _panjangCtrl.addListener(_calculateLuas);
    _lebarCtrl.addListener(_calculateLuas);
  }

  void _calculateLuas() {
    if (_isPerMeter) {
      final p = double.tryParse(_panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final l = double.tryParse(_lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final area = (p * l).ceil();
      if (area > 0) _kuantitasCtrl.text = area.toString();
      _satuanCtrl.text = '${_panjangCtrl.text}x${_lebarCtrl.text}';
    }
  }

  @override
  void didUpdateWidget(covariant _InlineEditableItemTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      if (oldWidget.detail.hargaCollab != widget.detail.hargaCollab) {
        _beliCtrl.text = ThousandSeparatorFormatter.format(
          widget.detail.hargaCollab,
        );
      }
      if (oldWidget.detail.hargaPublish != widget.detail.hargaPublish) {
        _jualCtrl.text = ThousandSeparatorFormatter.format(
          widget.detail.hargaPublish,
        );
      }
      if (oldWidget.detail.kuantitas != widget.detail.kuantitas) {
        _kuantitasCtrl.text = widget.detail.kuantitas.toString();
      }
      if (oldWidget.detail.satuan != widget.detail.satuan) {
        _satuanCtrl.text = widget.detail.satuan ?? '';
      }
      if (oldWidget.detail.catatanItem != widget.detail.catatanItem) {
        _catatanCtrl.text = widget.detail.catatanItem ?? '';
      }
    }
  }

  @override
  void dispose() {
    _beliCtrl.dispose();
    _jualCtrl.dispose();
    _kuantitasCtrl.dispose();
    _satuanCtrl.dispose();
    _catatanCtrl.dispose();
    _panjangCtrl.dispose();
    _lebarCtrl.dispose();
    super.dispose();
  }

  void _save() {
    int beli = ThousandSeparatorFormatter.parse(_beliCtrl.text);
    int jual = ThousandSeparatorFormatter.parse(_jualCtrl.text);

    int kuantitas = int.tryParse(_kuantitasCtrl.text) ?? 1;
    if (kuantitas <= 0) {
      Get.snackbar('Error', 'Kuantitas tidak boleh 0');
      return;
    }
    final vendorKategori = Get.find<VendorController>()
        .vendorList
        .firstWhereOrNull((v) => v.namaVendor == widget.vendorName)
        ?.kategori;
    if (vendorKategori == 'Tent' && _isPerMeter) {
      final p = double.tryParse(_panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final l = double.tryParse(_lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
      if (p <= 0 || l <= 0) {
        Get.snackbar('Error', 'Panjang dan Lebar tidak boleh 0');
        return;
      }
    }
    String? satuan = _satuanCtrl.text.isEmpty ? null : _satuanCtrl.text;

    final updated = AcaraDetailItemModel(
      id: widget.detail.id,
      acaraId: widget.detail.acaraId,
      itemId: widget.detail.itemId,
      hargaDeal: jual, // Legacy sync
      hargaCollab: beli,
      hargaPublish: jual,
      kuantitas: kuantitas,
      satuan: satuan,
      catatanItem: _catatanCtrl.text.isEmpty ? null : _catatanCtrl.text,
    );
    widget.onSave(updated);
    setState(() {
      _isEditing = false;
    });
  }

  void _cancel() {
    _beliCtrl.text = ThousandSeparatorFormatter.format(
      widget.detail.hargaCollab,
    );
    _jualCtrl.text = ThousandSeparatorFormatter.format(
      widget.detail.hargaPublish,
    );
    _kuantitasCtrl.text = widget.detail.kuantitas.toString();
    _satuanCtrl.text = widget.detail.satuan ?? '';
    _catatanCtrl.text = widget.detail.catatanItem ?? '';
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
                  child: Text(
                    widget.itemName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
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
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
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
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                if (widget.detail.isPaketParent == true) {
                  return const SizedBox.shrink();
                }
                final vendor = Get.find<VendorController>().vendorList
                    .firstWhereOrNull((v) => v.namaVendor == widget.vendorName);
                final vendorKategori = vendor?.kategori ?? 'Lainnya';

                String labelKuantitas = 'Kuantitas';
                String labelSatuan = 'Satuan';

                if (vendorKategori == 'Tent') {
                  labelKuantitas = 'Jumlah Tenda';
                  labelSatuan = 'Ukuran (Cth: 6x10)';
                } else if (vendorKategori == 'Catering') {
                  labelKuantitas = 'Jumlah (Pax)';
                  labelSatuan = 'Satuan (Ketik: Pax)';
                }

                return Column(
                  children: [
                    if (vendorKategori == 'Tent') ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _panjangCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              decoration: const InputDecoration(
                                labelText: 'Panjang (m)',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _lebarCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              decoration: const InputDecoration(
                                labelText: 'Lebar (m)',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      CheckboxListTile(
                        title: const Text(
                          'Harga Meteran (Hitung Luas)',
                          style: TextStyle(fontSize: 14),
                        ),
                        value: _isPerMeter,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          setState(() {
                            _isPerMeter = val ?? false;
                            if (_isPerMeter) {
                              _calculateLuas();
                            } else {
                              _kuantitasCtrl.text = '1';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            controller: _kuantitasCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                            readOnly: _isPerMeter,
                            decoration: InputDecoration(
                              labelText: labelKuantitas,
                              border: const OutlineInputBorder(),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              isDense: true,
                              filled: _isPerMeter,
                              fillColor: _isPerMeter
                                  ? Colors.grey.shade200
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _satuanCtrl,
                            decoration: InputDecoration(
                              labelText: labelSatuan,
                              border: const OutlineInputBorder(),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _catatanCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Item (Opsional)',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Vendor: ${widget.vendorName}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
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

    String qtyDisplay = widget.detail.satuan?.isNotEmpty == true
        ? 'Qty: ${widget.detail.kuantitas} ${widget.detail.satuan}'
        : 'Qty: ${widget.detail.kuantitas}';

    return ListTile(
      title: Text(
        widget.itemName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Beli: $beliDisplay | Jual: $jualDisplay | $qtyDisplay'),
          Text(
            'Vendor: ${widget.vendorName}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          if (widget.detail.catatanItem != null &&
              widget.detail.catatanItem!.isNotEmpty)
            Text(
              widget.detail.catatanItem!,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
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
