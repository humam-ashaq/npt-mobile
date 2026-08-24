import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/tamu_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/utils/date_formatter.dart';

class BukuTamuPage extends StatefulWidget {
  const BukuTamuPage({Key? key}) : super(key: key);

  @override
  State<BukuTamuPage> createState() => _BukuTamuPageState();
}

class _BukuTamuPageState extends State<BukuTamuPage> {
  final TamuController tamuController = Get.find<TamuController>();
  final AcaraController acaraController = Get.find<AcaraController>();
  late int acaraId;

  @override
  void initState() {
    super.initState();
    acaraId = Get.arguments as int;
    tamuController.loadTamu(acaraId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buku Tamu'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header Stats
          Obx(() {
            final acara = acaraController.currentAcara.value;
            return Container(
              padding: const EdgeInsets.all(16.0),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(
                children: [
                  if (acara != null)
                    Text(
                      'Tanggal Acara: ${DateFormatter.format(acara.tanggalAcara)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatBadge('Total', tamuController.allTamuList.length.toString(), Colors.blue),
                      _buildStatBadge('Hadir', tamuController.totalHadir.toString(), Colors.green),
                      _buildStatBadge('Belum', tamuController.totalBelumHadir.toString(), Colors.orange),
                    ],
                  ),
                ],
              ),
            );
          }),
          
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari nama tamu...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              onChanged: (val) => tamuController.filterTamu(val),
            ),
          ),
          
          const Divider(height: 1),
          
          // List View
          Expanded(
            child: Obx(() {
              if (tamuController.filteredTamuList.isEmpty) {
                return const Center(child: Text('Tidak ada tamu ditemukan.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: tamuController.filteredTamuList.length,
                itemBuilder: (context, index) {
                  final tamu = tamuController.filteredTamuList[index];
                  final bool isCheckedIn = tamu.waktuHadir != null;

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCheckedIn ? Colors.green.shade100 : Colors.grey.shade200,
                      child: Icon(
                        isCheckedIn ? Icons.check : Icons.person,
                        color: isCheckedIn ? Colors.green : Colors.grey,
                      ),
                    ),
                    title: Text(
                      tamu.namaTamu,
                      style: TextStyle(
                        fontWeight: isCheckedIn ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: isCheckedIn 
                        ? Text('Hadir: ${tamu.waktuHadir!.toLocal().toString().split('.')[0]}', style: const TextStyle(color: Colors.green))
                        : const Text('Belum Hadir'),
                    onTap: () {
                      if (!isCheckedIn) {
                        tamuController.checkInTamu(tamu.id!);
                      } else {
                        Get.defaultDialog(
                          title: 'Batalkan Kehadiran',
                          middleText: 'Batalkan status hadir untuk ${tamu.namaTamu}?',
                          textConfirm: 'Ya',
                          textCancel: 'Tidak',
                          confirmTextColor: Colors.white,
                          onConfirm: () {
                            tamuController.uncheckInTamu(tamu.id!);
                            Get.back();
                          },
                        );
                      }
                    },
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTamuForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tamu'),
      ),
    );
  }

  Widget _buildStatBadge(String label, String value, MaterialColor color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color.shade700)),
        Text(label, style: TextStyle(color: Colors.grey.shade700)),
      ],
    );
  }

  void _showAddTamuForm(BuildContext context) {
    final namaCtrl = TextEditingController();
    bool isWalkIn = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AnimatedPadding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                top: 16, left: 16, right: 16,
              ),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Tambah Tamu Baru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: namaCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Tamu', border: OutlineInputBorder()),
                      autofocus: true,
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Langsung Check-In (Hadir)'),
                      value: isWalkIn,
                      onChanged: (val) => setState(() => isWalkIn = val),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          if (namaCtrl.text.trim().isEmpty) {
                            Get.snackbar('Error', 'Nama tidak boleh kosong');
                            return;
                          }
                          tamuController.addTamu(acaraId, namaCtrl.text.trim(), isWalkIn: isWalkIn);
                          Get.back();
                        },
                        child: const Text('Simpan'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
