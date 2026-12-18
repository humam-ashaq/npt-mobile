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
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/core/utils/pdf_generator.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_detail_item_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/termin_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';

class AcaraDetailPage extends StatefulWidget {
  const AcaraDetailPage({super.key});

  @override
  State<AcaraDetailPage> createState() => _AcaraDetailPageState();
}

class _AcaraDetailPageState extends State<AcaraDetailPage> {
  final AcaraController controller = Get.find<AcaraController>();
  late int acaraId;
  bool _isSummaryExpanded = false;

  final TextEditingController _marginCtrl = TextEditingController();
  final FocusNode _marginFocusNode = FocusNode();
  int? _syncedMarginValue;
  String? _syncedMarginType;
  bool _isMarginDirty = false;
  bool _isSyncingMargin = false;
  Future<void>? _pendingMarginSave;

  @override
  void initState() {
    super.initState();
    acaraId = Get.arguments as int;
    _marginFocusNode.addListener(_onMarginFocusChanged);
    _marginCtrl.addListener(_onMarginTextChanged);
    controller.loadAcaraDetail(acaraId);
  }

  @override
  void dispose() {
    _marginFocusNode.removeListener(_onMarginFocusChanged);
    _marginCtrl.removeListener(_onMarginTextChanged);
    _marginFocusNode.dispose();
    _marginCtrl.dispose();
    super.dispose();
  }

  void _syncMarginFieldIfNeeded(AcaraModel acara) {
    final int dbMargin = acara.marginWo ?? 0;
    if (_syncedMarginValue == dbMargin &&
        _syncedMarginType == acara.tipeMargin) {
      return;
    }
    if (_marginFocusNode.hasFocus) return;

    final formatted = ThousandSeparatorFormatter.format(dbMargin);
    _syncedMarginValue = dbMargin;
    _syncedMarginType = acara.tipeMargin;
    _isMarginDirty = false;
    _isSyncingMargin = true;
    _marginCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    _isSyncingMargin = false;
  }

  void _onMarginTextChanged() {
    if (_isSyncingMargin) return;
    final acara = controller.currentAcara.value;
    if (acara == null) return;
    final parsed = ThousandSeparatorFormatter.parse(_marginCtrl.text);
    final dirty = parsed != (acara.marginWo ?? 0);
    if (dirty != _isMarginDirty && mounted) {
      setState(() {
        _isMarginDirty = dirty;
      });
    }
  }

  void _onMarginFocusChanged() {
    if (!_marginFocusNode.hasFocus) {
      _flushMarginIfDirty();
    }
  }

  Future<void> _flushMarginIfDirty() {
    if (_pendingMarginSave != null) {
      return _pendingMarginSave!;
    }
    final acara = controller.currentAcara.value;
    if (acara == null) return Future.value();
    final parsed = ThousandSeparatorFormatter.parse(_marginCtrl.text);
    final saved = acara.marginWo ?? 0;
    if (parsed == saved) {
      if (_isMarginDirty && mounted) {
        setState(() {
          _isMarginDirty = false;
        });
      }
      return Future.value();
    }
    _syncedMarginValue = parsed;
    _syncedMarginType = acara.tipeMargin;
    if (mounted) {
      setState(() {
        _isMarginDirty = false;
      });
    }
    final future = controller.updateMargin(acaraId, parsed, acara.tipeMargin);
    _pendingMarginSave = future.whenComplete(() {
      _pendingMarginSave = null;
    });
    return _pendingMarginSave!;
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
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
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
                                            Text(
                                              Get.find<PengaturanWoController>()
                                                      .settings
                                                      .value
                                                      ?.namaDiskon ??
                                                  'Diskon Spesial',
                                            ),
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
                                        Builder(
                                          builder: (_) {
                                            final int dibayar =
                                                controller.totalDibayar.value;
                                            final int sisa =
                                                controller.hargaJualDeal.value -
                                                dibayar;
                                            return Column(
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    const Expanded(
                                                      child: Text(
                                                        'Total Dibayar',
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Flexible(
                                                      child: Text(
                                                        'Rp ${ThousandSeparatorFormatter.format(dibayar)}',
                                                        textAlign:
                                                            TextAlign.end,
                                                        style: TextStyle(
                                                          color: Colors
                                                              .green
                                                              .shade700,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        sisa >= 0
                                                            ? 'Sisa Tagihan'
                                                            : 'Lebih Bayar',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Flexible(
                                                      child: Text(
                                                        'Rp ${ThousandSeparatorFormatter.format(sisa.abs())}',
                                                        textAlign:
                                                            TextAlign.end,
                                                        style: TextStyle(
                                                          color: sisa <= 0
                                                              ? Colors
                                                                    .green
                                                                    .shade700
                                                              : Colors
                                                                    .orange
                                                                    .shade800,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            );
                                          },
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
                            vendorKategori: vendor?.kategori ?? 'Lainnya',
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
                        final pv = paketVendorCtrl.paketVendorList
                            .firstWhereOrNull(
                              (p) => p.id == detail.paketVendorRefId,
                            );
                        final int? resolvedVendorId =
                            itemMaster?.vendorId ?? pv?.vendorId;
                        final String qtyPart =
                            (detail.satuan != null && detail.satuan!.isNotEmpty)
                            ? '${detail.kuantitas} ${detail.satuan}'
                            : (detail.kuantitas > 1
                                  ? 'Qty: ${detail.kuantitas}'
                                  : '');
                        final String notePart =
                            detail.catatanItem?.trim() ?? '';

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
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  qtyPart.isNotEmpty
                                      ? '(Item Printilan) | $qtyPart'
                                      : '(Item Printilan)',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 13,
                                  ),
                                ),
                                if (notePart.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      'Catatan: $notePart',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Color(0xFF0F3D68),
                                    size: 20,
                                  ),
                                  tooltip: 'Edit Item Printilan',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: resolvedVendorId == null
                                      ? null
                                      : () => _showEditChildItemSheet(
                                          context,
                                          detail: detail,
                                          initialName:
                                              itemMaster?.namaItem ?? '',
                                          vendorId: resolvedVendorId,
                                        ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                  tooltip: 'Hapus Item Printilan',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    controller.removeItemFromAcara(
                                      detail.id!,
                                      acaraId,
                                    );
                                  },
                                ),
                              ],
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
                            vendorKategori: vendor?.kategori ?? 'Lainnya',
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
                    }),
                  ],
                );
              },
            );
          }

          _syncMarginFieldIfNeeded(acara);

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
                                final currentMargin =
                                    ThousandSeparatorFormatter.parse(
                                      _marginCtrl.text,
                                    );
                                _syncedMarginValue = currentMargin;
                                _syncedMarginType = val;
                                if (_isMarginDirty && mounted) {
                                  setState(() {
                                    _isMarginDirty = false;
                                  });
                                }
                                controller.updateMargin(
                                  acaraId,
                                  currentMargin,
                                  val,
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: TextField(
                            controller: _marginCtrl,
                            focusNode: _marginFocusNode,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [ThousandSeparatorFormatter()],
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            onSubmitted: (_) {
                              _marginFocusNode.unfocus();
                              _flushMarginIfDirty();
                            },
                          ),
                        ),
                        if (_isMarginDirty) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: 'Simpan Margin',
                            child: Material(
                              color: const Color(0xFF0F3D68),
                              borderRadius: BorderRadius.circular(8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  _marginFocusNode.unfocus();
                                  _flushMarginIfDirty();
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Simpan',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Margin otomatis tersimpan saat fokus keluar kolom, tekan Enter, atau tombol Simpan.',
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
      useSafeArea: true,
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
                      'Tambah ke Acara',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildOptionTile(
                      Icons.inventory,
                      'Tambah Paket WO',
                      'Pilih template paketan all-in dari WO',
                      () {
                        Navigator.of(ctx).pop();
                        _showPaketPicker(context);
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildOptionTile(
                      Icons.business_center,
                      'Tambah Layanan / Paket',
                      'Tambah layanan/paket vendor atau input custom',
                      () {
                        Navigator.of(ctx).pop();
                        _showUnifiedAddServiceSheet(context);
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

  void _showPaketPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _UnifiedAddPaketWoSheet(acaraId: acaraId),
    );
  }

  void _showUnifiedAddServiceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _UnifiedAddServiceSheet(acaraId: acaraId),
    );
  }

  void _showEditChildItemSheet(
    BuildContext context, {
    required AcaraDetailItemModel detail,
    required String initialName,
    required int vendorId,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditChildItemSheet(
        detail: detail,
        initialName: initialName,
        vendorId: vendorId,
      ),
    );
  }

  void _showEditAcaraForm(BuildContext context, AcaraModel acara) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditAcaraFormSheet(acara: acara),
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
                    Expanded(
                      child: Text(
                        'Total Dibayar: Rp ${ThousandSeparatorFormatter.format(controller.totalDibayar.value)}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: sisa >= 0
                          ? Text(
                              'Sisa: Rp ${ThousandSeparatorFormatter.format(sisa)}',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : Text(
                              'Lebih Bayar: Rp ${ThousandSeparatorFormatter.format(sisa.abs())}',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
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
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  termin.keterangan,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateFormatter.format(
                                    termin.tanggalBayar.toIso8601String(),
                                  ),
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '+ Rp ${ThousandSeparatorFormatter.format(termin.nominal)}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: Color(0xFF0F3D68),
                              size: 20,
                            ),
                            tooltip: 'Edit Pembayaran',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _showTerminForm(
                              context,
                              totalBiaya,
                              existingTermin: termin,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                              size: 20,
                            ),
                            tooltip: 'Hapus Pembayaran',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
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
                        ],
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
            onPressed: () => _showTerminForm(context, totalBiaya),
            child: const Icon(Icons.payment),
          ),
        ),
      ],
    );
  }

  void _showTerminForm(
    BuildContext context,
    int totalBiaya, {
    TerminModel? existingTermin,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TerminFormSheet(
        acaraId: acaraId,
        totalBiaya: totalBiaya,
        existingTermin: existingTermin,
      ),
    );
  }

  Future<void> _printPdf({required bool isInternal}) async {
    _marginFocusNode.unfocus();
    await _flushMarginIfDirty();

    final acara = controller.currentAcara.value;
    if (acara == null) return;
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

const List<String> _kIndonesianShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatDdMmmYyyy(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  return '$day ${_kIndonesianShortMonths[dt.month - 1]} ${dt.year}';
}

DateTime? _parseFlexibleAcaraDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final iso = DateTime.tryParse(trimmed);
  if (iso != null) return iso;

  // Handle 'dd MMM yyyy' / 'd MMM yyyy' (Indonesian or English month names)
  final spaceParts = trimmed.split(RegExp(r'\s+'));
  if (spaceParts.length == 3) {
    final day = int.tryParse(spaceParts[0]);
    final year = int.tryParse(spaceParts[2]);
    if (day != null && year != null) {
      final token = spaceParts[1].toLowerCase();
      const monthLookup = <String, int>{
        'jan': 1,
        'januari': 1,
        'january': 1,
        'feb': 2,
        'februari': 2,
        'february': 2,
        'mar': 3,
        'maret': 3,
        'march': 3,
        'apr': 4,
        'april': 4,
        'mei': 5,
        'may': 5,
        'jun': 6,
        'juni': 6,
        'june': 6,
        'jul': 7,
        'juli': 7,
        'july': 7,
        'agu': 8,
        'ags': 8,
        'agustus': 8,
        'aug': 8,
        'august': 8,
        'sep': 9,
        'sept': 9,
        'september': 9,
        'okt': 10,
        'oktober': 10,
        'oct': 10,
        'october': 10,
        'nov': 11,
        'november': 11,
        'des': 12,
        'desember': 12,
        'dec': 12,
        'december': 12,
      };
      final month = monthLookup[token];
      if (month != null && day >= 1 && day <= 31) {
        return DateTime(year, month, day);
      }
    }
  }

  // Handle 'dd-MM-yyyy'
  final dashParts = trimmed.split('-');
  if (dashParts.length == 3) {
    final day = int.tryParse(dashParts[0]);
    final month = int.tryParse(dashParts[1]);
    final year = int.tryParse(dashParts[2]);
    if (day != null &&
        month != null &&
        year != null &&
        year >= 1900 &&
        month >= 1 &&
        month <= 12 &&
        day >= 1 &&
        day <= 31) {
      return DateTime(year, month, day);
    }
  }

  return null;
}

