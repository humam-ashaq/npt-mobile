import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';

class UsherTamuController extends GetxController {
  var allTamuList = <UsherTamuModel>[].obs;
  var filteredTamuList = <UsherTamuModel>[].obs;
  var isLoading = false.obs;
  var searchQuery = ''.obs;

  UsherAcaraModel? currentAcara;

  int get totalTamu => allTamuList.fold(0, (sum, item) => sum + item.rombongan);
  int get totalHadir => allTamuList.where((t) => t.isHadir).fold(0, (sum, item) => sum + item.rombongan);
  int get totalBelumHadir => totalTamu - totalHadir;

  Future<void> loadTamu(UsherAcaraModel acara) async {
    isLoading.value = true;
    currentAcara = acara;
    final list = await DbHelper.instance.getUsherTamuByAcaraId(acara.id!);
    // Sort so that newer check-ins or newer guests appear appropriately, e.g., alphabetically or by id
    list.sort((a, b) => a.nama.compareTo(b.nama));
    allTamuList.value = list;
    filterTamu(searchQuery.value);
    isLoading.value = false;
  }

  void filterTamu(String query) {
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredTamuList.value = allTamuList;
    } else {
      final q = query.toLowerCase();
      filteredTamuList.value = allTamuList.where((t) {
        return t.nama.toLowerCase().contains(q);
      }).toList();
    }
  }

  Future<void> searchTamu(String query) async {
    if (currentAcara == null) return;
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredTamuList.value = allTamuList;
    } else {
      final list = await DbHelper.instance.searchUsherTamu(currentAcara!.id!, query);
      filteredTamuList.value = list;
    }
  }

  Future<void> addTamuOnTheSpot(String nama, int rombongan) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      isHadir: true,
      waktuKehadiran: DateTime.now(),
    );
    await DbHelper.instance.insertUsherTamu(newTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> addTamuWithoutCheckIn(String nama, int rombongan) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      isHadir: false,
    );
    await DbHelper.instance.insertUsherTamu(newTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> updateStatusHadir(int idTamu, bool isHadir) async {
    if (currentAcara == null) return;
    final tamu = allTamuList.firstWhere((t) => t.id == idTamu);
    final updatedTamu = UsherTamuModel(
      id: tamu.id,
      idAcara: tamu.idAcara,
      nama: tamu.nama,
      rombongan: tamu.rombongan,
      fotoPath: tamu.fotoPath,
      isHadir: isHadir,
      waktuKehadiran: isHadir ? DateTime.now() : null,
    );
    await DbHelper.instance.updateUsherTamu(updatedTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> updateTamuData(int idTamu, String nama, int rombongan) async {
    if (currentAcara == null) return;
    final tamu = allTamuList.firstWhere((t) => t.id == idTamu);
    final updatedTamu = UsherTamuModel(
      id: tamu.id,
      idAcara: tamu.idAcara,
      nama: nama,
      rombongan: rombongan,
      fotoPath: tamu.fotoPath,
      isHadir: tamu.isHadir,
      waktuKehadiran: tamu.waktuKehadiran,
    );
    await DbHelper.instance.updateUsherTamu(updatedTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> deleteTamu(int idTamu) async {
    if (currentAcara == null) return;
    await DbHelper.instance.deleteUsherTamu(idTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> importTamuFromCsv() async {
    if (currentAcara == null) return;

    if (allTamuList.isNotEmpty) {
      Get.defaultDialog(
        title: 'Peringatan Import',
        middleText: 'Sudah ada data tamu di acara ini. Apa yang ingin Anda lakukan dengan file CSV ini?',
        confirm: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF782E2F), foregroundColor: Colors.white),
          onPressed: () {
            Get.back();
            _processCsvImport(clearExisting: true);
          },
          child: const Text('Timpa Data Lama'),
        ),
        cancel: OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF782E2F)),
          onPressed: () {
            Get.back();
            _processCsvImport(clearExisting: false);
          },
          child: const Text('Tambahkan'),
        ),
        textCustom: 'Batal',
        onCustom: () => Get.back(),
      );
    } else {
      _processCsvImport(clearExisting: false);
    }
  }

  Future<void> _processCsvImport({required bool clearExisting}) async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result == null) {
        return; // User canceled the picker
      }

      isLoading.value = true;
      final file = File(result.files.single.path!);
      final csvString = await file.readAsString(encoding: utf8);
      final List<List<dynamic>> rows = const CsvToListConverter().convert(csvString);

      if (rows.isEmpty) {
        Get.snackbar('Error', 'File CSV kosong');
        isLoading.value = false;
        return;
      }

      // Check header
      int startIndex = 0;
      final firstCell = rows[0].isNotEmpty ? rows[0][0].toString().toLowerCase().trim() : '';
      if (['nama', 'name', 'tamu', 'no', 'nomor'].contains(firstCell)) {
        startIndex = 1;
      }

      List<UsherTamuModel> toInsert = [];
      for (int i = startIndex; i < rows.length; i++) {
        final row = rows[i];
        if (row.isEmpty) continue;

        final nama = row[0].toString().trim();
        if (nama.isEmpty) continue;

        int rombongan = 1;
        if (row.length > 1) {
          rombongan = int.tryParse(row[1].toString().trim()) ?? 1;
        }

        toInsert.add(UsherTamuModel(
          idAcara: currentAcara!.id!,
          nama: nama,
          rombongan: rombongan,
          isHadir: false,
        ));
      }

      if (toInsert.isEmpty) {
        Get.snackbar('Info', 'Tidak ada data valid yang dapat diimpor.');
        isLoading.value = false;
        return;
      }

      if (clearExisting) {
        await DbHelper.instance.deleteSemuaTamuByAcara(currentAcara!.id!);
      }
      
      await DbHelper.instance.batchInsertUsherTamu(toInsert);
      
      await loadTamu(currentAcara!);
      Get.snackbar(
        'Berhasil', 
        'Berhasil import ${toInsert.length} tamu!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar('Error', 'Gagal mengimpor CSV: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> ambilFotoTamu(UsherTamuModel tamu) async {
    if (currentAcara == null) return;
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 50,
      );

      if (pickedFile == null) return;

      final appDir = await getApplicationDocumentsDirectory();
      final photoDir = Directory('${appDir.path}/usher_photos');
      if (!await photoDir.exists()) {
        await photoDir.create(recursive: true);
      }

      final fileName = 'acara_${tamu.idAcara}_tamu_${tamu.id}.jpg';
      final permanentPath = '${photoDir.path}/$fileName';

      final file = File(pickedFile.path);
      await file.copy(permanentPath);

      await DbHelper.instance.updateUsherTamuFoto(tamu.id!, permanentPath);
      await loadTamu(currentAcara!);
      
      Get.snackbar(
        'Berhasil', 
        'Foto tamu berhasil disimpan!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar('Error', 'Gagal mengambil foto: $e');
    }
  }
}
