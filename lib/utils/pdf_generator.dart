import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/acara_model.dart';
import '../models/klien_model.dart';
import 'date_formatter.dart';
import '../models/acara_detail_item_model.dart';
import '../models/termin_model.dart';
import '../models/item_model.dart';
import '../models/vendor_model.dart';
import '../models/paket_vendor_model.dart';
import '../utils/thousand_formatter.dart';

class PdfGenerator {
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
  }) async {
    
    final pdf = pw.Document();

    final totalDibayar = termins.fold(0, (sum, t) => sum + t.nominal);
    final sisaTagihan = hargaJualDeal - totalDibayar;
    
    final String statusText = acara.isLunas ? 'LUNAS' : 'BELUM LUNAS';
    final PdfColor statusColor = acara.isLunas ? PdfColors.green800 : PdfColors.red800;

    final int totalCollab = details.fold(0, (sum, d) => sum + d.hargaCollab);
    final int marginWoValue = acara.tipeMargin == 'persentase'
        ? (totalCollab * (acara.marginWo ?? 0) ~/ 100)
        : (acara.marginWo ?? 0);
    final String marginLabel = acara.tipeMargin == 'persentase'
        ? '${acara.marginWo ?? 0}%'
        : 'Nominal';

    // --- PAGE 1 DATA ---
    final priceCarryingItems = details.where((d) => d.isPaketParent || d.paketVendorRefId == null).toList();
    final Map<int, List<AcaraDetailItemModel>> vendorGroupedPriceItems = {};
    
    for (var d in priceCarryingItems) {
       int vendorId = 0;
       if (d.isPaketParent) {
          final pv = paketVendors.firstWhere((p) => p.id == d.paketVendorRefId, orElse: () => PaketVendorModel(vendorId: 0, namaPaketVendor: 'Unknown', hargaCollab: 0, hargaPublish: 0));
          vendorId = pv.vendorId;
       } else {
          final item = masterItems.firstWhere((i) => i.id == d.itemId, orElse: () => ItemModel(vendorId: 0, namaItem: 'Unknown', hargaDasar: 0, hargaCollab: 0, hargaPublish: 0));
          vendorId = item.vendorId;
       }
       vendorGroupedPriceItems.putIfAbsent(vendorId, () => []).add(d);
    }

    List<List<String>> tableDataPage1 = [];
    for (var vendorId in vendorGroupedPriceItems.keys) {
       final vendor = vendors.firstWhere((v) => v.id == vendorId, orElse: () => VendorModel(id: 0, namaVendor: 'Unknown', kategori: 'Lainnya'));
       final items = vendorGroupedPriceItems[vendorId]!;
       
       final int sumBeli = items.fold(0, (sum, d) => sum + d.hargaCollab);
       final int sumJual = items.fold(0, (sum, d) => sum + d.hargaPublish);
       
       if (isInternal) {
         tableDataPage1.add(['${vendor.kategori} by ${vendor.namaVendor}', 'Rp ${ThousandSeparatorFormatter.format(sumBeli)}', 'Rp ${ThousandSeparatorFormatter.format(sumJual)}']);
       } else {
         tableDataPage1.add(['${vendor.kategori} by ${vendor.namaVendor}', 'Rp ${ThousandSeparatorFormatter.format(sumJual)}']);
       }
    }

    if (tableDataPage1.isEmpty) {
      if (isInternal) {
         tableDataPage1.add(['Tidak ada item', '-', '-']);
      } else {
         tableDataPage1.add(['Tidak ada item', '-']);
      }
    }

    // --- PAGE 2 DATA ---
    final Map<int, List<AcaraDetailItemModel>> vendorGroupedAllItems = {};
    for (var d in details) {
       int vendorId = 0;
       if (d.isPaketParent) {
          final pv = paketVendors.firstWhere((p) => p.id == d.paketVendorRefId, orElse: () => PaketVendorModel(vendorId: 0, namaPaketVendor: 'Unknown', hargaCollab: 0, hargaPublish: 0));
          vendorId = pv.vendorId;
       } else {
          final item = masterItems.firstWhere((i) => i.id == d.itemId, orElse: () => ItemModel(vendorId: 0, namaItem: 'Unknown', hargaDasar: 0, hargaCollab: 0, hargaPublish: 0));
          vendorId = item.vendorId;
       }
       vendorGroupedAllItems.putIfAbsent(vendorId, () => []).add(d);
    }
    
    List<List<String>> tableDataPage2 = [];
    for (var vendorId in vendorGroupedAllItems.keys) {
       final vendor = vendors.firstWhere((v) => v.id == vendorId, orElse: () => VendorModel(id: 0, namaVendor: 'Unknown', kategori: 'Lainnya'));
       final items = vendorGroupedAllItems[vendorId]!;
       
       // Vendor Header Row
       if (isInternal) {
          tableDataPage2.add(['${vendor.kategori} by ${vendor.namaVendor}', '', '', '']);
       } else {
          tableDataPage2.add(['${vendor.kategori} by ${vendor.namaVendor}', '']);
       }

       for (var d in items) {
          if (d.isPaketParent) {
             final pv = paketVendors.firstWhere((p) => p.id == d.paketVendorRefId, orElse: () => PaketVendorModel(vendorId: 0, namaPaketVendor: 'Unknown', hargaCollab: 0, hargaPublish: 0));
             if (isInternal) {
               tableDataPage2.add(['  [Paket] ${pv.namaPaketVendor}', 'Rp ${ThousandSeparatorFormatter.format(d.hargaCollab)}', 'Rp ${ThousandSeparatorFormatter.format(d.hargaPublish)}', '']);
             } else {
               tableDataPage2.add(['  [Paket] ${pv.namaPaketVendor}', 'Rp ${ThousandSeparatorFormatter.format(d.hargaPublish)}']);
             }
          } else if (d.paketVendorRefId != null) {
             final item = masterItems.firstWhere((i) => i.id == d.itemId, orElse: () => ItemModel(vendorId: 0, namaItem: 'Unknown', hargaDasar: 0, hargaCollab: 0, hargaPublish: 0));
             if (isInternal) {
               tableDataPage2.add(['    • ${item.namaItem}', '-', '-', 'Paket']);
             } else {
               tableDataPage2.add(['    • ${item.namaItem}', 'Paket']);
             }
          } else {
             final item = masterItems.firstWhere((i) => i.id == d.itemId, orElse: () => ItemModel(vendorId: 0, namaItem: 'Unknown', hargaDasar: 0, hargaCollab: 0, hargaPublish: 0));
             if (isInternal) {
               tableDataPage2.add(['  • ${item.namaItem}', 'Rp ${ThousandSeparatorFormatter.format(d.hargaCollab)}', 'Rp ${ThousandSeparatorFormatter.format(d.hargaPublish)}', '']);
             } else {
               tableDataPage2.add(['  • ${item.namaItem}', 'Rp ${ThousandSeparatorFormatter.format(d.hargaPublish)}']);
             }
          }
       }
    }

    if (tableDataPage2.isEmpty) {
      if (isInternal) {
         tableDataPage2.add(['Tidak ada item', '-', '-', '-']);
      } else {
         tableDataPage2.add(['Tidak ada item', '-']);
      }
    }

    // Builder Helper
    pw.Widget buildHeader() {
      return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'NPT Wedding Organizer',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Text('Solusi Pernikahan Impian Anda'),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                isInternal ? 'REKAP INTERNAL' : 'INVOICE',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800),
              ),
              pw.SizedBox(height: 4),
              pw.Text(isInternal ? '#REKAP-${acara.id}' : '#INV-${acara.id}'),
              pw.Text('Tanggal Acara: ${DateFormatter.format(acara.tanggalAcara)}'),
            ],
          ),
        ],
      );
    }

    // --- RENDER PAGE 1 (Ringkasan Pembayaran) ---
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            buildHeader(),
            pw.SizedBox(height: 24),
            pw.Text('Detail Klien:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('Nama: ${klien.displayName}'),
            pw.Text('Kontak: ${klien.kontak}'),
            pw.SizedBox(height: 24),
            
            pw.Text('Ringkasan Vendor:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: isInternal 
                  ? ['Kategori / Vendor', 'Total Modal (Beli)', 'Total Jual']
                  : ['Kategori / Vendor', 'Total Harga'],
              data: tableDataPage1,
              border: pw.TableBorder.all(color: PdfColors.grey400),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
              cellHeight: 30,
              cellAlignments: isInternal
                  ? { 0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight, 2: pw.Alignment.centerRight }
                  : { 0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight },
            ),
            pw.SizedBox(height: 24),

            // Summary Section
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Container(
                  width: isInternal ? 320 : 280,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      if (!isInternal) ...[
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Item (Harga Market):'),
                            pw.Text('Rp ${ThousandSeparatorFormatter.format(totalPublish)}'),
                          ],
                        ),
                        if (diskonBerkahNPT != 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('Diskon Berkah NPT:', style: pw.TextStyle(color: diskonBerkahNPT < 0 ? PdfColors.red800 : PdfColors.green800)),
                              pw.Text(
                                diskonBerkahNPT > 0 ? '- Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT)}' : '+ Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT.abs())}',
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: diskonBerkahNPT < 0 ? PdfColors.red800 : PdfColors.green800),
                              ),
                            ],
                          ),
                        ],
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Grand Total (Harga Deal):', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                            pw.Text('Rp ${ThousandSeparatorFormatter.format(hargaJualDeal)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        pw.SizedBox(height: 8),
                      ] else ...[
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Modal (Collab):'),
                            pw.Text('Rp ${ThousandSeparatorFormatter.format(totalCollab)}'),
                          ],
                        ),
                        pw.SizedBox(height: 6),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('+ Margin WO ($marginLabel):'),
                            pw.Text('Rp ${ThousandSeparatorFormatter.format(marginWoValue)}'),
                          ],
                        ),
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('= Harga Jual Deal:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                            pw.Text('Rp ${ThousandSeparatorFormatter.format(hargaJualDeal)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        pw.SizedBox(height: 12),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Jual (Publish):'),
                            pw.Text('Rp ${ThousandSeparatorFormatter.format(totalPublish)}'),
                          ],
                        ),
                        if (diskonBerkahNPT != 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('Diskon Berkah NPT:', style: pw.TextStyle(color: diskonBerkahNPT < 0 ? PdfColors.red800 : PdfColors.green800)),
                              pw.Text(
                                diskonBerkahNPT > 0 ? '- Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT)}' : '+ Rp ${ThousandSeparatorFormatter.format(diskonBerkahNPT.abs())}',
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: diskonBerkahNPT < 0 ? PdfColors.red800 : PdfColors.green800),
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
                          pw.Text('Rp ${ThousandSeparatorFormatter.format(totalDibayar)}'),
                        ],
                      ),
                      pw.Divider(color: PdfColors.grey400),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Sisa Tagihan:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          pw.Text('Rp ${ThousandSeparatorFormatter.format(sisaTagihan > 0 ? sisaTagihan : 0)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        ],
                      ),
                      pw.SizedBox(height: 16),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Status:'),
                          pw.Text(
                            statusText,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: statusColor),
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
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            buildHeader(),
            pw.SizedBox(height: 24),
            pw.Text('Rincian Layanan / Printilan:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: isInternal 
                  ? ['Deskripsi Layanan', 'Harga Beli (Modal)', 'Harga Jual', 'Keterangan']
                  : ['Deskripsi Layanan', 'Harga'],
              data: tableDataPage2,
              border: pw.TableBorder.all(color: PdfColors.grey400),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
              cellHeight: 25,
              cellAlignments: isInternal
                  ? { 0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight, 2: pw.Alignment.centerRight, 3: pw.Alignment.center }
                  : { 0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight },
            ),
            pw.SizedBox(height: 32),
            pw.Center(
              child: pw.Text(
                'Terima kasih telah mempercayakan momen spesial Anda kepada kami.',
                style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                textAlign: pw.TextAlign.center,
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }
}
