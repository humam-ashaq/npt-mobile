import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/tamu_controller.dart';

class BukuTamuPage extends StatefulWidget {
  const BukuTamuPage({Key? key}) : super(key: key);

  @override
  State<BukuTamuPage> createState() => _BukuTamuPageState();
}

class _BukuTamuPageState extends State<BukuTamuPage> {
  late TamuController controller;
  late int acaraId;
  late String namaPengantin;
  late DateTime tanggalAcara;

  final TextEditingController _tambahTamuCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>;
    acaraId = args['acaraId'] as int;
    namaPengantin = args['namaPengantin'] as String;
    tanggalAcara = args['tanggalAcara'] as DateTime;

    controller = Get.put(TamuController());
    controller.loadTamu(acaraId);
  }

  @override
  void dispose() {
    _tambahTamuCtrl.dispose();
    super.dispose();
  }

  void _onTambahTamu() {
    final nama = _tambahTamuCtrl.text.trim();
    if (nama.isNotEmpty) {
      controller.addTamu(nama, acaraId);
      _tambahTamuCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buku Tamu'),
      ),
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Theme.of(context).colorScheme.primaryContainer,
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  namaPengantin,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  tanggalAcara.toLocal().toString().split(' ')[0],
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 8),
                Obx(() => Text(
                  'Total Tamu: ${controller.tamuList.length}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                )),
              ],
            ),
          ),

          // Quick Add
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tambahTamuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Tamu',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    ),
                    onSubmitted: (_) => _onTambahTamu(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _onTambahTamu,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  ),
                  child: const Text('Tambah'),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // List
          Expanded(
            child: Obx(() {
              if (controller.tamuList.isEmpty) {
                return const Center(child: Text('Belum ada tamu yang hadir.'));
              }
              return ListView.builder(
                itemCount: controller.tamuList.length,
                itemBuilder: (context, index) {
                  final tamu = controller.tamuList[index];
                  final timeStr = "${tamu.waktuKehadiran.hour.toString().padLeft(2, '0')}:${tamu.waktuKehadiran.minute.toString().padLeft(2, '0')}";

                  return Dismissible(
                    key: Key('tamu_${tamu.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16.0),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (direction) {
                      controller.deleteTamu(tamu.id!, acaraId);
                      Get.snackbar(
                        'Dihapus',
                        '${tamu.namaTamu} dihapus dari daftar.',
                        snackPosition: SnackPosition.BOTTOM,
                        duration: const Duration(seconds: 2),
                      );
                    },
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(tamu.namaTamu, style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text('Hadir: $timeStr'),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
