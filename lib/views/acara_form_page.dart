import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/acara_controller.dart';
import '../controllers/klien_controller.dart';
import '../models/klien_model.dart';

class AcaraFormPage extends StatefulWidget {
  const AcaraFormPage({Key? key}) : super(key: key);

  @override
  State<AcaraFormPage> createState() => _AcaraFormPageState();
}

class _AcaraFormPageState extends State<AcaraFormPage> {
  final AcaraController acaraController = Get.find<AcaraController>();
  final KlienController klienController = Get.find<KlienController>();

  int? _selectedKlienId;
  DateTime? _selectedDate;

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

  void _onSave() async {
    if (_selectedKlienId == null) {
      Get.snackbar('Error', 'Silakan pilih Klien');
      return;
    }
    if (_selectedDate == null) {
      Get.snackbar('Error', 'Silakan pilih Tanggal Acara');
      return;
    }

    int newId = await acaraController.createAcara(_selectedKlienId!, _selectedDate!);
    Get.offNamed('/acara-detail', arguments: newId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Acara Baru'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(() {
              if (klienController.klienList.isEmpty) return const Text('Belum ada data Klien. Silakan tambah di Master Data.');
              return DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'Pilih Klien', border: OutlineInputBorder()),
                value: _selectedKlienId,
                items: klienController.klienList.map((klien) {
                  return DropdownMenuItem<int>(
                    value: klien.id,
                    child: Text(klien.displayName),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedKlienId = val;
                  });
                },
              );
            }),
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
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _onSave,
                child: const Text('Simpan & Lanjutkan'),
              ),
            )
          ],
        ),
      ),
    );
  }
}
