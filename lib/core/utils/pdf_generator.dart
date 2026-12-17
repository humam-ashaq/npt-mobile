import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/klien_model.dart';
import 'package:npt_mobile/utils/date_formatter.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/acara_detail_item_model.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/models/termin_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/profile/models/pengaturan_wo_model.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';

class PdfGenerator {
  static String _formatRincianQtySuffix(AcaraDetailItemModel detail) {
    final String trimmedSatuan = detail.satuan?.trim() ?? '';
    if (trimmedSatuan.isNotEmpty) {
      return detail.kuantitas > 1
          ? ' (${detail.kuantitas} $trimmedSatuan)'
          : ' ($trimmedSatuan)';
    }
    if (detail.kuantitas > 1) {
      return ' (${detail.kuantitas})';
    }
    return '';
  }

  static int _estimateWrappedLines(String text, int maxCharsPerLine) {
    if (text.isEmpty) return 1;
    int totalLines = 0;
    for (final rawLine in text.split('\n')) {
      final int len = rawLine.trimRight().length;
      totalLines += len == 0 ? 1 : ((len - 1) ~/ maxCharsPerLine) + 1;
    }
    return totalLines;
  }

  static String _getHariIndonesia(int weekday) {
    switch (weekday) {
      case 1:
        return 'Senin';
      case 2:
        return 'Selasa';
      case 3:
        return 'Rabu';
      case 4:
        return 'Kamis';
      case 5:
        return 'Jumat';
      case 6:
        return 'Sabtu';
      case 7:
        return 'Minggu';
      default:
        return '';
    }
  }