String _formatTimeDot(TimeOfDay t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '$h.$m';
}

TimeOfDay? _parseFlexibleTimeToken(String raw) {
  final cleaned = raw
      .trim()
      .replaceAll(RegExp(r'\b(WIB|WITA|WIT)\b', caseSensitive: false), '')
      .trim();
  if (cleaned.isEmpty) return null;

  final match = RegExp(
    r'^(\d{1,2})[:.](\d{2})(?:\s*(AM|PM))?$',
    caseSensitive: false,
  ).firstMatch(cleaned);
  if (match == null) return null;

  int? hour = int.tryParse(match.group(1)!);
  final int? minute = int.tryParse(match.group(2)!);
  final String? period = match.group(3)?.toUpperCase();
  if (hour == null || minute == null || minute < 0 || minute > 59) return null;

  if (period != null) {
    if (hour < 1 || hour > 12) return null;
    if (period == 'AM') {
      hour = hour == 12 ? 0 : hour;
    } else {
      hour = hour == 12 ? 12 : hour + 12;
    }
  } else if (hour < 0 || hour > 23) {
    return null;
  }

  return TimeOfDay(hour: hour, minute: minute);
}

({TimeOfDay? start, TimeOfDay? end}) _parseWaktuRange(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return (start: null, end: null);
  }
  final parts = raw.split('-');
  if (parts.length >= 2) {
    final start = _parseFlexibleTimeToken(parts[0]);
    final end = _parseFlexibleTimeToken(parts[1]);
    return (start: start, end: end);
  }
  return (start: _parseFlexibleTimeToken(raw), end: null);
}

