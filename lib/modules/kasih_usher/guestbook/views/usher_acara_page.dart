import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_acara_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/views/printer_settings_dialog.dart';

class UsherAcaraPage extends StatelessWidget {
  const UsherAcaraPage({Key? key}) : super(key: key);

  // Kasih Usher Brand Colors
  static const Color brandMaroon = Color(0xFF782E2F);
  static const Color brandCream = Color(0xFFFFF7E4);

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: brandMaroon),
      ),
      labelStyle: const TextStyle(color: brandMaroon),
    );
  }

  void _confirmDelete(
    BuildContext context,
    String title,
    String content,
    VoidCallback onConfirm,
  ) {
    Get.defaultDialog(
      title: title,
      middleText: content,
      textConfirm: 'Hapus',
      textCancel: 'Batal',
      confirmTextColor: Colors.white,
      buttonColor: brandMaroon,
      cancelTextColor: brandMaroon,
      onConfirm: () {
        onConfirm();
        Get.back();
      },
    );
  }

  void _showUsherAcaraForm(
    BuildContext context,
    UsherAcaraController controller, {
    UsherAcaraModel? acara,
  }) {
    final isEdit = acara != null;
    final namaKlienCtrl = TextEditingController(text: acara?.namaKlien ?? '');
    final tanggalCtrl = TextEditingController(
      text: acara?.tanggal != null
          ? DateFormat('dd MMMM yyyy').format(DateTime.parse(acara!.tanggal))
          : '',
    );
    final tempatCtrl = TextEditingController(text: acara?.tempat ?? '');

    DateTime? selectedDate = acara?.tanggal != null
        ? DateTime.parse(acara!.tanggal)
        : null;
    bool usePhoto = acara?.usePhoto ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (bottomSheetContext, setModalState) {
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
                      isEdit ? 'Edit Acara Usher' : 'Tambah Acara Usher',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: brandMaroon,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: namaKlienCtrl,
                      decoration: _inputDecoration('Nama Klien (CPP & CPW)'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: tanggalCtrl,
                      readOnly: true,
                      decoration: _inputDecoration('Tanggal Acara').copyWith(
                        suffixIcon: const Icon(
                          Icons.calendar_today,
                          color: brandMaroon,
                        ),
                      ),
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2101),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: brandMaroon, // header background color
                                  onPrimary: Colors.white, // header text color
                                  onSurface: Colors.black, // body text color
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          selectedDate = picked;
                          tanggalCtrl.text = DateFormat(
                            'dd MMMM yyyy',
                          ).format(picked);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: tempatCtrl,
                      decoration: _inputDecoration('Tempat Acara'),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: usePhoto
                              ? brandMaroon.withValues(alpha: 0.25)
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: SwitchListTile(
                        value: usePhoto,
                        activeColor: brandMaroon,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                        secondary: Icon(
                          usePhoto ? Icons.camera_alt : Icons.no_photography,
                          color: usePhoto ? brandMaroon : Colors.grey.shade600,
                        ),
                        title: const Text(
                          'Fitur Foto Tamu',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: brandMaroon,
                          ),
                        ),
                        subtitle: Text(
                          usePhoto
                              ? 'Aktif: ambil foto tamu & tampilkan kolom foto di PDF'
                              : 'Nonaktif: lewati kamera & sembunyikan kolom foto di PDF',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        onChanged: (val) {
                          setModalState(() {
                            usePhoto = val;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brandMaroon,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          if (namaKlienCtrl.text.trim().isEmpty ||
                              selectedDate == null ||
                              tempatCtrl.text.trim().isEmpty) {
                            Get.snackbar(
                              'Error',
                              'Semua field harus diisi',
                              backgroundColor: brandCream,
                              colorText: brandMaroon,
                            );
                            return;
                          }

                          final model = UsherAcaraModel(
                            id: acara?.id,
                            namaKlien: namaKlienCtrl.text.trim(),
                            tanggal: selectedDate!.toIso8601String(),
                            tempat: tempatCtrl.text.trim(),
                            statusPdf: acara?.statusPdf ?? false,
                            usePhoto: usePhoto,
                          );

                          if (isEdit) {
                            controller.updateUsherAcara(model);
                            if (Get.isRegistered<UsherTamuController>()) {
                              final tamuCtrl = Get.find<UsherTamuController>();
                              if (tamuCtrl.currentAcara?.id == model.id) {
                                tamuCtrl.currentAcara = model;
                              }
                            }
                          } else {
                            controller.addUsherAcara(model);
                          }
                          Get.back();
                        },
                        child: const Text(
                          'Simpan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showBluetoothSheet(BuildContext context) {
    final UsherTamuController controller = Get.put(UsherTamuController());
    controller.getPairedDevices();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Printer Bluetooth',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: brandMaroon,
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => Text(
                controller.isBluetoothConnected.value
                    ? 'Terhubung: ${controller.connectedDeviceName.value}'
                    : 'Status: Tidak Terhubung',
                style: TextStyle(
                  color: controller.isBluetoothConnected.value
                      ? Colors.green
                      : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandCream,
                      foregroundColor: brandMaroon,
                    ),
                    onPressed: () => controller.getPairedDevices(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ),
              ],
            ),
            Obx(() {
              if (controller.isBluetoothConnected.value) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade100,
                            foregroundColor: Colors.blue.shade900,
                          ),
                          onPressed: () {
                            controller.calibrateNewRoll();
                          },
                          icon: const Icon(Icons.settings_ethernet),
                          label: const Text('Kalibrasi Kertas'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade100,
                            foregroundColor: Colors.red,
                          ),
                          onPressed: () {
                            controller.disconnectBluetooth();
                            Get.back();
                          },
                          icon: const Icon(Icons.link_off),
                          label: const Text('Disconnect'),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: brandMaroon,
                  side: const BorderSide(color: brandMaroon),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => const PrinterSettingsDialog(),
                  );
                },
                icon: const Icon(Icons.tune),
                label: const Text('Pengaturan Padding Printer'),
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Perangkat Tersimpan:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Obx(() {
              if (controller.pairedDevices.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Belum ada perangkat bluetooth yang tersimpan.',
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: controller.pairedDevices.length,
                itemBuilder: (context, index) {
                  final device = controller.pairedDevices[index];
                  return ListTile(
                    leading: const Icon(Icons.print, color: brandMaroon),
                    title: Text(device.name ?? 'Unknown Device'),
                    subtitle: Text(device.address ?? ''),
                    onTap: () {
                      controller.connectToDevice(device);
                      Get.back();
                    },
                  );
                },
              );
            }),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final UsherAcaraController controller = Get.find<UsherAcaraController>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Daftar Acara Usher',
          style: TextStyle(color: brandMaroon, fontWeight: FontWeight.bold),
        ),
        backgroundColor: brandCream,
        elevation: 0,
        iconTheme: const IconThemeData(color: brandMaroon),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: brandMaroon, height: 2),
        ),
        actions: [
          Obx(() {
            final tamuController = Get.put(UsherTamuController());
            return IconButton(
              icon: Icon(
                Icons.bluetooth,
                color: tamuController.isBluetoothConnected.value
                    ? Colors.green
                    : Colors.grey,
              ),
              onPressed: () => _showBluetoothSheet(context),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (controller.usherAcaraList.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada acara usher.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: controller.usherAcaraList.length,
          itemBuilder: (context, index) {
            final acara = controller.usherAcaraList[index];
            final formattedDate = DateFormat(
              'dd MMMM yyyy',
            ).format(DateTime.parse(acara.tanggal));

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: brandCream, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: brandMaroon.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  final tamuController = Get.put(UsherTamuController());
                  if (!tamuController.isBluetoothConnected.value) {
                    Get.defaultDialog(
                      title: 'Printer Belum Terhubung',
                      middleText: 'Bluetooth printer belum terkoneksi. Tetap masuk ke mode Buku Tamu?',
                      textConfirm: 'Tetap Lanjut',
                      textCancel: 'Batal',
                      confirmTextColor: brandCream,
                      buttonColor: brandMaroon,
                      cancelTextColor: brandMaroon,
                      onConfirm: () {
                        Get.back();
                        Get.toNamed('/usher-tamu', arguments: acara);
                      },
                    );
                  } else {
                    Get.toNamed('/usher-tamu', arguments: acara);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              acara.namaKlien,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: brandMaroon,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 14,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  formattedDate,
                                  style: const TextStyle(color: Colors.black87),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  size: 14,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    acara.tempat,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!acara.usePhoto)
                            Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey.shade400,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.no_photography,
                                    size: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Tanpa Foto',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (acara.statusPdf)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.green, width: 1),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.picture_as_pdf, size: 14, color: Colors.green),
                                  SizedBox(width: 4),
                                  Text('PDF', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                        ],
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showUsherAcaraForm(
                              context,
                              controller,
                              acara: acara,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _confirmDelete(
                              context,
                              'Hapus Acara Usher',
                              'Yakin menghapus acara ${acara.namaKlien}?',
                              () => controller.deleteUsherAcara(acara.id!),
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: Colors.grey),
                            onSelected: (value) async {
                              final tamuController = Get.put(UsherTamuController());
                              tamuController.currentAcara = acara;
                              if (value == 'import') {
                                await tamuController.loadTamu(acara);
                                tamuController.importTamuFromCsv();
                              } else if (value == 'pdf') {
                                await tamuController.loadTamu(acara);
                                tamuController.exportPdfReport();
                              }
                            },
                            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                              const PopupMenuItem<String>(
                                value: 'import',
                                child: Row(
                                  children: [
                                    Icon(Icons.upload_file, color: brandMaroon),
                                    SizedBox(width: 8),
                                    Text('Impor Data Tamu'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem<String>(
                                value: 'pdf',
                                child: Row(
                                  children: [
                                    Icon(Icons.picture_as_pdf, color: brandMaroon),
                                    SizedBox(width: 8),
                                    Text('Export Laporan PDF'),
                                  ],
                                ),
                              ),
                            ],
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: brandMaroon,
        onPressed: () => _showUsherAcaraForm(context, controller),
        child: const Icon(Icons.add, color: brandCream),
      ),
    );
  }
}
