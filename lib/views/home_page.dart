import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';
import '../controllers/invoice_controller.dart';
import '../models/invoice_model.dart';
import '../utils/pdf_generator.dart';

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final InvoiceController controller = Get.find<InvoiceController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard WO'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Obx(() {
            int total = controller.invoiceList.length;
            int lunas = controller.invoiceList.where((i) => i.isLunas).length;
            int belum = total - lunas;

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(child: _buildSummaryCard('Total', total.toString(), Colors.blue)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildSummaryCard('Lunas', lunas.toString(), Colors.green)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildSummaryCard('Belum Lunas', belum.toString(), Colors.orange)),
                ],
              ),
            );
          }),
          const Divider(),
          // List Section
          Expanded(
            child: Obx(() {
              if (controller.invoiceList.isEmpty) {
                return const Center(child: Text('Belum ada data invoice.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: controller.invoiceList.length,
                itemBuilder: (context, index) {
                  final invoice = controller.invoiceList[index];
                  final paket = controller.getPaketById(invoice.paketId);
                  final isLunas = invoice.isLunas;

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                    child: InkWell(
                      onTap: () {
                        Get.toNamed('/form-invoice', arguments: invoice);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  invoice.namaPengantin,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isLunas ? Colors.green.shade100 : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    isLunas ? 'Lunas' : 'Belum Lunas',
                                    style: TextStyle(
                                      color: isLunas ? Colors.green.shade800 : Colors.orange.shade800,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Tanggal: ${invoice.tanggalAcara.toLocal().toString().split(' ')[0]}'),
                            Text('Paket: ${paket?.namaPaket ?? "Tidak diketahui"}'),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.menu_book, color: Colors.blue),
                                  tooltip: 'Buku Tamu',
                                  onPressed: () {
                                    Get.toNamed('/buku-tamu', arguments: {
                                      'acaraId': invoice.id,
                                      'namaPengantin': invoice.namaPengantin,
                                      'tanggalAcara': invoice.tanggalAcara,
                                    });
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                                  tooltip: 'PDF Invoice',
                                  onPressed: () async {
                                    final paket = controller.getPaketById(invoice.paketId);
                                    final pdfBytes = await PdfGenerator.generateInvoice(invoice, paket);
                                    await Printing.layoutPdf(
                                      onLayout: (format) => pdfBytes,
                                      name: 'Invoice_WO_${invoice.namaPengantin}_${invoice.id}',
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.grey),
                                  tooltip: 'Hapus',
                                  onPressed: () {
                                    Get.defaultDialog(
                                      title: 'Hapus Invoice?',
                                      middleText: 'Data tidak dapat dikembalikan.',
                                      textConfirm: 'Hapus',
                                      textCancel: 'Batal',
                                      confirmTextColor: Colors.white,
                                      onConfirm: () {
                                        controller.deleteInvoice(invoice.id!);
                                        Get.back();
                                      },
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed('/form-invoice'),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String count, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(count, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
