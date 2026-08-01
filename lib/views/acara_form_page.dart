import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/acara_controller.dart';
import '../controllers/klien_controller.dart';
import '../controllers/paket_controller.dart';
import '../models/klien_model.dart';

class AcaraFormPage extends StatefulWidget {
  const AcaraFormPage({Key? key}) : super(key: key);

  @override
  State<AcaraFormPage> createState() => _AcaraFormPageState();
}

class _AcaraFormPageState extends State<AcaraFormPage> {
  final AcaraController acaraController = Get.find<AcaraController>();
  final KlienController klienController = Get.find<KlienController>();
  final PaketController paketController = Get.find<PaketController>();

  final RxBool isNewClient = false.obs;

  int? _selectedKlienId;
  String? _selectedTempatAcara;
  int? _selectedMasterPaketId;

  final _tanggalCtrl = TextEditingController();
  final _waktuAcaraCtrl = TextEditingController();
  final _priaCtrl = TextEditingController();
  final _wanitaCtrl = TextEditingController();
  final _kontakCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      String formatted = '${picked.day} ${months[picked.month - 1]} ${picked.year}';
      setState(() {
        _tanggalCtrl.text = formatted;
      });
    }
  }

  void _onSave() async {
    String tgl = _tanggalCtrl.text.trim();
    if (tgl.isEmpty) {
      Get.snackbar('Error', 'Silakan isi Tanggal Acara');
      return;
    }

    if (isNewClient.value) {
      String pria = _priaCtrl.text.trim();
      String wanita = _wanitaCtrl.text.trim();
      String kontak = _kontakCtrl.text.trim();
      String alamat = _alamatCtrl.text.trim();

      if (pria.isEmpty && wanita.isEmpty) {
        Get.snackbar('Error', 'Minimal isi salah satu nama (CPP atau CPW)');
        return;
      }

      int newId = await klienController.addKlienAndReturnId(pria, wanita, kontak, alamat: alamat.isEmpty ? null : alamat);
      int acaraId = await acaraController.createAcara(newId, tgl, waktuAcara: _waktuAcaraCtrl.text.trim().isEmpty ? null : _waktuAcaraCtrl.text.trim(), tempatAcara: _selectedTempatAcara, masterPaketId: _selectedMasterPaketId);
      Get.offNamed('/acara-detail', arguments: acaraId);
    } else {
      if (_selectedKlienId == null) {
        Get.snackbar('Error', 'Silakan pilih Klien Master');
        return;
      }
      int acaraId = await acaraController.createAcara(_selectedKlienId!, tgl, waktuAcara: _waktuAcaraCtrl.text.trim().isEmpty ? null : _waktuAcaraCtrl.text.trim(), tempatAcara: _selectedTempatAcara, masterPaketId: _selectedMasterPaketId);
      Get.offNamed('/acara-detail', arguments: acaraId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Acara Baru'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(() => SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Pilih Klien Master')),
                  ButtonSegment(value: true, label: Text('Input Klien Baru')),
                ],
                selected: {isNewClient.value},
                onSelectionChanged: (Set<bool> newSelection) {
                  isNewClient.value = newSelection.first;
                },
              )),
              const SizedBox(height: 16),
              Obx(() {
                if (isNewClient.value) {
                  return Column(
                    children: [
                      TextField(controller: _priaCtrl, decoration: const InputDecoration(labelText: 'Nama Pengantin Pria', border: OutlineInputBorder())),
                      const SizedBox(height: 16),
                      TextField(controller: _wanitaCtrl, decoration: const InputDecoration(labelText: 'Nama Pengantin Wanita', border: OutlineInputBorder())),
                      const SizedBox(height: 16),
                      TextField(controller: _kontakCtrl, decoration: const InputDecoration(labelText: 'Kontak', border: OutlineInputBorder())),
                      const SizedBox(height: 16),
                      TextField(controller: _alamatCtrl, decoration: const InputDecoration(labelText: 'Alamat (Opsional)', border: OutlineInputBorder())),
                    ],
                  );
                } else {
                  if (klienController.klienList.isEmpty) return const Text('Belum ada data Klien. Silakan tambah di Master Data atau input Klien Baru.');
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
                }
              }),
              const SizedBox(height: 16),
              TextField(
                controller: _tanggalCtrl,
                decoration: InputDecoration(
                  labelText: 'Tanggal Acara (Bisa diisi manual atau pilih kalender)',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: _pickDate,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _waktuAcaraCtrl,
                decoration: const InputDecoration(
                  labelText: 'Waktu Acara (contoh: 07.00-14.00 WIB)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Tempat Acara', border: OutlineInputBorder()),
                value: _selectedTempatAcara,
                items: const [
                  DropdownMenuItem(value: null, child: Text('-- Belum Pilih --')),
                  DropdownMenuItem(value: 'Gedung', child: Text('Gedung')),
                  DropdownMenuItem(value: 'Semi Outdoor', child: Text('Semi Outdoor')),
                  DropdownMenuItem(value: 'Rumah', child: Text('Rumah')),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedTempatAcara = val;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                decoration: const InputDecoration(labelText: 'Pilihan Paket (Template)', border: OutlineInputBorder()),
                value: _selectedMasterPaketId,
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('-- Custom Budget / Belum Pilih --')),
                  ...paketController.paketList.map((paket) {
                    return DropdownMenuItem<int?>(
                      value: paket.id,
                      child: Text('${paket.namaPaket} (Rp ${paket.hargaPaket})'),
                    );
                  }).toList(),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedMasterPaketId = val;
                  });
                },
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
      ),
    );
  }
}