InputDecoration _buildSheetInputDecoration(String label, {String? hintText}) {
  return InputDecoration(
    labelText: label,
    hintText: hintText,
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

class _EditAcaraFormSheet extends StatefulWidget {
  final AcaraModel acara;

  const _EditAcaraFormSheet({required this.acara});

  @override
  State<_EditAcaraFormSheet> createState() => _EditAcaraFormSheetState();
}

class _EditAcaraFormSheetState extends State<_EditAcaraFormSheet> {
  final AcaraController _controller = Get.find<AcaraController>();

  late final TextEditingController _tanggalCtrl;
  late final TextEditingController _waktuCtrl;
  late final TextEditingController _tempatCtrl;
  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = _parseFlexibleAcaraDate(widget.acara.tanggalAcara);
    final initialDateText = _selectedDate != null
        ? _formatDdMmmYyyy(_selectedDate!)
        : widget.acara.tanggalAcara;
    _tanggalCtrl = TextEditingController(text: initialDateText);

    final parsedRange = _parseWaktuRange(widget.acara.waktuAcara);
    _startTime = parsedRange.start;
    _endTime = parsedRange.end;
    _waktuCtrl = TextEditingController(text: widget.acara.waktuAcara ?? '');
    _tempatCtrl = TextEditingController(text: widget.acara.tempatAcara ?? '');
  }

  @override
  void dispose() {
    _tanggalCtrl.dispose();
    _waktuCtrl.dispose();
    _tempatCtrl.dispose();
    super.dispose();
  }

  void _syncWaktuTextFromPickers() {
    if (_startTime != null && _endTime != null) {
      _waktuCtrl.text =
          '${_formatTimeDot(_startTime!)} - ${_formatTimeDot(_endTime!)} WIB';
    } else if (_startTime != null) {
      _waktuCtrl.text = '${_formatTimeDot(_startTime!)} WIB';
    } else if (_endTime != null) {
      _waktuCtrl.text = '${_formatTimeDot(_endTime!)} WIB';
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _tanggalCtrl.text = _formatDdMmmYyyy(picked);
      });
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 7, minute: 0),
      helpText: 'PILIH JAM MULAI',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startTime = picked;
      _syncWaktuTextFromPickers();
    });
    if (_endTime == null) {
      await _pickEndTime();
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? const TimeOfDay(hour: 14, minute: 0),
      helpText: 'PILIH JAM SELESAI',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endTime = picked;
      _startTime ??= const TimeOfDay(hour: 7, minute: 0);
      _syncWaktuTextFromPickers();
    });
  }

  Future<void> _onSave() async {
    if (_isSaving) return;
    final tgl = _tanggalCtrl.text.trim();
    if (tgl.isEmpty) {
      if (Get.overlayContext != null) {
        Get.snackbar('Validasi', 'Tanggal acara tidak boleh kosong.');
      }
      return;
    }

    setState(() => _isSaving = true);
    await _controller.updateAcara(
      widget.acara.id!,
      widget.acara.klienId,
      tgl,
      waktuAcara: _waktuCtrl.text.trim().isEmpty
          ? null
          : _waktuCtrl.text.trim(),
      tempatAcara: _tempatCtrl.text.trim().isEmpty
          ? null
          : _tempatCtrl.text.trim(),
      masterPaketId: widget.acara.masterPaketId,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: AnimatedPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Edit Informasi Acara',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _tanggalCtrl,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: _buildSheetInputDecoration('Tanggal Acara')
                        .copyWith(
                          suffixIcon: const Icon(
                            Icons.calendar_today,
                            color: Color(0xFF0F3D68),
                          ),
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickStartTime,
                          icon: const Icon(Icons.access_time, size: 18),
                          label: Text(
                            _startTime != null
                                ? 'Mulai: ${_formatTimeDot(_startTime!)}'
                                : 'Jam Mulai',
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0F3D68),
                            side: BorderSide(color: Colors.grey.shade300),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickEndTime,
                          icon: const Icon(Icons.access_time_filled, size: 18),
                          label: Text(
                            _endTime != null
                                ? 'Selesai: ${_formatTimeDot(_endTime!)}'
                                : 'Jam Selesai',
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0F3D68),
                            side: BorderSide(color: Colors.grey.shade300),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _waktuCtrl,
                    decoration: _buildSheetInputDecoration(
                      'Waktu Acara',
                      hintText: 'Contoh: 08.00 - 14.00 WIB',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _tempatCtrl,
                    decoration: _buildSheetInputDecoration('Tempat Acara'),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3D68),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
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
  }
}

class _TerminFormSheet extends StatefulWidget {
  final int acaraId;
  final int totalBiaya;
  final TerminModel? existingTermin;

  const _TerminFormSheet({
    required this.acaraId,
    required this.totalBiaya,
    this.existingTermin,
  });

  @override
  State<_TerminFormSheet> createState() => _TerminFormSheetState();
}

class _TerminFormSheetState extends State<_TerminFormSheet> {
  static const List<String> _presetKeterangan = [
    'DP',
    'Termin 1',
    'Termin 2',
    'Termin 3',
    'Pelunasan',
    'Lainnya',
  ];

  final AcaraController _controller = Get.find<AcaraController>();

  late final TextEditingController _nominalCtrl;
  late final TextEditingController _tanggalCtrl;
  late final TextEditingController _customKeteranganCtrl;
  late DateTime _selectedDate;
  late String _selectedKeterangan;
  bool _isSaving = false;

  bool get _isEdit => widget.existingTermin != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTermin;
    _nominalCtrl = TextEditingController(
      text: existing != null
          ? ThousandSeparatorFormatter.format(existing.nominal)
          : '',
    );
    _selectedDate = existing?.tanggalBayar ?? DateTime.now();
    _tanggalCtrl = TextEditingController(text: _formatDdMmmYyyy(_selectedDate));

    if (existing == null) {
      _selectedKeterangan = 'DP';
      _customKeteranganCtrl = TextEditingController();
    } else if (_presetKeterangan.contains(existing.keterangan) &&
        existing.keterangan != 'Lainnya') {
      _selectedKeterangan = existing.keterangan;
      _customKeteranganCtrl = TextEditingController();
    } else {
      _selectedKeterangan = 'Lainnya';
      _customKeteranganCtrl = TextEditingController(text: existing.keterangan);
    }
  }

  @override
  void dispose() {
    _nominalCtrl.dispose();
    _tanggalCtrl.dispose();
    _customKeteranganCtrl.dispose();
    super.dispose();
  }

  void _notify(String title, String message) {
    if (Get.overlayContext != null) {
      Get.snackbar(title, message);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
          _selectedDate.second,
        );
        _tanggalCtrl.text = _formatDdMmmYyyy(_selectedDate);
      });
    }
  }

  Future<void> _commitSave(int nominal, String keterangan) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    if (_isEdit) {
      await _controller.updateTermin(
        TerminModel(
          id: widget.existingTermin!.id,
          acaraId: widget.acaraId,
          nominal: nominal,
          tanggalBayar: _selectedDate,
          keterangan: keterangan,
        ),
      );
    } else {
      await _controller.addTermin(
        widget.acaraId,
        nominal,
        keterangan,
        tanggalBayar: _selectedDate,
      );
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.of(context).pop();
  }

  Future<void> _onSubmit() async {
    if (_isSaving) return;
    final int nominal = ThousandSeparatorFormatter.parse(
      _nominalCtrl.text.trim(),
    );
    if (nominal <= 0) {
      _notify('Error', 'Nominal tidak valid');
      return;
    }

    final String finalKeterangan = _selectedKeterangan == 'Lainnya'
        ? _customKeteranganCtrl.text.trim()
        : _selectedKeterangan;
    if (finalKeterangan.isEmpty) {
      _notify('Validasi', 'Tulis keterangan pembayaran terlebih dahulu.');
      return;
    }

    final int paidExcludingEdited =
        _controller.totalDibayar.value - (widget.existingTermin?.nominal ?? 0);
    final int sisa = widget.totalBiaya - paidExcludingEdited;

    if (nominal > sisa) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Peringatan'),
          content: const Text('Nominal melebihi sisa tagihan. Lanjutkan?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3D68),
                foregroundColor: Colors.white,
              ),
              child: const Text('Ya, Lanjutkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    await _commitSave(nominal, finalKeterangan);
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: AnimatedPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isEdit ? 'Edit Pembayaran' : 'Tambah Pembayaran',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nominalCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandSeparatorFormatter()],
                    decoration: _buildSheetInputDecoration('Nominal'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _tanggalCtrl,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: _buildSheetInputDecoration('Tanggal Bayar')
                        .copyWith(
                          suffixIcon: const Icon(
                            Icons.calendar_today,
                            color: Color(0xFF0F3D68),
                          ),
                        ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedKeterangan,
                    dropdownColor: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    elevation: 4,
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: Color(0xFF0F3D68),
                    ),
                    decoration: _buildSheetInputDecoration('Keterangan'),
                    items: _presetKeterangan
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
                        setState(() => _selectedKeterangan = val);
                      }
                    },
                  ),
                  if (_selectedKeterangan == 'Lainnya') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _customKeteranganCtrl,
                      decoration: _buildSheetInputDecoration(
                        'Keterangan Pembayaran',
                        hintText: 'Tulis keterangan pembayaran...',
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _onSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3D68),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEdit ? 'Simpan Perubahan' : 'Simpan Pembayaran',
                            style: const TextStyle(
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
  }
}

class _EditChildItemSheet extends StatefulWidget {
  final AcaraDetailItemModel detail;
  final String initialName;
  final int vendorId;

  const _EditChildItemSheet({
    required this.detail,
    required this.initialName,
    required this.vendorId,
  });

  @override
  State<_EditChildItemSheet> createState() => _EditChildItemSheetState();
}

class _EditChildItemSheetState extends State<_EditChildItemSheet> {
  final AcaraController _controller = Get.find<AcaraController>();

