import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';

class UsherTamuPage extends StatefulWidget {
  const UsherTamuPage({Key? key}) : super(key: key);

  @override
  State<UsherTamuPage> createState() => _UsherTamuPageState();
}

class _UsherTamuPageState extends State<UsherTamuPage> {
  final UsherTamuController controller = Get.find<UsherTamuController>();
  late UsherAcaraModel acara;

  // Kasih Usher Brand Colors
  static const Color brandMaroon = Color(0xFF782E2F);
  static const Color brandCream = Color(0xFFFFF7E4);

  @override
  void initState() {
    super.initState();
    acara = Get.arguments as UsherAcaraModel;
    controller.loadTamu(acara);
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: brandMaroon)),
      labelStyle: const TextStyle(color: brandMaroon),
    );
  }

  void _showGuestForm(BuildContext context, {UsherTamuModel? tamu}) {
    final isEdit = tamu != null;
    final namaCtrl = TextEditingController(text: tamu?.nama ?? '');
    final rombonganCtrl = TextEditingController(text: tamu?.rombongan.toString() ?? '1');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 8,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 4, bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Text(
                  isEdit ? 'Edit Tamu' : 'Tambah Tamu Baru',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: brandMaroon)
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: namaCtrl,
                  decoration: _inputDecoration('Nama Tamu'),
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: rombonganCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration('Jumlah Rombongan'),
                ),
                const SizedBox(height: 24),
                if (isEdit) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandMaroon,
                        foregroundColor: brandCream,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        if (namaCtrl.text.trim().isEmpty) {
                          Get.snackbar('Error', 'Nama tidak boleh kosong', backgroundColor: brandCream, colorText: brandMaroon);
                          return;
                        }
                        int rombongan = int.tryParse(rombonganCtrl.text) ?? 1;
                        if (rombongan < 1) rombongan = 1;
                        
                        controller.updateTamuData(tamu.id!, namaCtrl.text.trim(), rombongan);
                        Get.back();
                      },
                      child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandMaroon,
                        foregroundColor: brandCream,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        if (namaCtrl.text.trim().isEmpty) {
                          Get.snackbar('Error', 'Nama tidak boleh kosong', backgroundColor: brandCream, colorText: brandMaroon);
                          return;
                        }
                        int rombongan = int.tryParse(rombonganCtrl.text) ?? 1;
                        if (rombongan < 1) rombongan = 1;
                        
                        controller.addTamuOnTheSpot(namaCtrl.text.trim(), rombongan);
                        Get.back();
                      },
                      child: const Text('Simpan & Check-in', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brandMaroon,
                        side: const BorderSide(color: brandMaroon, width: 2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        if (namaCtrl.text.trim().isEmpty) {
                          Get.snackbar('Error', 'Nama tidak boleh kosong', backgroundColor: brandCream, colorText: brandMaroon);
                          return;
                        }
                        int rombongan = int.tryParse(rombonganCtrl.text) ?? 1;
                        if (rombongan < 1) rombongan = 1;
                        
                        controller.addTamuWithoutCheckIn(namaCtrl.text.trim(), rombongan);
                        Get.back();
                      },
                      child: const Text('Simpan Saja', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showGuestOptions(BuildContext context, UsherTamuModel tamu) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.blue),
                title: const Text('Edit Tamu'),
                onTap: () {
                  Get.back(); // close options sheet
                  _showGuestForm(context, tamu: tamu);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Hapus Tamu'),
                onTap: () {
                  Get.back(); // close options sheet
                  Get.defaultDialog(
                    title: 'Hapus Tamu',
                    middleText: 'Yakin menghapus ${tamu.nama}?',
                    textConfirm: 'Hapus',
                    textCancel: 'Batal',
                    confirmTextColor: Colors.white,
                    buttonColor: brandMaroon,
                    cancelTextColor: brandMaroon,
                    onConfirm: () {
                      controller.deleteTamu(tamu.id!);
                      Get.back();
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatBadge(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Buku Tamu', style: TextStyle(color: brandMaroon, fontWeight: FontWeight.bold)),
        backgroundColor: brandCream,
        elevation: 0,
        iconTheme: const IconThemeData(color: brandMaroon),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: brandMaroon, height: 2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: () => controller.importTamuFromCsv(),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Header Stats
              Container(
                padding: const EdgeInsets.all(16.0),
                color: brandCream.withValues(alpha: 0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      acara.namaKlien,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: brandMaroon),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${DateFormat('dd MMMM yyyy').format(DateTime.parse(acara.tanggal))} • ${acara.tempat}',
                      style: const TextStyle(color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Obx(() => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatBadge('Total', controller.totalTamu.toString(), Colors.blue.shade700),
                        _buildStatBadge('Hadir', controller.totalHadir.toString(), Colors.green.shade700),
                        _buildStatBadge('Belum', controller.totalBelumHadir.toString(), Colors.orange.shade700),
                      ],
                    )),
                  ],
                ),
              ),
              
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari nama tamu...',
                    prefixIcon: const Icon(Icons.search, color: brandMaroon),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: brandMaroon)),
                  ),
                  onChanged: (val) => controller.searchTamu(val),
                ),
              ),
              
              const Divider(height: 1),
              
              // List View
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator(color: brandMaroon));
                  }
                  if (controller.filteredTamuList.isEmpty) {
                    return const Center(
                      child: Text('Tidak ada tamu ditemukan.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80, top: 8),
                    itemCount: controller.filteredTamuList.length,
                    itemBuilder: (context, index) {
                      final tamu = controller.filteredTamuList[index];
                      final bool isCheckedIn = tamu.isHadir;

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onLongPress: () => _showGuestOptions(context, tamu),
                          onTap: () {
                            if (!isCheckedIn) {
                              controller.updateStatusHadir(tamu.id!, true);
                            } else {
                              Get.defaultDialog(
                                title: 'Batalkan Kehadiran',
                                middleText: 'Batalkan status hadir untuk ${tamu.nama}?',
                                textConfirm: 'Ya',
                                textCancel: 'Tidak',
                                confirmTextColor: brandCream,
                                buttonColor: brandMaroon,
                                cancelTextColor: brandMaroon,
                                onConfirm: () {
                                  controller.updateStatusHadir(tamu.id!, false);
                                  Get.back();
                                },
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                              GestureDetector(
                                onTap: () => controller.ambilFotoTamu(tamu),
                                child: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor: isCheckedIn ? Colors.green.shade100 : Colors.grey.shade200,
                                      backgroundImage: tamu.fotoPath != null && File(tamu.fotoPath!).existsSync()
                                          ? FileImage(File(tamu.fotoPath!))
                                          : null,
                                      child: tamu.fotoPath != null && File(tamu.fotoPath!).existsSync()
                                          ? null
                                          : Icon(
                                              isCheckedIn ? Icons.check : Icons.person,
                                              color: isCheckedIn ? Colors.green : Colors.grey,
                                            ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: brandMaroon,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 1.5),
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tamu.nama,
                                        style: TextStyle(
                                          fontWeight: isCheckedIn ? FontWeight.bold : FontWeight.normal,
                                          fontSize: 16,
                                          color: isCheckedIn ? Colors.black87 : Colors.black54,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: brandCream,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(color: brandMaroon.withValues(alpha: 0.3)),
                                            ),
                                            child: Text(
                                              'Rombongan: ${tamu.rombongan}',
                                              style: const TextStyle(fontSize: 12, color: brandMaroon, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      if (isCheckedIn && tamu.waktuKehadiran != null)
                                        Text(
                                          'Hadir: ${DateFormat('HH:mm:ss').format(tamu.waktuKehadiran!)}', 
                                          style: const TextStyle(color: Colors.green, fontSize: 13)
                                        )
                                      else
                                        const Text('Belum Hadir', style: TextStyle(color: Colors.grey, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                Checkbox(
                                  value: isCheckedIn,
                                  activeColor: brandMaroon,
                                  onChanged: (val) {
                                    if (val == true) {
                                      controller.updateStatusHadir(tamu.id!, true);
                                    } else {
                                      Get.defaultDialog(
                                        title: 'Batalkan Kehadiran',
                                        middleText: 'Batalkan status hadir untuk ${tamu.nama}?',
                                        textConfirm: 'Ya',
                                        textCancel: 'Tidak',
                                        confirmTextColor: brandCream,
                                        buttonColor: brandMaroon,
                                        cancelTextColor: brandMaroon,
                                        onConfirm: () {
                                          controller.updateStatusHadir(tamu.id!, false);
                                          Get.back();
                                        },
                                      );
                                    }
                                  },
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
          Obx(() => controller.isLoading.value
            ? Container(
                color: Colors.black54,
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: brandCream),
                      SizedBox(height: 16),
                      Text('Mengimpor data...', style: TextStyle(color: brandCream, fontSize: 16)),
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showGuestForm(context),
        backgroundColor: brandMaroon,
        child: const Icon(Icons.person_add, color: brandCream),
      ),
    );
  }
}
