import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/invoice_controller.dart';
import '../models/invoice_model.dart';

class FormInvoicePage extends StatefulWidget {
  const FormInvoicePage({Key? key}) : super(key: key);

  @override
  State<FormInvoicePage> createState() => _FormInvoicePageState();
}

class _FormInvoicePageState extends State<FormInvoicePage> {
  final _formKey = GlobalKey<FormState>();
  final InvoiceController controller = Get.find<InvoiceController>();

  final _namaPengantinCtrl = TextEditingController();
  final _totalBiayaCtrl = TextEditingController();
  final _nominalDpCtrl = TextEditingController();

  DateTime? _selectedDate;
  int? _selectedPaketId;

  // Auto-calculated sisa tagihan
  int _sisaTagihan = 0;

  InvoiceModel? _existingInvoice;

  @override
  void initState() {
    super.initState();
    _existingInvoice = Get.arguments as InvoiceModel?;
    
    if (_existingInvoice != null) {
      _namaPengantinCtrl.text = _existingInvoice!.namaPengantin;
      _selectedDate = _existingInvoice!.tanggalAcara;
      _selectedPaketId = _existingInvoice!.paketId;
      _totalBiayaCtrl.text = _existingInvoice!.totalBiaya.toString();
      _nominalDpCtrl.text = _existingInvoice!.nominalDp.toString();
      _sisaTagihan = _existingInvoice!.sisaTagihan;
    }
  }

  @override
  void dispose() {
    _namaPengantinCtrl.dispose();
    _totalBiayaCtrl.dispose();
    _nominalDpCtrl.dispose();
    super.dispose();
  }

  void _calculateSisa() {
    int total = int.tryParse(_totalBiayaCtrl.text) ?? 0;
    int dp = int.tryParse(_nominalDpCtrl.text) ?? 0;
    setState(() {
      _sisaTagihan = total - dp;
    });
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _onSave() {
    if (_formKey.currentState!.validate()) {
      if (_selectedDate == null) {
        Get.snackbar('Error', 'Silakan pilih tanggal acara');
        return;
      }
      if (_selectedPaketId == null) {
        Get.snackbar('Error', 'Silakan pilih paket');
        return;
      }

      int total = int.parse(_totalBiayaCtrl.text);
      int dp = int.parse(_nominalDpCtrl.text);

      if (_existingInvoice == null) {
        // Create
        controller.createInvoice(
          namaPengantin: _namaPengantinCtrl.text,
          tanggalAcara: _selectedDate!,
          paketId: _selectedPaketId!,
          totalBiaya: total,
          nominalDp: dp,
        );
      } else {
        // Update
        controller.updateInvoice(
          id: _existingInvoice!.id!,
          namaPengantin: _namaPengantinCtrl.text,
          tanggalAcara: _selectedDate!,
          paketId: _selectedPaketId!,
          totalBiaya: total,
          nominalDp: dp,
        );
      }
      Get.back(); // Return to previous screen
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _existingInvoice != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Invoice' : 'Buat Invoice Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _namaPengantinCtrl,
                decoration: const InputDecoration(labelText: 'Nama Pengantin', border: OutlineInputBorder()),
                validator: (value) => value == null || value.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Tanggal Acara', border: OutlineInputBorder()),
                  child: Text(_selectedDate == null 
                      ? 'Pilih Tanggal' 
                      : _selectedDate!.toLocal().toString().split(' ')[0]),
                ),
              ),
              const SizedBox(height: 16),

              Obx(() {
                if (controller.paketList.isEmpty) return const Text('Memuat paket...');
                return DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: 'Pilihan Paket', border: OutlineInputBorder()),
                  value: _selectedPaketId,
                  items: controller.paketList.map((paket) {
                    return DropdownMenuItem<int>(
                      value: paket.id,
                      child: Text(paket.namaPaket),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedPaketId = val;
                      if (!isEdit && val != null) {
                        // Auto fill total biaya based on base price for new invoices
                        final selectedPaket = controller.getPaketById(val);
                        if (selectedPaket != null) {
                          _totalBiayaCtrl.text = selectedPaket.hargaDasar.toString();
                          _calculateSisa();
                        }
                      }
                    });
                  },
                  validator: (value) => value == null ? 'Pilih salah satu' : null,
                );
              }),
              const SizedBox(height: 16),

              TextFormField(
                controller: _totalBiayaCtrl,
                decoration: const InputDecoration(labelText: 'Total Biaya', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                onChanged: (_) => _calculateSisa(),
                validator: (value) => value == null || value.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nominalDpCtrl,
                decoration: const InputDecoration(labelText: 'Nominal DP / Dibayar', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                onChanged: (_) => _calculateSisa(),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Wajib diisi';
                  int dp = int.tryParse(value) ?? 0;
                  int total = int.tryParse(_totalBiayaCtrl.text) ?? 0;
                  if (dp > total) return 'DP tidak boleh lebih dari total biaya';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              InputDecorator(
                decoration: const InputDecoration(labelText: 'Sisa Tagihan (Auto)', border: OutlineInputBorder(), fillColor: Colors.black12, filled: true),
                child: Text('Rp $_sisaTagihan', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _onSave,
                  child: const Text('Simpan Invoice'),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