  static String _formatTanggalPemasukan(DateTime dt) {
    final bulan = [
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
    return '${dt.day} ${bulan[dt.month - 1]} ${dt.year}';
  }

  static String _formatTanggalWithHari(String rawDate) {
    DateTime? dt = DateTime.tryParse(rawDate);
    if (dt == null) {
      final parts = rawDate.split(' ');
      if (parts.length == 3) {
        int day = int.tryParse(parts[0]) ?? 1;
        int year = int.tryParse(parts[2]) ?? DateTime.now().year;
        final months = [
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
        int month = months.indexOf(parts[1]) + 1;
        if (month > 0) {
          dt = DateTime(year, month, day);
        }
      }
    }

    if (dt != null) {
      return '${_getHariIndonesia(dt.weekday)}, ${DateFormatter.format(rawDate)}';
    }
    return DateFormatter.format(rawDate);
  }

  static const PdfColor _navyBlue = PdfColor.fromInt(0xFF0F3D68);
  static const PdfColor _gold = PdfColor.fromInt(0xFFEAC775);

  static const double _topGoldDepth = 35.0;
  static const double _topNavyDepth = 25.0;
  static const double _bottomGoldDepth = 55.0;
  static const double _bottomNavyDepth = 40.0;

  static pw.Widget _buildWaveBackground(pw.Context context) {
    final pageFormat = context.page.pageFormat;
    final pageWidth = pageFormat.width;
    final pageHeight = pageFormat.height;

    return pw.FullPage(
      ignoreMargins: true,
      child: pw.CustomPaint(
        size: PdfPoint(pageWidth, pageHeight),
        painter: (PdfGraphics canvas, PdfPoint size) {
          // 1. Top Gold Wave (Background)
          canvas.setFillColor(_gold);
          canvas.moveTo(0, pageHeight);
          canvas.lineTo(0, pageHeight - _topGoldDepth);
          canvas.curveTo(
            pageWidth * 0.35,
            pageHeight - _topGoldDepth - 20,
            pageWidth * 0.65,
            pageHeight - _topGoldDepth + 15,
            pageWidth,
            pageHeight - _topGoldDepth - 5,
          );
          canvas.lineTo(pageWidth, pageHeight);
          canvas.closePath();
          canvas.fillPath();

          // 2. Top Navy Wave (Foreground)
          canvas.setFillColor(_navyBlue);
          canvas.moveTo(0, pageHeight);
          canvas.lineTo(0, pageHeight - _topNavyDepth);
          canvas.curveTo(
            pageWidth * 0.3,
            pageHeight - _topNavyDepth - 20,
            pageWidth * 0.7,
            pageHeight - _topNavyDepth + 15,
            pageWidth,
            pageHeight - _topNavyDepth - 5,
          );
          canvas.lineTo(pageWidth, pageHeight);
          canvas.closePath();
          canvas.fillPath();

          // 3. Bottom Gold Wave (Background)
          canvas.setFillColor(_gold);
          canvas.moveTo(0, 0);
          canvas.lineTo(0, _bottomGoldDepth);
          canvas.curveTo(
            pageWidth * 0.35,
            _bottomGoldDepth + 20,
            pageWidth * 0.65,
            _bottomGoldDepth - 15,
            pageWidth,
            _bottomGoldDepth + 5,
          );
          canvas.lineTo(pageWidth, 0);
          canvas.closePath();
          canvas.fillPath();

          // 4. Bottom Navy Wave (Foreground)
          canvas.setFillColor(_navyBlue);
          canvas.moveTo(0, 0);
          canvas.lineTo(0, _bottomNavyDepth);
          canvas.curveTo(
            pageWidth * 0.3,
            _bottomNavyDepth + 20,
            pageWidth * 0.7,
            _bottomNavyDepth - 15,
            pageWidth,
            _bottomNavyDepth + 5,
          );
          canvas.lineTo(pageWidth, 0);
          canvas.closePath();
          canvas.fillPath();
        },
      ),
    );
  }

  static Future<Uint8List> generateInvoiceV2(
    AcaraModel acara,
    KlienModel klien,
    List<AcaraDetailItemModel> details,
    List<TerminModel> termins,
    List<ItemModel> masterItems, {
    required int totalPublish,
    required int hargaJualDeal,
    required int diskonBerkahNPT,
    bool isInternal = false,
    List<VendorModel> vendors = const [],
    List<PaketVendorModel> paketVendors = const [],
    String? noInvoice,
    PengaturanWoModel? woSettings,
  }) async {
    pw.ImageProvider? logoImage;
    try {
      final ByteData data = await rootBundle.load('assets/images/logo_npt.png');
      final Uint8List bytes = data.buffer.asUint8List();
      logoImage = pw.MemoryImage(bytes);
    } catch (e) {
      // Fallback to null if asset is missing or fails to load
      logoImage = null;
    }

    final pdf = pw.Document();

    final totalDibayar = termins.fold(0, (sum, t) => sum + t.nominal);
    final sisaTagihan = hargaJualDeal - totalDibayar;

    final String statusText = acara.isLunas ? 'LUNAS' : 'BELUM LUNAS';
    final PdfColor statusColor = acara.isLunas
        ? PdfColors.green800
        : PdfColors.red800;

    final int totalCollab = details.fold(
      0,
      (sum, d) => sum + (d.hargaCollab * d.kuantitas),
    );
    final int marginWoValue = acara.tipeMargin == 'persentase'
        ? (totalCollab * (acara.marginWo ?? 0) ~/ 100)
        : (acara.marginWo ?? 0);
    final String marginLabel = acara.tipeMargin == 'persentase'
        ? '${acara.marginWo ?? 0}%'
        : 'Nominal';

    // --- PAGE 1 DATA ---
    final Map<int, List<AcaraDetailItemModel>> vendorGroupedAllItems = {};

    for (var d in details) {
      int vendorId = 0;
      if (d.paketVendorRefId != null) {
        final pv = paketVendors.firstWhere(
          (p) => p.id == d.paketVendorRefId,
          orElse: () => PaketVendorModel(
            vendorId: 0,
            namaPaketVendor: 'Unknown',
            hargaCollab: 0,
            hargaPublish: 0,
          ),
        );
        vendorId = pv.vendorId;
      } else {
        final item = masterItems.firstWhere(
          (i) => i.id == d.itemId,
          orElse: () => ItemModel(
            vendorId: 0,
            namaItem: 'Unknown',
            hargaDasar: 0,
            hargaCollab: 0,
            hargaPublish: 0,
          ),
        );
        vendorId = item.vendorId;
      }
      vendorGroupedAllItems.putIfAbsent(vendorId, () => []).add(d);
    }

    final Map<int, List<AcaraDetailItemModel>> vendorGroupedPriceItems = {};
    for (var entry in vendorGroupedAllItems.entries) {
      final priceItems = entry.value
          .where((d) => d.isPaketParent || d.paketVendorRefId == null)
          .toList();
      if (priceItems.isNotEmpty) {
        vendorGroupedPriceItems[entry.key] = priceItems;
      }
    }

    List<List<String>> tableDataPage1 = [];
    int clientRowNo = 1;
    for (var vendorId in vendorGroupedPriceItems.keys) {
      final vendor = vendors.firstWhere(
        (v) => v.id == vendorId,
        orElse: () =>
            VendorModel(id: 0, namaVendor: 'Unknown', kategori: 'Lainnya'),
      );
      final items = vendorGroupedPriceItems[vendorId]!;

      final int sumBeli = items.fold(
        0,
        (sum, d) => sum + (d.hargaCollab * d.kuantitas),
      );
      final int sumJual = items.fold(
        0,
        (sum, d) => sum + (d.hargaPublish * d.kuantitas),
      );

      // Determine Qty text directly from parent/price rows
      final int totalParentQty = items.fold(0, (sum, d) => sum + d.kuantitas);
      final String? parentSatuan = items
          .map((d) => d.satuan?.trim())
          .firstWhere((s) => s != null && s.isNotEmpty, orElse: () => null);
      final String qtyText = totalParentQty > 0
          ? (parentSatuan != null
                ? '$totalParentQty $parentSatuan'
                : '$totalParentQty')
          : '1';

      String publishPriceDisplay = sumJual == 0
          ? 'FREE'
          : 'Rp ${ThousandSeparatorFormatter.format(sumJual)}';
      String collabPriceDisplay = sumBeli == 0
          ? 'FREE'
          : 'Rp ${ThousandSeparatorFormatter.format(sumBeli)}';

      if (isInternal) {
        tableDataPage1.add([
          '${vendor.kategori} by ${vendor.namaVendor}',
          qtyText,
          collabPriceDisplay,
          publishPriceDisplay,
        ]);
      } else {
        tableDataPage1.add([
          '${clientRowNo++}.',
          '${vendor.kategori} by ${vendor.namaVendor}',
        ]);
      }
    }

    if (tableDataPage1.isEmpty) {
      if (isInternal) {
        tableDataPage1.add(['Tidak ada item', '-', '-', '-']);
      } else {
        tableDataPage1.add(['-', 'Tidak ada item']);
      }
    }

    // --- PAGE 2 DATA HAS BEEN MOVED DOWN ---

    // Builder Helper
    pw.Widget buildHeader() {
      final String bankAccountNumber =
          woSettings?.bankAccountNumber.trim() ?? '';
      final String bankName = woSettings?.bankName.trim() ?? '';
      final String bankAccountName = woSettings?.bankAccountName.trim() ?? '';
      final bool hasBankInfo =
          bankAccountNumber.isNotEmpty ||
          bankName.isNotEmpty ||
          bankAccountName.isNotEmpty;
      final String tempatAcara = acara.tempatAcara?.trim() ?? '';

      return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Left Column
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logoImage != null)
                pw.Image(logoImage, height: 60)
              else
                pw.Container(
                  width: 80,
                  height: 80,
                  color: PdfColors.grey300,
                  child: pw.Center(child: pw.Text('LOGO')),
                ),
              pw.SizedBox(height: 16),
              pw.Text('KLIEN:', style: pw.TextStyle(color: PdfColors.grey600)),
              pw.Text(
                klien.displayName,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              pw.Text(
                klien.alamat ?? '-',
                style: const pw.TextStyle(fontSize: 10),
              ),
              if (klien.kontak.isNotEmpty)
                pw.Text(klien.kontak, style: const pw.TextStyle(fontSize: 10)),
            ],
          ),

          // Right Column
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              // 1. Invoice Block
              pw.Text(
                isInternal ? 'REKAP INTERNAL' : 'INVOICE',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey800,
                  letterSpacing: 2,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                isInternal
                    ? '#REKAP-${acara.id}'
                    : (noInvoice ?? '#INV-${acara.id}'),
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                DateFormatter.format(DateTime.now().toIso8601String()),
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                  color: PdfColors.grey700,
                ),
              ),

              // 2. Spacer
              pw.SizedBox(height: 16),

              // 3. Unified Informasi Block
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'INFORMASI:',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.Text(
                    'Hari, Tanggal Acara: ${_formatTanggalWithHari(acara.tanggalAcara)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Waktu Acara: ${acara.waktuAcara?.isNotEmpty == true ? acara.waktuAcara! : '-'}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  if (tempatAcara.isNotEmpty)
                    pw.Text(
                      'Tempat Acara: $tempatAcara',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (!isInternal && hasBankInfo) ...[
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'REKENING NIKAHAN PROJECT TEGAL',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    if (bankAccountNumber.isNotEmpty)
                      pw.Text(
                        bankAccountNumber,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    if (bankName.isNotEmpty)
                      pw.Text(
                        bankName,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    if (bankAccountName.isNotEmpty)
                      pw.Text(
                        'A/N $bankAccountName',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                  ],
                ],
              ),
            ],
          ),
        ],
      );
    }

    pw.Widget buildPage2Header() {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          logoImage != null
              ? pw.Image(logoImage, height: 60)
              : pw.Container(
                  width: 80,
                  height: 80,
                  color: PdfColors.grey300,
                  child: pw.Center(
                    child: pw.Text(
                      'LOGO NPT',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
          pw.SizedBox(height: 16),
          pw.Center(
            child: pw.Text(
              'RINCIAN',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
            ),
          ),
          pw.SizedBox(height: 20),
        ],
      );
    }

    pw.Widget dynamicHeader(pw.Context context) {
      if (context.pageNumber == 1) {
        return buildHeader();
      } else {
        return buildPage2Header();
      }
    }

    final pageTheme = pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.only(
        top: 56,
        bottom: 32,
        left: 32,
        right: 32,
      ),
      buildBackground: _buildWaveBackground,
    );

    // --- RENDER PAGE 1 (Ringkasan Pembayaran) ---
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        header: dynamicHeader,
        build: (pw.Context context) {
          return [
            pw.SizedBox(height: 32),

            pw.TableHelper.fromTextArray(
              headers: isInternal
                  ? ['Deskripsi', 'Qty', 'Harga Beli', 'Harga Jual']
                  : ['No.', 'Deskripsi'],
              data: tableDataPage1,
              columnWidths: isInternal
                  ? null
                  : const {
                      0: pw.FixedColumnWidth(42),
                      1: pw.FlexColumnWidth(1),
                    },
              border: pw.TableBorder.all(color: PdfColors.grey400),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: _navyBlue),
              headerAlignments: isInternal
                  ? null
                  : const {0: pw.Alignment.center, 1: pw.Alignment.centerLeft},
              cellHeight: 30,
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              cellAlignments: isInternal
                  ? {
                      0: pw.Alignment.centerLeft,
                      1: pw.Alignment.center,
                      2: pw.Alignment.centerRight,
                      3: pw.Alignment.centerRight,
                    }
                  : {0: pw.Alignment.center, 1: pw.Alignment.centerLeft},
            ),
            pw.SizedBox(height: 24),

            // Summary Section
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 1,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: const pw.BoxDecoration(
                      color: _navyBlue,
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'DETAIL PEMASUKAN',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          width: double.infinity,
                          padding: const pw.EdgeInsets.all(8),
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius: pw.BorderRadius.all(
                              pw.Radius.circular(4),
                            ),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: termins.isEmpty
                                ? [
                                    pw.Text(
                                      'Belum ada pembayaran',
                                      style: const pw.TextStyle(
                                        fontSize: 9,
                                        color: PdfColors.grey,
                                      ),
                                    ),
                                  ]
                                : termins.asMap().entries.map((entry) {
                                    int index = entry.key;
                                    TerminModel termin = entry.value;
                                    return pw.Padding(
                                      padding: const pw.EdgeInsets.only(
                                        bottom: 2,
                                      ),
                                      child: pw.Text(
                                        '${index + 1}. Tanggal ${_formatTanggalPemasukan(termin.tanggalBayar)} : Rp ${ThousandSeparatorFormatter.format(termin.nominal)} (${termin.keterangan})',
                                        style: const pw.TextStyle(fontSize: 9),
                                      ),
                                    );
                                  }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Expanded(
                  flex: 1,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      if (!isInternal) ...[
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Harga Item:'),
                            pw.Text(
                              'Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT < 0 ? hargaJualDeal : totalPublish)}',
                            ),
                          ],
                        ),
                        if (diskonBerkahNPT > 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                '${woSettings?.namaDiskon ?? "Diskon Spesial"}:',
                                style: const pw.TextStyle(
                                  color: PdfColors.green800,
                                ),
                              ),
                              pw.Text(
                                '- Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT)}',
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.green800,
                                ),
                              ),
                            ],
                          ),
                        ],
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Grand Total Harga:',
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              'Rp ${ThousandSeparatorFormatter.format(hargaJualDeal)}',
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 8),
                      ] else ...[
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Modal (Collab):'),
                            pw.Text(
                              'Rp ${ThousandSeparatorFormatter.format(totalCollab)}',
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 6),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('+ Margin WO ($marginLabel):'),
                            pw.Text(
                              'Rp ${ThousandSeparatorFormatter.format(marginWoValue)}',
                            ),
                          ],
                        ),
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              '= Harga Jual Deal:',
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              'Rp ${ThousandSeparatorFormatter.format(hargaJualDeal)}',
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 12),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Jual (Publish):'),
                            pw.Text(
                              'Rp ${ThousandSeparatorFormatter.format(totalPublish)}',
                            ),
                          ],
                        ),
                        if (diskonBerkahNPT != 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                '${woSettings?.namaDiskon ?? "Diskon Spesial"}:',
                                style: pw.TextStyle(
                                  color: diskonBerkahNPT < 0
                                      ? PdfColors.red800
                                      : PdfColors.green800,
                                ),
                              ),
                              pw.Text(
                                diskonBerkahNPT > 0
                                    ? '- Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT)}'
                                    : '+ Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT.abs())}',
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  color: diskonBerkahNPT < 0
                                      ? PdfColors.red800
                                      : PdfColors.green800,
                                ),
                              ),
                            ],
                          ),
                        ],
                        pw.Divider(color: PdfColors.grey400),
                      ],
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Total Pembayaran:'),
                          pw.Text(
                            'Rp ${ThousandSeparatorFormatter.format(totalDibayar)}',
                          ),
                        ],
                      ),
                      pw.Divider(color: PdfColors.grey400),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            sisaTagihan >= 0 ? 'Sisa Tagihan:' : 'Lebih Bayar:',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              color: sisaTagihan < 0
                                  ? PdfColors.green800
                                  : PdfColors.black,
                            ),
                          ),
                          pw.Text(
                            'Rp ${ThousandSeparatorFormatter.format(sisaTagihan.abs())}',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              color: sisaTagihan < 0
                                  ? PdfColors.green800
                                  : PdfColors.black,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 16),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Status:'),
                          pw.Text(
                            statusText,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ];
        },
      ),
    );

    // --- RENDER PAGE 2 (Detail Printilan) ---
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        header: dynamicHeader,
        build: (pw.Context context) {
          List<pw.Widget> page2Widgets = [];
          page2Widgets.add(pw.SizedBox(height: 12));

          final Map<int, List<AcaraDetailItemModel>> vendorGroupedAllItems = {};
          for (var d in details) {
            int vendorId = 0;
            if (d.paketVendorRefId != null) {
              final pv = paketVendors.firstWhere(
                (p) => p.id == d.paketVendorRefId,
                orElse: () => PaketVendorModel(
                  vendorId: 0,
                  namaPaketVendor: 'Unknown',
                  hargaCollab: 0,
                  hargaPublish: 0,
                ),
              );
              vendorId = pv.vendorId;
            } else {
              final item = masterItems.firstWhere(
                (i) => i.id == d.itemId,
                orElse: () => ItemModel(
                  vendorId: 0,
                  namaItem: 'Unknown',
                  hargaDasar: 0,
                  hargaCollab: 0,
                  hargaPublish: 0,
                ),
              );
              vendorId = item.vendorId;
            }
            vendorGroupedAllItems.putIfAbsent(vendorId, () => []).add(d);
          }

          if (vendorGroupedAllItems.isEmpty) {
            page2Widgets.add(pw.Text('Tidak ada rincian item.'));
          } else {
            const int columnCount = 3;
            const double columnGutter = 12.0;
            const double vendorBlockGap = 10.0;
            const double itemLineHeight = 10.5;
            const double noteLineHeight = 9.2;
            const double maxMasonryBandHeight = 520.0;

            final List<({int order, double estimatedHeight, pw.Widget widget})>
            vendorBlocks = [];

            int blockOrder = 0;
            for (final vendorId in vendorGroupedAllItems.keys) {
              final vendor = vendors.firstWhere(
                (v) => v.id == vendorId,
                orElse: () => VendorModel(
                  id: 0,
                  namaVendor: 'Unknown',
                  kategori: 'Lainnya',
                ),
              );
              final items = vendorGroupedAllItems[vendorId]!;

              final List<pw.Widget> currentVendorWidgets = [];
              final String headerText =
                  '${vendor.kategori} by ${vendor.namaVendor}';
              double estimatedHeight =
                  _estimateWrappedLines(headerText, 36) * itemLineHeight + 4.0;

              currentVendorWidgets.add(
                pw.Text(
                  headerText,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 8,
                  ),
                ),
              );
              currentVendorWidgets.add(pw.SizedBox(height: 4));

              for (int itemIdx = 0; itemIdx < items.length; itemIdx++) {
                final d = items[itemIdx];
                final String qtyText = _formatRincianQtySuffix(d);

                late final String itemLineText;
                late final double leftPadding;
                late final int maxCharsPerLine;

                if (d.isPaketParent) {
                  final pv = paketVendors.firstWhere(
                    (p) => p.id == d.paketVendorRefId,
                    orElse: () => PaketVendorModel(
                      vendorId: 0,
                      namaPaketVendor: 'Unknown',
                      hargaCollab: 0,
                      hargaPublish: 0,
                    ),
                  );
                  itemLineText = '- [Paket] ${pv.namaPaketVendor}$qtyText';
                  leftPadding = 12;
                  maxCharsPerLine = 34;
                } else if (d.paketVendorRefId != null) {
                  final item = masterItems.firstWhere(
                    (i) => i.id == d.itemId,
                    orElse: () => ItemModel(
                      vendorId: 0,
                      namaItem: 'Unknown',
                      hargaDasar: 0,
                      hargaCollab: 0,
                      hargaPublish: 0,
                    ),
                  );
                  itemLineText = '- ${item.namaItem}$qtyText';
                  leftPadding = 24;
                  maxCharsPerLine = 31;
                } else {
                  final item = masterItems.firstWhere(
                    (i) => i.id == d.itemId,
                    orElse: () => ItemModel(
                      vendorId: 0,
                      namaItem: 'Unknown',
                      hargaDasar: 0,
                      hargaCollab: 0,
                      hargaPublish: 0,
                    ),
                  );
                  itemLineText = '- ${item.namaItem}$qtyText';
                  leftPadding = 12;
                  maxCharsPerLine = 34;
                }

                estimatedHeight +=
                    _estimateWrappedLines(itemLineText, maxCharsPerLine) *
                    itemLineHeight;

                final pw.Widget itemTextWidget = pw.Padding(
                  padding: pw.EdgeInsets.only(left: leftPadding),
                  child: pw.Text(
                    itemLineText,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                );

                pw.Widget finalItemWidget = itemTextWidget;
                final String trimmedNote = d.catatanItem?.trim() ?? '';
                if (trimmedNote.isNotEmpty) {
                  final int noteCharsPerLine = leftPadding >= 24 ? 35 : 38;
                  estimatedHeight +=
                      _estimateWrappedLines(trimmedNote, noteCharsPerLine) *
                      noteLineHeight;

                  finalItemWidget = pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      itemTextWidget,
                      pw.Padding(
                        padding: pw.EdgeInsets.only(left: leftPadding),
                        child: pw.Text(
                          trimmedNote,
                          style: pw.TextStyle(
                            fontSize: 7,
                            fontStyle: pw.FontStyle.italic,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ),
                    ],
                  );
                }

                currentVendorWidgets.add(finalItemWidget);
                if (itemIdx < items.length - 1) {
                  currentVendorWidgets.add(pw.SizedBox(height: 2));
                  estimatedHeight += 2.0;
                }
              }

              vendorBlocks.add((
                order: blockOrder++,
                estimatedHeight: estimatedHeight,
                widget: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: currentVendorWidgets,
                ),
              ));
            }

            // Sort descending by estimated height (tallest first, shortest last)
            vendorBlocks.sort((a, b) {
              final cmp = b.estimatedHeight.compareTo(a.estimatedHeight);
              return cmp != 0 ? cmp : a.order.compareTo(b.order);
            });

            // Greedily assign each block to the shortest of the 3 column buckets,
            // splitting into safe page-sized masonry bands if a single band would
            // exceed the printable height of an A4 page inside pw.MultiPage.
            final List<List<List<pw.Widget>>> masonryBands = [];
            List<List<pw.Widget>> currentColumns = List.generate(
              columnCount,
              (_) => <pw.Widget>[],
            );
            List<double> currentHeights = List<double>.filled(columnCount, 0.0);

            for (final block in vendorBlocks) {
              int targetCol = 0;
              for (int c = 1; c < columnCount; c++) {
                if (currentHeights[c] < currentHeights[targetCol]) {
                  targetCol = c;
                }
              }

              final double addedHeight = currentColumns[targetCol].isEmpty
                  ? block.estimatedHeight
                  : vendorBlockGap + block.estimatedHeight;

              if (currentColumns[targetCol].isNotEmpty &&
                  currentHeights[targetCol] + addedHeight >
                      maxMasonryBandHeight) {
                masonryBands.add(currentColumns);
                currentColumns = List.generate(
                  columnCount,
                  (_) => <pw.Widget>[],
                );
                currentHeights = List<double>.filled(columnCount, 0.0);
                targetCol = 0;
              }

              if (currentColumns[targetCol].isNotEmpty) {
                currentColumns[targetCol].add(
                  pw.SizedBox(height: vendorBlockGap),
                );
                currentHeights[targetCol] += vendorBlockGap;
              }
              currentColumns[targetCol].add(block.widget);
              currentHeights[targetCol] += block.estimatedHeight;
            }

            if (currentColumns.any((col) => col.isNotEmpty)) {
              masonryBands.add(currentColumns);
            }

            for (int b = 0; b < masonryBands.length; b++) {
              final bandCols = masonryBands[b];
              page2Widgets.add(
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: bandCols[0].isNotEmpty
                            ? bandCols[0]
                            : [pw.SizedBox()],
                      ),
                    ),
                    pw.SizedBox(width: columnGutter),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: bandCols[1].isNotEmpty
                            ? bandCols[1]
                            : [pw.SizedBox()],
                      ),
                    ),
                    pw.SizedBox(width: columnGutter),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: bandCols[2].isNotEmpty
                            ? bandCols[2]
                            : [pw.SizedBox()],
                      ),
                    ),
                  ],
                ),
              );
              if (b < masonryBands.length - 1) {
                page2Widgets.add(pw.SizedBox(height: vendorBlockGap));
              }
            }
          }

          return page2Widgets;
        },
      ),
    );

    // --- RENDER PAGE 3 (Syarat & Ketentuan) ---
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        header: (pw.Context context) {
          return pw.Center(
            child: logoImage != null
                ? pw.Image(logoImage, height: 60)
                : pw.Container(
                    width: 60,
                    height: 60,
                    color: PdfColors.grey300,
                    child: pw.Center(
                      child: pw.Text(
                        'LOGO',
                        style: pw.TextStyle(
                          color: PdfColors.grey700,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
          );
        },
        build: (pw.Context context) {
          return [
            pw.SizedBox(height: 32),
            pw.Center(
              child: pw.Text(
                (woSettings?.kalimatTerimakasih != null &&
                        woSettings!.kalimatTerimakasih.isNotEmpty)
                    ? woSettings.kalimatTerimakasih
                    : 'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
                style: pw.TextStyle(
                  fontSize: 13,
                  color: PdfColors.grey900,
                  fontWeight: pw.FontWeight.bold,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.SizedBox(height: 32),
            pw.Text(
              'SYARAT & KETENTUAN',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              (woSettings?.syaratKetentuan != null &&
                      woSettings!.syaratKetentuan.isNotEmpty)
                  ? woSettings.syaratKetentuan
                  : 'Belum ada syarat & ketentuan.',
              style: const pw.TextStyle(fontSize: 10, lineSpacing: 4),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }
}
