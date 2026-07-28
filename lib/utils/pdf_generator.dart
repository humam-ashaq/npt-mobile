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
  }) async {
    
    final pdf = pw.Document();

    final totalDibayar = termins.fold(0, (sum, t) => sum + t.nominal);
    final sisaTagihan = hargaJualDeal - totalDibayar;
    
    final String statusText = acara.isLunas ? 'LUNAS' : 'BELUM LUNAS';
    final PdfColor statusColor = acara.isLunas ? PdfColors.green800 : PdfColors.red800;

    // Calculate internal breakdown numbers
    final int totalCollab = details.fold(0, (sum, d) => sum + d.hargaCollab);
    final int marginWoValue = acara.tipeMargin == 'persentase'
        ? (totalCollab * (acara.marginWo ?? 0) ~/ 100)
        : (acara.marginWo ?? 0);
    final String marginLabel = acara.tipeMargin == 'persentase'
        ? '${acara.marginWo ?? 0}%'
        : 'Nominal';

    // Build table data
    List<List<String>> tableData = [];
    for (var d in details) {
      final item = masterItems.firstWhere(
        (i) => i.id == d.itemId, 
        orElse: () => ItemModel(vendorId: 0, namaItem: 'Unknown', hargaDasar: 0, hargaCollab: 0, hargaPublish: 0),
      );
      if (isInternal) {
        final vendor = vendors.firstWhere(
          (v) => v.id == item.vendorId, 
          orElse: () => VendorModel(id: 0, namaVendor: '-', kategori: '-'),
        );
        tableData.add([item.namaItem, vendor.namaVendor, 'Rp ${d.hargaCollab}', 'Rp ${d.hargaPublish}']);
      } else {
        tableData.add([item.namaItem, 'Rp ${d.hargaPublish}']);
      }
    }
    if (tableData.isEmpty) {
      if (isInternal) {
        tableData.add(['Tidak ada item', '-', '-', '-']);
      } else {
        tableData.add(['Tidak ada item', '-']);
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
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
                    pw.Text('Jl. Contoh Alamat No. 123, Kota, Negara'),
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
            ),
            pw.SizedBox(height: 32),
            
            // Client Details
            pw.Text('Detail Klien:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('Nama: ${klien.displayName}'),
            pw.Text('Kontak: ${klien.kontak}'),
            pw.SizedBox(height: 24),
            
            // Service Table
            pw.Text('Daftar Layanan:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: isInternal 
                  ? ['Deskripsi Layanan', 'Vendor', 'Harga Beli (Modal)', 'Harga Jual']
                  : ['Deskripsi Layanan', 'Harga'],
              data: tableData,
              border: pw.TableBorder.all(color: PdfColors.grey400),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
              cellHeight: 30,
              cellAlignments: isInternal
                  ? {
                      0: pw.Alignment.centerLeft,
                      1: pw.Alignment.centerLeft,
                      2: pw.Alignment.centerRight,
                      3: pw.Alignment.centerRight,
                    }
                  : {
                      0: pw.Alignment.centerLeft,
                      1: pw.Alignment.centerRight,
                    },
            ),
            pw.SizedBox(height: 24),

            // Payment Summary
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
                            pw.Text('Rp $totalPublish'),
                          ],
                        ),
                        if (diskonBerkahNPT != 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('Diskon Berkah NPT:', style: pw.TextStyle(color: diskonBerkahNPT < 0 ? PdfColors.red800 : PdfColors.green800)),
                              pw.Text(
                                diskonBerkahNPT > 0 ? '- Rp $diskonBerkahNPT' : '+ Rp ${diskonBerkahNPT.abs()}',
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
                            pw.Text('Rp $hargaJualDeal', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        pw.SizedBox(height: 8),
                      ] else ...[
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Modal (Collab):'),
                            pw.Text('Rp $totalCollab'),
                          ],
                        ),
                        pw.SizedBox(height: 6),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('+ Margin WO ($marginLabel):'),
                            pw.Text('Rp $marginWoValue'),
                          ],
                        ),
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('= Harga Jual Deal:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                            pw.Text('Rp $hargaJualDeal', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        pw.SizedBox(height: 12),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Jual (Publish):'),
                            pw.Text('Rp $totalPublish'),
                          ],
                        ),
                        if (diskonBerkahNPT != 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('Diskon Berkah NPT:', style: pw.TextStyle(color: diskonBerkahNPT < 0 ? PdfColors.red800 : PdfColors.green800)),
                              pw.Text(
                                diskonBerkahNPT > 0 ? '- Rp $diskonBerkahNPT' : '+ Rp ${diskonBerkahNPT.abs()}',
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
                          pw.Text('Rp $totalDibayar'),
                        ],
                      ),
                      pw.Divider(color: PdfColors.grey400),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Sisa Tagihan:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          pw.Text('Rp ${sisaTagihan > 0 ? sisaTagihan : 0}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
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
            
            pw.SizedBox(height: 48),
            
            // Footer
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
