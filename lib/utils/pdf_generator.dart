import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/invoice_model.dart';
import '../models/paket_model.dart';

class PdfGenerator {
  static Future<Uint8List> generateInvoice(InvoiceModel invoice, PaketModel? paket) async {
    final pdf = pw.Document();

    final String namaPaket = paket?.namaPaket ?? 'Paket Tidak Diketahui';
    final String hargaDasar = paket != null ? 'Rp ${paket.hargaDasar}' : '-';
    final String totalBiaya = 'Rp ${invoice.totalBiaya}';
    final String nominalDp = 'Rp ${invoice.nominalDp}';
    final String sisaTagihan = 'Rp ${invoice.sisaTagihan}';
    
    final bool isLunas = invoice.isLunas;
    final String statusText = isLunas ? 'LUNAS' : 'BELUM LUNAS';
    final PdfColor statusColor = isLunas ? PdfColors.green800 : PdfColors.red800;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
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
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text('Jl. Contoh Alamat No. 123, Kota, Negara'),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'INVOICE',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey800,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text('#INV-${invoice.id}'),
                      pw.Text(
                        'Tanggal: ${invoice.tanggalAcara.toLocal().toString().split(' ')[0]}',
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 32),
              
              // Client Details
              pw.Text('Detail Klien:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 4),
              pw.Text('Nama Pengantin: ${invoice.namaPengantin}'),
              pw.SizedBox(height: 24),
              
              // Service Table
              pw.TableHelper.fromTextArray(
                headers: ['Deskripsi Layanan', 'Harga Dasar', 'Total Biaya'],
                data: [
                  [namaPaket, hargaDasar, totalBiaya],
                ],
                border: pw.TableBorder.all(color: PdfColors.grey400),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                cellHeight: 30,
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerRight,
                  2: pw.Alignment.centerRight,
                },
              ),
              pw.SizedBox(height: 24),

              // Payment Summary
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 250,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Total Biaya:'),
                            pw.Text(totalBiaya),
                          ],
                        ),
                        pw.SizedBox(height: 8),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Nominal DP (Dibayar):'),
                            pw.Text(nominalDp),
                          ],
                        ),
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Sisa Tagihan:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                            pw.Text(sisaTagihan, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          ],
                        ),
                        pw.SizedBox(height: 16),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Status Pembayaran:'),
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
              
              pw.Spacer(),
              
              // Footer
              pw.Center(
                child: pw.Text(
                  'Terima kasih telah mempercayakan momen spesial Anda kepada kami.',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }
}
