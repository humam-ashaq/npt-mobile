import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/klien_controller.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/controllers/paket_controller.dart';

class AcaraFormPage extends StatefulWidget {
  const AcaraFormPage({Key? key}) : super(key: key);

  @override
  State<AcaraFormPage> createState() => _AcaraFormPageState();
}

class _AcaraFormPageState extends State<AcaraFormPage> {
  final AcaraController acaraController = Get.find<AcaraController>();
  final KlienController klienController = Get.find<KlienController>();
  final PaketController paketController = Get.find<PaketController>();

  final RxBool isNewClient = true.obs; // Changed to true by default
  final RxString kategoriTempat = ''.obs;

  int? _selectedKlienId;
  int? _selectedMasterPaketId;

  final _tanggalCtrl = TextEditingController();
  final _waktuAcaraCtrl = TextEditingController();
  final _priaCtrl = TextEditingController();
  final _wanitaCtrl = TextEditingController();
  final _kontakCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _detailTempatCtrl = TextEditingController();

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

  Future<void> _pickTime() async {
    TimeOfDay? start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 0),
      helpText: 'PILIH JAM MULAI',
    );
    if (start != null) {
      TimeOfDay? end = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 14, minute: 0),
        helpText: 'PILIH JAM SELESAI',
      );
      if (end != null) {
        String formatTime(TimeOfDay t) {
          final h = t.hour.toString().padLeft(2, '0');
          final m = t.minute.toString().padLeft(2, '0');
          return '$h.$m';
        }
        setState(() {
          _waktuAcaraCtrl.text = '${formatTime(start)} - ${formatTime(end)} WIB';
        });
      }
    }
  }

  void _onSave() async {
    String tgl = _tanggalCtrl.text.trim();
    if (tgl.isEmpty) {
      Get.snackbar('Error', 'Silakan isi Tanggal Acara');
      return;
    }

    String combinedTempat = '';
    if (kategoriTempat.value.isNotEmpty) {
      if (_detailTempatCtrl.text.trim().isNotEmpty) {
        combinedTempat = '${kategoriTempat.value} - ${_detailTempatCtrl.text.trim()}';
      } else {
        combinedTempat = kategoriTempat.value;
      }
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
      int acaraId = await acaraController.createAcara(newId, tgl, waktuAcara: _waktuAcaraCtrl.text.trim().isEmpty ? null : _waktuAcaraCtrl.text.trim(), tempatAcara: combinedTempat.isEmpty ? null : combinedTempat, masterPaketId: _selectedMasterPaketId);
      Get.offNamed('/acara-detail', arguments: acaraId);
    } else {
      if (_selectedKlienId == null) {
        Get.snackbar('Error', 'Silakan pilih Klien Master');
        return;
      }
      int acaraId = await acaraController.createAcara(_selectedKlienId!, tgl, waktuAcara: _waktuAcaraCtrl.text.trim().isEmpty ? null : _waktuAcaraCtrl.text.trim(), tempatAcara: combinedTempat.isEmpty ? null : combinedTempat, masterPaketId: _selectedMasterPaketId);
      Get.offNamed('/acara-detail', arguments: acaraId);
    }
  }

  InputDecoration _inputDeco(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF0F3D68))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Buat Acara Baru', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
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
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.white,
                  selectedForegroundColor: Colors.white,
                  selectedBackgroundColor: const Color(0xFF0F3D68),
                  side: const BorderSide(color: Color(0xFF0F3D68)),
                ),
              )),
              const SizedBox(height: 24),
              Obx(() {
                if (isNewClient.value) {
                  return Column(
                    children: [
                      TextField(controller: _priaCtrl, decoration: _inputDeco('Nama Pengantin Pria')),
                      const SizedBox(height: 16),
                      TextField(controller: _wanitaCtrl, decoration: _inputDeco('Nama Pengantin Wanita')),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _kontakCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _inputDeco('No. Telp / WhatsApp'),
                      ),
                      const SizedBox(height: 16),
                      TextField(controller: _alamatCtrl, decoration: _inputDeco('Alamat (Opsional)')),
                    ],
                  );
                } else {
                  if (klienController.klienList.isEmpty) return const Text('Belum ada data Klien. Silakan tambah di Master Data atau input Klien Baru.');
                  return DropdownButtonFormField<int>(
                    decoration: _inputDeco('Pilih Klien'),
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
              const SizedBox(height: 24),
              TextField(
                controller: _tanggalCtrl,
                decoration: _inputDeco('Tanggal Acara').copyWith(
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today, color: Color(0xFF0F3D68)),
                    onPressed: _pickDate,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _waktuAcaraCtrl,
                readOnly: true,
                onTap: _pickTime,
                decoration: _inputDeco('Waktu Acara (otomatis)').copyWith(
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.access_time, color: Color(0xFF0F3D68)),
                    onPressed: _pickTime,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Obx(() => DropdownButtonFormField<String>(
                decoration: _inputDeco('Kategori Tempat Acara'),
                value: kategoriTempat.value.isEmpty ? null : kategoriTempat.value,
                items: const [
                  DropdownMenuItem(value: 'Gedung', child: Text('Gedung')),
                  DropdownMenuItem(value: 'Semi Outdoor', child: Text('Semi Outdoor')),
                  DropdownMenuItem(value: 'Rumah', child: Text('Rumah')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    kategoriTempat.value = val;
                    if (val == 'Rumah' && isNewClient.value) {
                      _detailTempatCtrl.text = _alamatCtrl.text;
                    }
                  }
                },
              )),
              const SizedBox(height: 16),
              Obx(() {
                if (kategoriTempat.value.isNotEmpty) {
                  return Column(
                    children: [
                      TextField(
                        controller: _detailTempatCtrl,
                        decoration: _inputDeco('Keterangan Tempat / Nama Gedung'),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }
                return const SizedBox.shrink();
              }),
              DropdownButtonFormField<int?>(
                decoration: _inputDeco('Pilihan Paket (Template)'),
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
                child: ElevatedButton.icon(
                  onPressed: _onSave,
                  icon: const Icon(Icons.arrow_forward, color: Colors.white),
                  label: const Text('Simpan & Lanjutkan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F3D68),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