  late final TextEditingController _namaCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _satuanCtrl;
  late final TextEditingController _catatanCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.initialName);
    _qtyCtrl = TextEditingController(text: widget.detail.kuantitas.toString());
    _satuanCtrl = TextEditingController(text: widget.detail.satuan ?? '');
    _catatanCtrl = TextEditingController(text: widget.detail.catatanItem ?? '');
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _qtyCtrl.dispose();
    _satuanCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (_isSaving) return;
    final trimmedName = _namaCtrl.text.trim();
    if (trimmedName.isEmpty) {
      if (Get.overlayContext != null) {
        Get.snackbar('Validasi', 'Nama item tidak boleh kosong.');
      }
      return;
    }
    final int qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      if (Get.overlayContext != null) {
        Get.snackbar('Validasi', 'Kuantitas harus lebih dari 0.');
      }
      return;
    }

    setState(() => _isSaving = true);
    final ok = await _controller.updatePaketChildItemInAcara(
      existingDetail: widget.detail,
      vendorId: widget.vendorId,
      newItemName: trimmedName,
      kuantitas: qty,
      satuan: _satuanCtrl.text.trim().isEmpty ? null : _satuanCtrl.text.trim(),
      catatanItem: _catatanCtrl.text.trim().isEmpty
          ? null
          : _catatanCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: AnimatedPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Edit Item Printilan',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Perubahan hanya berlaku untuk acara ini dan tidak mengubah template paket.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _namaCtrl,
                    decoration: _buildSheetInputDecoration('Nama Item'),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _qtyCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _buildSheetInputDecoration('Kuantitas'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _satuanCtrl,
                          decoration: _buildSheetInputDecoration(
                            'Satuan (Opsional)',
                            hintText: 'Pax, Unit, m, dll',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _catatanCtrl,
                    maxLines: 2,
                    decoration: _buildSheetInputDecoration(
                      'Catatan Item (Opsional)',
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F3D68),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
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
  }
}

class _DraftItemEntry {
  final int? existingItemId;
  final TextEditingController nameCtrl;
  final FocusNode focusNode;
  final bool isExistingFromPaket;
  bool isIncluded;
  final int kuantitas;
  final String? satuan;

  _DraftItemEntry({
    this.existingItemId,
    String initialName = '',
    this.isExistingFromPaket = false,
    this.isIncluded = true,
    this.kuantitas = 1,
    this.satuan,
  }) : nameCtrl = TextEditingController(text: initialName),
       focusNode = FocusNode();

  void dispose() {
    nameCtrl.dispose();
    focusNode.dispose();
  }
}

class _UnifiedAddPaketWoSheet extends StatefulWidget {
  final int acaraId;

  const _UnifiedAddPaketWoSheet({required this.acaraId});

  @override
  State<_UnifiedAddPaketWoSheet> createState() =>
      _UnifiedAddPaketWoSheetState();
}

class _UnifiedAddPaketWoSheetState extends State<_UnifiedAddPaketWoSheet> {
  static const int _kCustomPaketWoId = -1;

  final AcaraController _acaraCtrl = Get.find<AcaraController>();
  final PaketController _paketCtrl = Get.find<PaketController>();

  final ScrollController _mainScrollCtrl = ScrollController();
  final ScrollController _subFormScrollCtrl = ScrollController();
  final TextEditingController _namaPaketWoCtrl = TextEditingController();

  int? _selectedPaketWoId;
  bool _isAddingVendorPackage = false;
  bool _isLoadingPreview = false;
  bool _isSubmitting = false;
  int _previewLoadToken = 0;

  List<Map<String, dynamic>> _previewPaketVendors = [];
  List<Map<String, dynamic>> _previewLegacyItems = [];
  final List<UnifiedServiceDraft> _stagedDrafts = [];

  bool get _isCustomMode => _selectedPaketWoId == _kCustomPaketWoId;

  @override
  void initState() {
    super.initState();
    if (_paketCtrl.paketList.isEmpty) {
      _selectedPaketWoId = _kCustomPaketWoId;
    }
  }

  @override
  void dispose() {
    _mainScrollCtrl.dispose();
    _subFormScrollCtrl.dispose();
    _namaPaketWoCtrl.dispose();
    super.dispose();
  }

  void _notify(String title, String message) {
    if (Get.overlayContext != null) {
      Get.snackbar(title, message);
    }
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

  void _switchToAddVendorPackageView() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isAddingVendorPackage = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_subFormScrollCtrl.hasClients) {
        _subFormScrollCtrl.jumpTo(0);
      }
    });
  }

  void _returnToMainView({UnifiedServiceDraft? addedDraft}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (addedDraft != null) {
        _stagedDrafts.add(addedDraft);
      }
      _isAddingVendorPackage = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_mainScrollCtrl.hasClients) {
        _mainScrollCtrl.jumpTo(0);
      }
    });
  }

  Future<void> _onSelectExistingPaketWo(int paketId) async {
    final token = ++_previewLoadToken;
    setState(() {
      _selectedPaketWoId = paketId;
      _isLoadingPreview = true;
      _previewPaketVendors = [];
      _previewLegacyItems = [];
    });

    final results = await Future.wait([
      DbHelper.instance.getPaketVendorJoined(paketId),
      DbHelper.instance.getPaketItemsJoined(paketId),
    ]);
    if (!mounted || token != _previewLoadToken) return;

    setState(() {
      _previewPaketVendors = results[0];
      _previewLegacyItems = results[1];
      _isLoadingPreview = false;
    });
  }

  Future<void> _onApplyExistingPaketWo() async {
    if (_isSubmitting || _selectedPaketWoId == null || _isCustomMode) return;
    final paket = _paketCtrl.paketList.firstWhereOrNull(
      (p) => p.id == _selectedPaketWoId,
    );
    if (paket == null) return;

    setState(() {
      _isSubmitting = true;
    });

    await _acaraCtrl.explodePackageIntoAcara(widget.acaraId, paket.id!);

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });
    Navigator.of(context).pop();
    _notify(
      'Berhasil',
      'Paket "${paket.namaPaket}" berhasil diterapkan ke acara.',
    );
  }

  Future<void> _onSaveAndApplyCustomPaketWo() async {
    if (_isSubmitting) return;

    final trimmedNama = _namaPaketWoCtrl.text.trim();
    if (trimmedNama.isEmpty) {
      _notify('Validasi', 'Nama Paket WO tidak boleh kosong.');
      return;
    }
    if (_stagedDrafts.isEmpty) {
      _notify(
        'Validasi',
        'Minimal tambahkan 1 Paket Vendor ke dalam Paket WO.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final ok = await _acaraCtrl.createAndApplyCustomPaketWo(
      acaraId: widget.acaraId,
      namaPaketWo: trimmedNama,
      drafts: List<UnifiedServiceDraft>.unmodifiable(_stagedDrafts),
    );

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });

    if (ok) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildModeAPreviewSection() {
    final selectedPaket = _paketCtrl.paketList.firstWhereOrNull(
      (p) => p.id == _selectedPaketWoId,
    );
    if (selectedPaket == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Rincian Isi Paket WO',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF0F3D68),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Rp ${ThousandSeparatorFormatter.format(selectedPaket.hargaPaket)}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              if (_isLoadingPreview)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (_previewPaketVendors.isEmpty &&
                  _previewLegacyItems.isEmpty)
                Text(
                  'Template Paket WO ini belum memiliki isi layanan.',
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade600,
                  ),
                )
              else ...[
                ..._previewPaketVendors.map((pv) {
                  final pvId = pv['paket_vendor_id'] as int;
                  final alreadyInAcara = _acaraCtrl.isPaketVendorInCurrentAcara(
                    pvId,
                  );
                  final kat = (pv['vendor_kategori'] as String?) ?? '';
                  final prefix = kat.isNotEmpty ? '[$kat] ' : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.business_center_outlined,
                          size: 16,
                          color: Color(0xFF0F3D68),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$prefix${pv['nama_paket_vendor'] ?? '-'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Vendor: ${pv['vendor_name'] ?? '-'} • Jual: Rp ${ThousandSeparatorFormatter.format((pv['harga_publish'] as int?) ?? 0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (alreadyInAcara)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Sudah ada',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.orange.shade900,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                ..._previewLegacyItems.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.category_outlined,
                          size: 16,
                          color: Colors.blueGrey,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item['nama_item'] ?? '-'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Vendor: ${item['vendor_name'] ?? '-'} • Jual: Rp ${ThousandSeparatorFormatter.format((item['harga_publish'] as int?) ?? 0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _onApplyExistingPaketWo,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3D68),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Terapkan ke Acara',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeBCustomBuilderSection() {
    final totalCollab = _stagedDrafts.fold<int>(
      0,
      (sum, d) => sum + d.subtotalCollab,
    );
    final totalPublish = _stagedDrafts.fold<int>(
      0,
      (sum, d) => sum + d.subtotalPublish,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _namaPaketWoCtrl,
          decoration: _inputDecoration('Nama Paket WO Baru'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Daftar Paket Vendor dalam Paket WO',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        if (_stagedDrafts.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              'Belum ada Paket Vendor di dalam Paket WO ini. Tekan "+ Tambah Paket Vendor" untuk memilih atau membuat baru.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          )
        else
          ...List.generate(_stagedDrafts.length, (index) {
            final draft = _stagedDrafts[index];
            final qtyLabel = (draft.satuan != null && draft.satuan!.isNotEmpty)
                ? ' • ${draft.kuantitas} ${draft.satuan}'
                : (draft.kuantitas > 1 ? ' • Qty: ${draft.kuantitas}' : '');
            final itemCountLabel = draft.draftItems.isNotEmpty
                ? ' • ${draft.draftItems.length} item'
                : '';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '[${draft.kategori}] ${draft.displayPaketName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (draft.isCustomPaket) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Baru',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F3D68),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Vendor: ${draft.displayVendorName}$itemCountLabel$qtyLabel',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Beli: Rp ${ThousandSeparatorFormatter.format(draft.subtotalCollab)} | Jual: Rp ${ThousandSeparatorFormatter.format(draft.subtotalPublish)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: Colors.red,
                    ),
                    tooltip: 'Hapus Paket Vendor',
                    onPressed: () {
                      setState(() {
                        _stagedDrafts.removeAt(index);
                      });
                    },
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _switchToAddVendorPackageView,
          icon: const Icon(Icons.add_circle_outline, size: 18),
          label: const Text(
            '+ Tambah Paket Vendor',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF0F3D68),
            side: const BorderSide(color: Color(0xFF0F3D68)),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        if (_stagedDrafts.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade100),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Modal (Collab):',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Rp ${ThousandSeparatorFormatter.format(totalCollab)}',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Harga Paket WO (Publish):',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Rp ${ThousandSeparatorFormatter.format(totalPublish)}',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _onSaveAndApplyCustomPaketWo,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3D68),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Simpan & Terapkan ke Acara',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final disallowedIds = _stagedDrafts
        .where((d) => d.existingPaketVendorId != null)
        .map((d) => d.existingPaketVendorId!)
        .toSet();

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: AnimatedPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: _isAddingVendorPackage
                ? SingleChildScrollView(
                    key: const ValueKey('paketWoSubFormScroll'),
                    controller: _subFormScrollCtrl,
                    child: _UnifiedServiceFormBody(
                      acaraId: widget.acaraId,
                      title: 'Tambah Paket Vendor ke Paket WO',
                      submitLabel: 'Tambahkan ke Paket WO',
                      onBack: () => _returnToMainView(),
                      disallowedExistingPaketVendorIds: disallowedIds,
                      onDraftSubmitted: (draft) =>
                          _returnToMainView(addedDraft: draft),
                    ),
                  )
                : SingleChildScrollView(
                    key: const ValueKey('paketWoMainScroll'),
                    controller: _mainScrollCtrl,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Tambah Paket WO',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Obx(() {
                          final pakets = _paketCtrl.paketList;
                          final isDbEmpty = pakets.isEmpty;
                          final validSelected =
                              (_selectedPaketWoId == _kCustomPaketWoId ||
                                  (_selectedPaketWoId != null &&
                                      pakets.any(
                                        (p) => p.id == _selectedPaketWoId,
                                      )))
                              ? _selectedPaketWoId
                              : (isDbEmpty ? _kCustomPaketWoId : null);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isDbEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  margin: const EdgeInsets.only(bottom: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.blue.shade200,
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 18,
                                        color: Color(0xFF0F3D68),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Belum ada Paket WO di database. Buat Paket WO baru di bawah untuk menyimpan otomatis & menerapkan ke acara ini.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF0F3D68),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              DropdownButtonFormField<int>(
                                value: validSelected,
                                isExpanded: true,
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                elevation: 4,
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: Color(0xFF0F3D68),
                                ),
                                decoration: _inputDecoration('Pilih Paket WO'),
                                items: [
                                  ...pakets.map(
                                    (p) => DropdownMenuItem<int>(
                                      value: p.id,
                                      child: Text(
                                        '${p.namaPaket} (Rp ${ThousandSeparatorFormatter.format(p.hargaPaket)})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const DropdownMenuItem<int>(
                                    value: _kCustomPaketWoId,
                                    child: Text(
                                      '+ Custom (Buat Paket WO Baru)',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F3D68),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == null) return;
                                  if (val == _kCustomPaketWoId) {
                                    setState(() {
                                      _previewLoadToken++;
                                      _isLoadingPreview = false;
                                      _selectedPaketWoId = _kCustomPaketWoId;
                                    });
                                  } else {
                                    _onSelectExistingPaketWo(val);
                                  }
                                },
                              ),
                            ],
                          );
                        }),
                        const SizedBox(height: 16),
                        if (_isCustomMode)
                          _buildModeBCustomBuilderSection()
                        else if (_selectedPaketWoId != null)
                          _buildModeAPreviewSection()
                        else
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Silakan pilih Paket WO yang tersedia atau buat Paket WO baru.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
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
  }
}

class _UnifiedAddServiceSheet extends StatelessWidget {
  final int acaraId;

  const _UnifiedAddServiceSheet({required this.acaraId});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: AnimatedPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: SingleChildScrollView(
              child: _UnifiedServiceFormBody(
                acaraId: acaraId,
                title: 'Tambah Layanan / Paket',
                submitLabel: 'Simpan Layanan',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnifiedServiceFormBody extends StatefulWidget {
  final int acaraId;
  final String title;
  final String submitLabel;
  final VoidCallback? onBack;
  final Set<int> disallowedExistingPaketVendorIds;
  final ValueChanged<UnifiedServiceDraft>? onDraftSubmitted;

  const _UnifiedServiceFormBody({
    required this.acaraId,
    required this.title,
    required this.submitLabel,
    this.onBack,
    this.disallowedExistingPaketVendorIds = const {},
    this.onDraftSubmitted,
  });

  @override
  State<_UnifiedServiceFormBody> createState() =>
      _UnifiedServiceFormBodyState();
}

class _UnifiedServiceFormBodyState extends State<_UnifiedServiceFormBody> {
  static const String _kCustomOption = '__CUSTOM__';
  static const int _kCustomId = -1;

  final AcaraController _acaraCtrl = Get.find<AcaraController>();
  final VendorController _vendorCtrl = Get.find<VendorController>();
  final PaketVendorController _paketVendorCtrl =
      Get.find<PaketVendorController>();

  String? _selectedKategori;
  int? _selectedVendorId;
  int? _selectedPaketVendorId;

  final TextEditingController _customKategoriCtrl = TextEditingController();
  final TextEditingController _customVendorCtrl = TextEditingController();
  final TextEditingController _customPaketCtrl = TextEditingController();

  final TextEditingController _hargaCollabCtrl = TextEditingController();
  final TextEditingController _hargaPublishCtrl = TextEditingController();
  final TextEditingController _kuantitasCtrl = TextEditingController(text: '1');
  final TextEditingController _satuanCtrl = TextEditingController();
  final TextEditingController _catatanCtrl = TextEditingController();

  final TextEditingController _panjangCtrl = TextEditingController();
  final TextEditingController _lebarCtrl = TextEditingController();
  bool _isPerMeter = false;

  final List<_DraftItemEntry> _customItemRows = [];
  final List<_DraftItemEntry> _dbPaketItems = [];
  final List<_DraftItemEntry> _extraEventItemRows = [];

  bool _isLoadingPaketItems = false;
  bool _isSaving = false;
  int _paketLoadToken = 0;

  bool get _isDraftMode => widget.onDraftSubmitted != null;
  bool get _isKategoriCustom => _selectedKategori == _kCustomOption;
  bool get _isVendorCustom =>
      _isKategoriCustom || _selectedVendorId == _kCustomId;
  bool get _isPaketCustom =>
      _isVendorCustom || _selectedPaketVendorId == _kCustomId;

  String get _effectiveKategori => _isKategoriCustom
      ? _customKategoriCtrl.text.trim()
      : (_selectedKategori ?? '');

  bool get _isTentCategory {
    final cat = _effectiveKategori.toLowerCase();
    return cat == 'tent' || cat == 'tenda';
  }

  bool get _isCateringCategory =>
      _effectiveKategori.toLowerCase() == 'catering';

  void _notify(String title, String message) {
    if (Get.overlayContext != null) {
      Get.snackbar(title, message);
    }
  }

  @override
  void initState() {
    super.initState();
    _customItemRows.add(_DraftItemEntry());
    _customKategoriCtrl.addListener(_onCustomKategoriTextChanged);
    _panjangCtrl.addListener(_calculateLuas);
    _lebarCtrl.addListener(_calculateLuas);
  }

  void _onCustomKategoriTextChanged() {
    if (!_isKategoriCustom) return;
    if (!_isTentCategory && _isPerMeter) {
      _isPerMeter = false;
      _kuantitasCtrl.text = '1';
    }
    if (mounted) setState(() {});
  }

  void _calculateLuas() {
    if (_isPerMeter && _isTentCategory) {
      final p = double.tryParse(_panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final l = double.tryParse(_lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final area = (p * l).ceil();
      if (area > 0) _kuantitasCtrl.text = area.toString();
      _satuanCtrl.text = '${_panjangCtrl.text}x${_lebarCtrl.text}';
    }
  }

  void _clearDraftList(
    List<_DraftItemEntry> list, {
    bool deferDispose = false,
  }) {
    if (list.isEmpty) return;
    final removed = List<_DraftItemEntry>.from(list);
    list.clear();
    if (deferDispose) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final entry in removed) {
          entry.dispose();
        }
      });
    } else {
      for (final entry in removed) {
        entry.dispose();
      }
    }
  }

  void _resetCustomItemsToSingleEmpty() {
    _clearDraftList(_customItemRows, deferDispose: true);
    _clearDraftList(_dbPaketItems, deferDispose: true);
    _clearDraftList(_extraEventItemRows, deferDispose: true);
    _customItemRows.add(_DraftItemEntry());
  }

  @override
  void dispose() {
    _customKategoriCtrl.dispose();
    _customVendorCtrl.dispose();
    _customPaketCtrl.dispose();
    _hargaCollabCtrl.dispose();
    _hargaPublishCtrl.dispose();
    _kuantitasCtrl.dispose();
    _satuanCtrl.dispose();
    _catatanCtrl.dispose();
    _panjangCtrl.dispose();
    _lebarCtrl.dispose();
    _clearDraftList(_customItemRows);
    _clearDraftList(_dbPaketItems);
    _clearDraftList(_extraEventItemRows);
    super.dispose();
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

  Future<void> _onSelectExistingPaket(int paketId) async {
    final token = ++_paketLoadToken;
    final paket = _paketVendorCtrl.paketVendorList.firstWhereOrNull(
      (p) => p.id == paketId,
    );

    setState(() {
      _selectedPaketVendorId = paketId;
      _customPaketCtrl.clear();
      _hargaCollabCtrl.text = ThousandSeparatorFormatter.format(
        paket?.hargaCollab ?? 0,
      );
      _hargaPublishCtrl.text = ThousandSeparatorFormatter.format(
        paket?.hargaPublish ?? 0,
      );
      _clearDraftList(_dbPaketItems, deferDispose: true);
      _clearDraftList(_extraEventItemRows, deferDispose: true);
      _isLoadingPaketItems = true;
    });

    final rows = await DbHelper.instance.getPaketVendorItemsJoined(paketId);
    if (!mounted || token != _paketLoadToken) return;

    setState(() {
      _clearDraftList(_dbPaketItems, deferDispose: true);
      for (final r in rows) {
        _dbPaketItems.add(
          _DraftItemEntry(
            existingItemId: r['item_id'] as int?,
            initialName: (r['nama_item'] as String?) ?? '',
            isExistingFromPaket: true,
            isIncluded: true,
            kuantitas: (r['kuantitas'] as int?) ?? 1,
            satuan: r['satuan'] as String?,
          ),
        );
      }
      _isLoadingPaketItems = false;
    });
  }

  void _focusAndScrollToEntry(_DraftItemEntry entry) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stillPresent =
          _customItemRows.contains(entry) ||
          _extraEventItemRows.contains(entry);
      if (!stillPresent) return;

      entry.focusNode.requestFocus();
      final fieldContext = entry.focusNode.context;
      if (fieldContext != null && fieldContext.mounted) {
        Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  void _addCustomItemRow() {
    final newEntry = _DraftItemEntry();
    setState(() {
      _customItemRows.add(newEntry);
    });
    _focusAndScrollToEntry(newEntry);
  }

  void _removeCustomItemRow(int index) {
    if (index <= 0 || index >= _customItemRows.length) return;
    late final _DraftItemEntry removed;
    setState(() {
      removed = _customItemRows.removeAt(index);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      removed.dispose();
    });
  }

  void _addExtraEventItemRow() {
    final newEntry = _DraftItemEntry();
    setState(() {
      _extraEventItemRows.add(newEntry);
    });
    _focusAndScrollToEntry(newEntry);
  }

  void _removeExtraEventItemRow(int index) {
    if (index < 0 || index >= _extraEventItemRows.length) return;
    late final _DraftItemEntry removed;
    setState(() {
      removed = _extraEventItemRows.removeAt(index);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      removed.dispose();
    });
  }

  Future<void> _onSave() async {
    if (_isSaving) return;

    // 1. Validate Category
    if (_selectedKategori == null) {
      _notify('Validasi', 'Silakan pilih Kategori Vendor');
      return;
    }
    final resolvedKategori = _effectiveKategori;
    if (resolvedKategori.isEmpty) {
      _notify('Validasi', 'Nama Kategori baru tidak boleh kosong');
      return;
    }

    // 2. Validate Vendor
    if (!_isVendorCustom && _selectedVendorId == null) {
      _notify('Validasi', 'Silakan pilih Nama Vendor');
      return;
    }
    final customVendorName = _customVendorCtrl.text.trim();
    if (_isVendorCustom && customVendorName.isEmpty) {
      _notify('Validasi', 'Nama Vendor baru tidak boleh kosong');
      return;
    }

    // 3. Validate Paket
    if (!_isPaketCustom && _selectedPaketVendorId == null) {
      _notify('Validasi', 'Silakan pilih Nama Paket');
      return;
    }
    final customPaketName = _customPaketCtrl.text.trim();
    if (_isPaketCustom && customPaketName.isEmpty) {
      _notify('Validasi', 'Nama Paket baru tidak boleh kosong');
      return;
    }

    // 4. Duplicate PaketVendor checks
    if (!_isPaketCustom && _selectedPaketVendorId != null) {
      if (_isDraftMode) {
        if (widget.disallowedExistingPaketVendorIds.contains(
          _selectedPaketVendorId!,
        )) {
          _notify(
            'Paket Sudah Ditambahkan',
            'Paket Vendor ini sudah ada di dalam daftar Paket WO yang sedang dibuat.',
          );
          return;
        }
      } else if (_acaraCtrl.isPaketVendorInCurrentAcara(
        _selectedPaketVendorId!,
      )) {
        _notify(
          'Paket Sudah Ada',
          'Paket ini sudah ditambahkan ke acara ini. Sesuaikan kuantitas atau gunakan Paket Custom.',
        );
        return;
      }
    }

    // 5. Validate Quantity & Tent dimensions
    final kuantitas = int.tryParse(_kuantitasCtrl.text.trim()) ?? 0;
    if (kuantitas <= 0) {
      _notify('Validasi', 'Kuantitas harus lebih dari 0');
      return;
    }
    if (_isTentCategory && _isPerMeter) {
      final p = double.tryParse(_panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final l = double.tryParse(_lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
      if (p <= 0 || l <= 0) {
        _notify('Validasi', 'Panjang dan Lebar harus lebih dari 0');
        return;
      }
    }

    final hargaCollab = ThousandSeparatorFormatter.parse(_hargaCollabCtrl.text);
    final hargaPublish = ThousandSeparatorFormatter.parse(
      _hargaPublishCtrl.text,
    );
    final satuan = _satuanCtrl.text.trim().isEmpty
        ? null
        : _satuanCtrl.text.trim();
    final catatan = _catatanCtrl.text.trim().isEmpty
        ? null
        : _catatanCtrl.text.trim();

    // 6. Collect draft items (0 child items allowed)
    final draftItems = <UnifiedDraftItem>[];
    if (_isPaketCustom) {
      for (final row in _customItemRows) {
        final trimmed = row.nameCtrl.text.trim();
        if (trimmed.isNotEmpty) {
          draftItems.add(UnifiedDraftItem(itemName: trimmed));
        }
      }
    } else {
      for (final dbItem in _dbPaketItems) {
        if (dbItem.isIncluded && dbItem.existingItemId != null) {
          draftItems.add(
            UnifiedDraftItem(
              existingItemId: dbItem.existingItemId,
              itemName: dbItem.nameCtrl.text.trim(),
              kuantitas: dbItem.kuantitas,
              satuan: dbItem.satuan,
            ),
          );
        }
      }
      for (final extra in _extraEventItemRows) {
        final trimmed = extra.nameCtrl.text.trim();
        if (trimmed.isNotEmpty) {
          draftItems.add(UnifiedDraftItem(itemName: trimmed));
        }
      }
    }

    if (_isDraftMode) {
      final resolvedDisplayVendor = _isVendorCustom
          ? customVendorName
          : (_vendorCtrl.vendorList
                    .firstWhereOrNull((v) => v.id == _selectedVendorId)
                    ?.namaVendor ??
                '-');
      final resolvedDisplayPaket = _isPaketCustom
          ? customPaketName
          : (_paketVendorCtrl.paketVendorList
                    .firstWhereOrNull((p) => p.id == _selectedPaketVendorId)
                    ?.namaPaketVendor ??
                '-');

      widget.onDraftSubmitted!(
        UnifiedServiceDraft(
          existingVendorId: _isVendorCustom ? null : _selectedVendorId,
          kategori: resolvedKategori,
          customVendorName: _isVendorCustom ? customVendorName : null,
          displayVendorName: resolvedDisplayVendor,
          existingPaketVendorId: _isPaketCustom ? null : _selectedPaketVendorId,
          customPaketName: _isPaketCustom ? customPaketName : null,
          displayPaketName: resolvedDisplayPaket,
          hargaCollab: hargaCollab,
          hargaPublish: hargaPublish,
          kuantitas: kuantitas,
          satuan: satuan,
          catatanItem: catatan,
          draftItems: draftItems,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final ok = await _acaraCtrl.saveUnifiedServiceToAcara(
      acaraId: widget.acaraId,
      existingVendorId: _isVendorCustom ? null : _selectedVendorId,
      kategori: resolvedKategori,
      customVendorName: _isVendorCustom ? customVendorName : null,
      existingPaketVendorId: _isPaketCustom ? null : _selectedPaketVendorId,
      customPaketName: _isPaketCustom ? customPaketName : null,
      hargaCollab: hargaCollab,
      hargaPublish: hargaPublish,
      kuantitas: kuantitas,
      satuan: satuan,
      catatanItem: catatan,
      draftItems: draftItems,
    );

    if (!mounted) return;
    setState(() {
      _isSaving = false;
    });

    if (ok) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildTier4ItemsSection() {
    if (_isPaketCustom) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '4. Rincian Item (Opsional)',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ...List.generate(_customItemRows.length, (index) {
            final row = _customItemRows[index];
            return Padding(
              key: ObjectKey(row),
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: row.nameCtrl,
                      focusNode: row.focusNode,
                      decoration: _inputDecoration(
                        'Nama Item Rincian ${index + 1}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (index == 0)
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle,
                        color: Color(0xFF0F3D68),
                        size: 28,
                      ),
                      tooltip: 'Tambah Baris Item',
                      onPressed: _addCustomItemRow,
                    )
                  else
                    IconButton(
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: Colors.red,
                        size: 26,
                      ),
                      tooltip: 'Hapus Baris Item',
                      onPressed: () => _removeCustomItemRow(index),
                    ),
                ],
              ),
            );
          }),
        ],
      );
    }

    if (_selectedPaketVendorId == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Text(
          '4. Rincian Item: Pilih atau input Nama Paket terlebih dahulu.',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '4. Rincian Item Paket (Khusus Acara Ini)',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Hilangkan centang jika item tidak disertakan, atau tambah item ekstra untuk acara ini.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          if (_isLoadingPaketItems)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            if (_dbPaketItems.isEmpty && _extraEventItemRows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Paket ini belum memiliki rincian item bawaan.',
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ..._dbPaketItems.map((entry) {
              final qtySuffix =
                  (entry.satuan != null && entry.satuan!.isNotEmpty)
                  ? ' (${entry.kuantitas} ${entry.satuan})'
                  : (entry.kuantitas > 1 ? ' (Qty: ${entry.kuantitas})' : '');
              return CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: const Color(0xFF0F3D68),
                value: entry.isIncluded,
                title: Text(
                  '${entry.nameCtrl.text}$qtySuffix',
                  style: TextStyle(
                    fontSize: 14,
                    color: entry.isIncluded ? Colors.black87 : Colors.grey,
                    decoration: entry.isIncluded
                        ? TextDecoration.none
                        : TextDecoration.lineThrough,
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    entry.isIncluded = val ?? true;
                  });
                },
              );
            }),
            ...List.generate(_extraEventItemRows.length, (index) {
              final extra = _extraEventItemRows[index];
              return Padding(
                key: ObjectKey(extra),
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: extra.nameCtrl,
                        focusNode: extra.focusNode,
                        decoration: _inputDecoration(
                          'Item Tambahan ${index + 1}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: Colors.red,
                        size: 26,
                      ),
                      tooltip: 'Hapus Item Tambahan',
                      onPressed: () => _removeExtraEventItemRow(index),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addExtraEventItemRow,
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: Color(0xFF0F3D68),
                  size: 20,
                ),
                label: const Text(
                  'Tambah Item Tambahan',
                  style: TextStyle(
                    color: Color(0xFF0F3D68),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String labelKuantitas = 'Kuantitas';
    String labelSatuan = 'Satuan (Pax, Unit, dll)';
    if (_isTentCategory) {
      labelKuantitas = 'Jumlah Tenda';
      labelSatuan = 'Ukuran (Cth: 6x10)';
    } else if (_isCateringCategory) {
      labelKuantitas = 'Jumlah (Pax)';
      labelSatuan = 'Satuan (Ketik: Pax)';
    }

    final isDuplicateInDraft =
        _isDraftMode &&
        !_isPaketCustom &&
        _selectedPaketVendorId != null &&
        widget.disallowedExistingPaketVendorIds.contains(
          _selectedPaketVendorId!,
        );

    final isAlreadyInAcara =
        !_isPaketCustom &&
        _selectedPaketVendorId != null &&
        _acaraCtrl.isPaketVendorInCurrentAcara(_selectedPaketVendorId!);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (widget.onBack != null)
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Color(0xFF0F3D68)),
                tooltip: 'Kembali ke Paket WO',
                onPressed: widget.onBack,
              ),
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          )
        else
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        const SizedBox(height: 20),

        // TIER 1, 2, 3 (Reactive to Master Data controllers)
        Obx(() {
          final allCategories = _vendorCtrl.allCategories;
          final validSelectedCategory =
              (_selectedKategori == _kCustomOption ||
                  (_selectedKategori != null &&
                      allCategories.contains(_selectedKategori)))
              ? _selectedKategori
              : null;

          final matchingVendors =
              (!_isKategoriCustom && validSelectedCategory != null)
              ? (_vendorCtrl.vendorList
                    .where(
                      (v) =>
                          v.kategori.trim().toLowerCase() ==
                          validSelectedCategory.trim().toLowerCase(),
                    )
                    .toList()
                  ..sort(
                    (a, b) => a.namaVendor.toLowerCase().compareTo(
                      b.namaVendor.toLowerCase(),
                    ),
                  ))
              : [];

          final validSelectedVendorId =
              (_selectedVendorId == _kCustomId ||
                  (_selectedVendorId != null &&
                      matchingVendors.any((v) => v.id == _selectedVendorId)))
              ? _selectedVendorId
              : null;

          final matchingPakets =
              (!_isVendorCustom && validSelectedVendorId != null)
              ? (_paketVendorCtrl.paketVendorList
                    .where((p) => p.vendorId == validSelectedVendorId)
                    .toList()
                  ..sort(
                    (a, b) => a.namaPaketVendor.toLowerCase().compareTo(
                      b.namaPaketVendor.toLowerCase(),
                    ),
                  ))
              : [];

          final validSelectedPaketId =
              (_selectedPaketVendorId == _kCustomId ||
                  (_selectedPaketVendorId != null &&
                      matchingPakets.any(
                        (p) => p.id == _selectedPaketVendorId,
                      )))
              ? _selectedPaketVendorId
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Kategori Vendor
              DropdownButtonFormField<String>(
                value: validSelectedCategory,
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                elevation: 4,
                icon: const Icon(
                  Icons.arrow_drop_down,
                  color: Color(0xFF0F3D68),
                ),
                decoration: _inputDecoration('1. Kategori Vendor'),
                items: [
                  ...allCategories.map(
                    (cat) => DropdownMenuItem<String>(
                      value: cat,
                      child: Text(
                        cat,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: _kCustomOption,
                    child: Text(
                      '+ Custom (Input Manual)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F3D68),
                      ),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    _paketLoadToken++;
                    _isLoadingPaketItems = false;
                    _selectedKategori = val;
                    if (val != _kCustomOption) {
                      _customKategoriCtrl.clear();
                    }
                    _customVendorCtrl.clear();
                    _customPaketCtrl.clear();
                    _hargaCollabCtrl.clear();
                    _hargaPublishCtrl.clear();
                    if (val == _kCustomOption) {
                      _selectedVendorId = _kCustomId;
                      _selectedPaketVendorId = _kCustomId;
                    } else {
                      _selectedVendorId = null;
                      _selectedPaketVendorId = null;
                    }
                    if (!_isTentCategory && _isPerMeter) {
                      _isPerMeter = false;
                      _kuantitasCtrl.text = '1';
                    }
                    _resetCustomItemsToSingleEmpty();
                  });
                },
              ),
              if (_isKategoriCustom) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _customKategoriCtrl,
                  decoration: _inputDecoration('Nama Kategori Baru'),
                ),
              ],

              const SizedBox(height: 16),

              // 2. Nama Vendor
              if (_isKategoriCustom)
                TextField(
                  controller: _customVendorCtrl,
                  decoration: _inputDecoration('2. Nama Vendor Baru'),
                )
              else ...[
                DropdownButtonFormField<int>(
                  value: validSelectedVendorId,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 4,
                  icon: const Icon(
                    Icons.arrow_drop_down,
                    color: Color(0xFF0F3D68),
                  ),
                  decoration: _inputDecoration('2. Nama Vendor'),
                  items: [
                    ...matchingVendors.map(
                      (v) => DropdownMenuItem<int>(
                        value: v.id,
                        child: Text(
                          v.namaVendor,
                          style: const TextStyle(
                            fontSize: 15,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    const DropdownMenuItem<int>(
                      value: _kCustomId,
                      child: Text(
                        '+ Custom (Input Manual)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F3D68),
                        ),
                      ),
                    ),
                  ],
                  onChanged: validSelectedCategory == null
                      ? null
                      : (val) {
                          setState(() {
                            _paketLoadToken++;
                            _isLoadingPaketItems = false;
                            _selectedVendorId = val;
                            if (val != _kCustomId) {
                              _customVendorCtrl.clear();
                            }
                            _customPaketCtrl.clear();
                            _hargaCollabCtrl.clear();
                            _hargaPublishCtrl.clear();
                            if (val == _kCustomId) {
                              _selectedPaketVendorId = _kCustomId;
                            } else {
                              _selectedPaketVendorId = null;
                            }
                            _resetCustomItemsToSingleEmpty();
                          });
                        },
                ),
                if (_selectedVendorId == _kCustomId) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _customVendorCtrl,
                    decoration: _inputDecoration('Nama Vendor Baru'),
                  ),
                ],
              ],

              const SizedBox(height: 16),

              // 3. Nama Paket
              if (_isVendorCustom)
                TextField(
                  controller: _customPaketCtrl,
                  decoration: _inputDecoration('3. Nama Paket Baru'),
                )
              else ...[
                DropdownButtonFormField<int>(
                  value: validSelectedPaketId,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 4,
                  icon: const Icon(
                    Icons.arrow_drop_down,
                    color: Color(0xFF0F3D68),
                  ),
                  decoration: _inputDecoration('3. Nama Paket'),
                  items: [
                    ...matchingPakets.map(
                      (p) => DropdownMenuItem<int>(
                        value: p.id,
                        child: Text(
                          p.namaPaketVendor,
                          style: const TextStyle(
                            fontSize: 15,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    const DropdownMenuItem<int>(
                      value: _kCustomId,
                      child: Text(
                        '+ Custom (Input Manual)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F3D68),
                        ),
                      ),
                    ),
                  ],
                  onChanged: validSelectedVendorId == null
                      ? null
                      : (val) {
                          if (val == null) return;
                          if (val == _kCustomId) {
                            setState(() {
                              _paketLoadToken++;
                              _isLoadingPaketItems = false;
                              _selectedPaketVendorId = _kCustomId;
                              _customPaketCtrl.clear();
                              _hargaCollabCtrl.clear();
                              _hargaPublishCtrl.clear();
                              _resetCustomItemsToSingleEmpty();
                            });
                          } else {
                            _onSelectExistingPaket(val);
                          }
                        },
                ),
                if (_selectedPaketVendorId == _kCustomId) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _customPaketCtrl,
                    decoration: _inputDecoration('Nama Paket Baru'),
                  ),
                ],
              ],
            ],
          );
        }),

        if (isDuplicateInDraft) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: Text(
              'Paket ini sudah ditambahkan ke daftar Paket WO di atas.',
              style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
            ),
          ),
        ] else if (!_isDraftMode && isAlreadyInAcara) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: Text(
              'Paket ini sudah ada di acara ini. Sesuaikan kuantitas pada daftar layanan atau pilih Custom (Input Manual).',
              style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
            ),
          ),
        ] else if (_isDraftMode && isAlreadyInAcara) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: const Text(
              'Info: Paket ini sudah ada di acara ini. Paket akan tetap disimpan ke template Paket WO baru tanpa diduplikasi pada acara ini.',
              style: TextStyle(fontSize: 12, color: Color(0xFF0F3D68)),
            ),
          ),
        ],

        const SizedBox(height: 16),

        // TIER 4: Rincian Item
        _buildTier4ItemsSection(),

        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 16),

        // PRICING (Attached to Paket)
        TextField(
          controller: _hargaCollabCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [ThousandSeparatorFormatter()],
          decoration: _inputDecoration('Harga Beli Paket / Modal (Collab)'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _hargaPublishCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [ThousandSeparatorFormatter()],
          decoration: _inputDecoration('Harga Jual Paket / Pasaran (Publish)'),
        ),
        const SizedBox(height: 14),

        // QUANTITY, SATUAN & TENT AREA
        if (_isTentCategory) ...[
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _panjangCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: _inputDecoration('Panjang (m)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _lebarCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: _inputDecoration('Lebar (m)'),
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
              child: TextField(
                controller: _kuantitasCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                readOnly: _isPerMeter && _isTentCategory,
                decoration: _inputDecoration(labelKuantitas).copyWith(
                  fillColor: (_isPerMeter && _isTentCategory)
                      ? Colors.grey.shade200
                      : Colors.grey.shade50,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _satuanCtrl,
                decoration: _inputDecoration(labelSatuan),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _catatanCtrl,
          maxLines: 2,
          decoration: _inputDecoration('Catatan Paket (Opsional)'),
        ),
        const SizedBox(height: 22),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3D68),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    widget.submitLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _InlineEditableItemTile extends StatefulWidget {
  final AcaraDetailItemModel detail;
  final String itemName;
  final String vendorName;
  final String vendorKategori;
  final Function(AcaraDetailItemModel) onSave;
  final VoidCallback onDelete;

  const _InlineEditableItemTile({
    required this.detail,
    required this.itemName,
    required this.vendorName,
    this.vendorKategori = 'Lainnya',
    required this.onSave,
    required this.onDelete,
  });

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

  bool get _isTentCategory {
    final cat = widget.vendorKategori.toLowerCase();
    return cat == 'tent' || cat == 'tenda';
  }

  bool get _isCateringCategory =>
      widget.vendorKategori.toLowerCase() == 'catering';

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
    if (_isTentCategory && _satuanCtrl.text.contains('x')) {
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
    if (_isPerMeter && _isTentCategory) {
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

    int kuantitas = int.tryParse(_kuantitasCtrl.text) ?? 0;
    if (kuantitas <= 0) {
      Get.snackbar('Error', 'Kuantitas tidak boleh 0');
      return;
    }
    if (_isTentCategory && _isPerMeter) {
      final p = double.tryParse(_panjangCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final l = double.tryParse(_lebarCtrl.text.replaceAll(',', '.')) ?? 0.0;
      if (p <= 0 || l <= 0) {
        Get.snackbar('Error', 'Panjang dan Lebar tidak boleh 0');
        return;
      }
    }
    String? satuan = _satuanCtrl.text.trim().isEmpty
        ? null
        : _satuanCtrl.text.trim();

    final updated = AcaraDetailItemModel(
      id: widget.detail.id,
      acaraId: widget.detail.acaraId,
      itemId: widget.detail.itemId,
      hargaDeal: jual, // Legacy sync
      hargaCollab: beli,
      hargaPublish: jual,
      paketVendorRefId: widget.detail.paketVendorRefId,
      isPaketParent: widget.detail.isPaketParent,
      kuantitas: kuantitas,
      satuan: satuan,
      catatanItem: _catatanCtrl.text.trim().isEmpty
          ? null
          : _catatanCtrl.text.trim(),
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
                String labelKuantitas = 'Kuantitas';
                String labelSatuan = 'Satuan';

                if (_isTentCategory) {
                  labelKuantitas = 'Jumlah Tenda';
                  labelSatuan = 'Ukuran (Cth: 6x10)';
                } else if (_isCateringCategory) {
                  labelKuantitas = 'Jumlah (Pax)';
                  labelSatuan = 'Satuan (Ketik: Pax)';
                }

                return Column(
                  children: [
                    if (_isTentCategory) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _panjangCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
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
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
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
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            readOnly: _isPerMeter && _isTentCategory,
                            decoration: InputDecoration(
                              labelText: labelKuantitas,
                              border: const OutlineInputBorder(),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              isDense: true,
                              filled: _isPerMeter && _isTentCategory,
                              fillColor: (_isPerMeter && _isTentCategory)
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
