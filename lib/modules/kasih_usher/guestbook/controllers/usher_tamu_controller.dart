import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/core/utils/db_helper.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_acara_controller.dart'
    as npt_mobile_usher_acara;

class GuestPdfSummary {
  final int totalHadir;
  final int totalReguler;
  final int totalVip;
  final int totalNitip;
  final int totalAttendingGuests;

  const GuestPdfSummary({
    required this.totalHadir,
    required this.totalReguler,
    required this.totalVip,
    required this.totalNitip,
    required this.totalAttendingGuests,
  });
}

class UsherTamuController extends GetxController {
  // --- Core State ---
  var allTamuList = <UsherTamuModel>[].obs;
  var filteredTamuList = <UsherTamuModel>[].obs;

  // --- Bluetooth Printer State ---
  final BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
  var pairedDevices = <BluetoothDevice>[].obs;
  var isBluetoothConnected = false.obs;
  var connectedDeviceName = ''.obs;
  var isLoading = false.obs;
  var searchQuery = ''.obs;

  // --- Adjustable Printer Padding ---
  static const String keyTotalPaddingDots = 'printer_total_padding_dots';
  static const int defaultPaddingDots = 142;
  final RxInt totalPaddingDots = defaultPaddingDots.obs;

  @override
  void onInit() {
    super.onInit();
    loadPrinterSettings();
  }

  Future<void> loadPrinterSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      totalPaddingDots.value =
          prefs.getInt(keyTotalPaddingDots) ?? defaultPaddingDots;
    } catch (_) {}
  }

  Future<void> savePrinterPadding(int padding) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(keyTotalPaddingDots, padding);
      totalPaddingDots.value = padding;
      Get.snackbar(
        'Pengaturan Disimpan',
        'Padding printer berhasil diatur ke $padding dots.',
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar('Error', 'Gagal menyimpan pengaturan printer: $e');
    }
  }

  UsherAcaraModel? currentAcara;

  /// Returns true only for physically attending guest categories (Reguler, VIP).
  static bool isAttendingCategory(String category) {
    final normalized = category.trim().toLowerCase();
    return normalized == 'reguler' || normalized == 'vip';
  }

  /// Counts physically present guests (Reguler & VIP only, excluding Nitip).
  static int calculateTotalHadir(Iterable<UsherTamuModel> tamuList) {
    return tamuList
        .where((t) => t.isHadir && isAttendingCategory(t.guestCategory))
        .fold(0, (sum, item) => sum + item.rombongan);
  }

  static GuestPdfSummary calculatePdfSummary(
    Iterable<UsherTamuModel> tamuList,
  ) {
    final totalHadirCount = calculateTotalHadir(tamuList);
    final totalReguler = tamuList
        .where((t) => t.guestCategory.trim().toLowerCase() == 'reguler')
        .length;
    final totalVip = tamuList
        .where((t) => t.guestCategory.trim().toLowerCase() == 'vip')
        .length;
    final totalNitip = tamuList.where((t) {
      final cat = t.guestCategory.trim().toLowerCase();
      return cat == 'nitip' || cat == 'titipan';
    }).length;

    return GuestPdfSummary(
      totalHadir: totalHadirCount,
      totalReguler: totalReguler,
      totalVip: totalVip,
      totalNitip: totalNitip,
      totalAttendingGuests: totalHadirCount,
    );
  }

  int get totalTamu => allTamuList.fold(0, (sum, item) => sum + item.rombongan);
  int get totalHadir => calculateTotalHadir(allTamuList);
  int get totalBelumHadir => allTamuList
      .where((t) => !t.isHadir && isAttendingCategory(t.guestCategory))
      .fold(0, (sum, item) => sum + item.rombongan);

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
      final list = await DbHelper.instance.searchUsherTamu(
        currentAcara!.id!,
        query,
      );
      filteredTamuList.value = list;
    }
  }

  Future<void> addTamuOnTheSpot(
    String nama,
    int rombongan, {
    String guestCategory = 'Reguler',
  }) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      isHadir: true,
      waktuKehadiran: DateTime.now(),
      guestCategory: guestCategory,
    );
    await DbHelper.instance.insertUsherTamu(newTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> addTamuKiosk(
    String nama,
    int rombongan,
    String? fotoPath, {
    String guestCategory = 'Reguler',
  }) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      fotoPath: fotoPath,
      isHadir: true,
      waktuKehadiran: DateTime.now(),
      guestCategory: guestCategory,
    );
    final id = await DbHelper.instance.insertUsherTamu(newTamu);
    // Auto-print the label
    final savedTamu = UsherTamuModel(
      id: id,
      idAcara: newTamu.idAcara,
      nama: nama,
      rombongan: rombongan,
      fotoPath: fotoPath,
      isHadir: true,
      waktuKehadiran: newTamu.waktuKehadiran,
      guestCategory: guestCategory,
    );
    await printLabelTamu(savedTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> updateTamuFotoKiosk(int idTamu, String? fotoPath) async {
    if (currentAcara == null) return;
    if (fotoPath != null) {
      await DbHelper.instance.updateUsherTamuFoto(idTamu, fotoPath);
    }
    await loadTamu(currentAcara!);
  }

  Future<void> addTamuWithoutCheckIn(
    String nama,
    int rombongan, {
    String guestCategory = 'Reguler',
  }) async {
    if (currentAcara == null) return;
    final newTamu = UsherTamuModel(
      idAcara: currentAcara!.id!,
      nama: nama,
      rombongan: rombongan,
      isHadir: false,
      guestCategory: guestCategory,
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
      guestCategory: tamu.guestCategory,
    );
    await DbHelper.instance.updateUsherTamu(updatedTamu);
    await loadTamu(currentAcara!);
  }

  Future<void> updateTamuData(
    int idTamu,
    String nama,
    int rombongan, {
    String? guestCategory,
  }) async {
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
      guestCategory: guestCategory ?? tamu.guestCategory,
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
        middleText:
            'Sudah ada data tamu di acara ini. Apa yang ingin Anda lakukan dengan file CSV ini?',
        confirm: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF782E2F),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Get.back();
            _processCsvImport(clearExisting: true);
          },
          child: const Text('Timpa Data Lama'),
        ),
        cancel: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF782E2F),
          ),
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
      final List<List<dynamic>> rows = const CsvToListConverter().convert(
        csvString,
      );

      if (rows.isEmpty) {
        Get.snackbar('Error', 'File CSV kosong');
        isLoading.value = false;
        return;
      }

      // Check header
      int startIndex = 0;
      final firstCell = rows[0].isNotEmpty
          ? rows[0][0].toString().toLowerCase().trim()
          : '';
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

        toInsert.add(
          UsherTamuModel(
            idAcara: currentAcara!.id!,
            nama: nama,
            rombongan: rombongan,
            isHadir: false,
          ),
        );
      }

      if (toInsert.isEmpty) {
        Get.snackbar('Info', 'Tidak ada data valid yang dapat diimpor.');
        isLoading.value = false;
        return;
      }

      if (clearExisting) {
        await DbHelper.instance.replaceUsherTamuByAcara(
          currentAcara!.id!,
          toInsert,
        );
      } else {
        await DbHelper.instance.batchInsertUsherTamu(toInsert);
      }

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

  // --- Bluetooth Printer Logic ---

  Future<void> requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    if (statuses.values.any((status) => status.isDenied)) {
      Get.snackbar(
        'Izin Ditolak',
        'Dibutuhkan izin Bluetooth dan Lokasi untuk terhubung ke printer.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
    }
  }

  Future<void> getPairedDevices() async {
    try {
      await requestPermissions();
      List<BluetoothDevice> devices = await bluetooth.getBondedDevices();
      pairedDevices.value = devices;
    } catch (e) {
      Get.snackbar('Error', 'Gagal mendapatkan perangkat bluetooth: $e');
    }
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    try {
      if (await bluetooth.isConnected == true) {
        await bluetooth.disconnect();
      }

      await bluetooth.connect(device);

      isBluetoothConnected.value = true;
      connectedDeviceName.value = device.name ?? 'Unknown Device';

      Get.snackbar(
        'Berhasil',
        'Terhubung dengan ${device.name}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      isBluetoothConnected.value = false;
      connectedDeviceName.value = '';
      Get.snackbar('Error', 'Gagal terhubung ke printer: $e');
    }
  }

  Future<void> disconnectBluetooth() async {
    try {
      await bluetooth.disconnect();
      isBluetoothConnected.value = false;
      connectedDeviceName.value = '';
    } catch (e) {
      Get.snackbar('Error', 'Gagal memutus koneksi: $e');
    }
  }

  Future<void> calibrateNewRoll() async {
    bool? isConnected = await bluetooth.isConnected;
    if (isConnected != true) {
      isBluetoothConnected.value = false;
      connectedDeviceName.value = '';
      Get.snackbar(
        'Printer Offline',
        'Hubungkan ke printer Bluetooth terlebih dahulu.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    try {
      // Feed paper to align tear bar with printhead gap
      // 120 dots = 15mm.
      int calibrationDots = 150;

      List<int> bytes = [];
      bytes += [0x1B, 0x4A, calibrationDots]; // ESC J n

      bluetooth.writeBytes(Uint8List.fromList(bytes));

      Get.snackbar('Kalibrasi Berhasil', 'Kertas telah disejajarkan.');
    } catch (e) {
      Get.snackbar('Error', 'Gagal kalibrasi kertas: $e');
    }
  }

  Future<void> printLabelTamu(UsherTamuModel tamu) async {
    // Hardware-level connection check to prevent stale state Broken Pipe errors
    bool? isConnected = await bluetooth.isConnected;
    if (isConnected != true) {
      isBluetoothConnected.value = false;
      connectedDeviceName.value = '';
      Get.snackbar(
        'Printer Terputus',
        'Koneksi ke printer hilang. Silakan hubungkan kembali.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (currentAcara == null) return;

    try {
      // 1. Initialize Generator with standard 80mm profile
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      List<int> bytes = [];

      // Clear printer buffer
      bytes += generator.reset();

      // --- Dynamic Vertical Calibration ---
      // Read totalPaddingDots from user settings (default 142 dots)
      int totalPadding = totalPaddingDots.value;
      int topMarginDots = 30;
      int bottomMarginDots = totalPadding - topMarginDots;
      if (bottomMarginDots < 0) bottomMarginDots = 0;

      if (topMarginDots > 0) {
        bytes += [0x1B, 0x4A, topMarginDots]; // ESC J n
      }

      // For normal text (Size 1)
      String padNormal(String text) {
        const int leftEmptyChars = 13; // 22mm gap
        const int paperWidthChars = 35; // 58mm paper
        int paddingInside = (paperWidthChars - text.length) ~/ 2;
        return (' ' *
                (leftEmptyChars + (paddingInside > 0 ? paddingInside : 0))) +
            text;
      }

      // For double-width text (Size 2)
      String padSize2(String text) {
        const int leftEmptyChars = 6; // 6 double-spaces ~ 22mm gap
        const int paperWidthChars = 17; // 17 double-chars ~ 58mm paper
        int paddingInside = (paperWidthChars - text.length) ~/ 2;
        return (' ' *
                (leftEmptyChars + (paddingInside > 0 ? paddingInside : 0))) +
            text;
      }

      // Text Lines (Standard Font A, NOT Font B)
      bytes += generator.text(
        padNormal('KASIH USHER'),
        styles: const PosStyles(align: PosAlign.left),
      );
      bytes += generator.text(
        padSize2(tamu.nama),
        styles: const PosStyles(
          align: PosAlign.left,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      );
      bytes += generator.text(
        padNormal("Rombongan: ${tamu.rombongan} Orang"),
        styles: const PosStyles(align: PosAlign.left),
      );

      // Event Name with Size 2
      bytes += generator.text(
        padSize2(currentAcara!.namaKlien),
        styles: const PosStyles(
          align: PosAlign.center,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      );

      if (bottomMarginDots > 0) {
        bytes += [0x1B, 0x4A, bottomMarginDots]; // ESC J n
      }

      // 3. Send raw bytes to printer
      bluetooth.writeBytes(Uint8List.fromList(bytes));
    } catch (e) {
      if (e.toString().contains("Broken pipe") ||
          e.toString().contains("not connected")) {
        isBluetoothConnected.value = false;
        connectedDeviceName.value = '';
        Get.snackbar(
          'Printer Terputus',
          'Koneksi hilang saat mencetak (Broken Pipe). Silakan hubungkan kembali.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      } else {
        Get.snackbar('Print Error', 'Gagal mencetak label: $e');
      }
    }
  }

  static pw.Widget _buildPdfCategoryCell(bool checked, PdfColor primaryColor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: pw.Text(
        checked ? 'v' : '',
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: primaryColor,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _buildPdfFooterCell(
    String text,
    PdfColor primaryColor, {
    pw.TextAlign textAlign = pw.TextAlign.center,
    pw.EdgeInsets padding = const pw.EdgeInsets.symmetric(
      horizontal: 2,
      vertical: 6,
    ),
  }) {
    return pw.Padding(
      padding: padding,
      child: text.isEmpty
          ? pw.SizedBox()
          : pw.Text(
              text,
              maxLines: 1,
              style: pw.TextStyle(
                color: primaryColor,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              textAlign: textAlign,
            ),
    );
  }

  static int categorySortPriority(String category) {
    final normalized = category.trim().toLowerCase();
    if (normalized == 'vip') return 0;
    if (normalized == 'reguler') return 1;
    if (normalized == 'nitip' || normalized == 'titipan') return 2;
    return 3;
  }

  /// Sorts guests for PDF export: grouped by VIP -> Reguler -> Nitip,
  /// then by arrival time (earliest first, null arrival times at the bottom).
  static List<UsherTamuModel> sortGuestsForPdf(
    Iterable<UsherTamuModel> tamuList,
  ) {
    final sorted = List<UsherTamuModel>.from(tamuList);
    sorted.sort((a, b) {
      final categoryComparison = categorySortPriority(a.guestCategory)
          .compareTo(categorySortPriority(b.guestCategory));
      if (categoryComparison != 0) return categoryComparison;

      if (a.waktuKehadiran == null && b.waktuKehadiran == null) return 0;
      if (a.waktuKehadiran == null) return 1;
      if (b.waktuKehadiran == null) return -1;
      return a.waktuKehadiran!.compareTo(b.waktuKehadiran!);
    });
    return sorted;
  }

  static Future<Uint8List> buildGuestbookPdfBytes({
    required UsherAcaraModel acara,
    required List<UsherTamuModel> tamuList,
    pw.MemoryImage? watermarkImage,
  }) async {
    final pdf = pw.Document();

    // Brand colors
    final primaryColor = PdfColor.fromHex('#782E2F');
    final creamColor = PdfColor.fromHex('#FFF7E4');

    // Format Date in Indonesian manually
    String formattedDate = '';
    try {
      final date = DateTime.parse(acara.tanggal);
      const days = [
        'Senin',
        'Selasa',
        'Rabu',
        'Kamis',
        'Jumat',
        'Sabtu',
        'Minggu',
      ];
      const months = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];
      formattedDate =
          '${days[date.weekday - 1]}, ${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      formattedDate = DateFormat(
        'EEEE, dd MMMM yyyy',
      ).format(DateTime.parse(acara.tanggal));
    }

    // Sort guest list by category (VIP -> Reguler -> Nitip), then earliest arrival first
    final sortedTamuList = sortGuestsForPdf(tamuList);

    final summary = calculatePdfSummary(sortedTamuList);
    final bool includePhoto = acara.usePhoto;

    final Map<int, pw.TableColumnWidth> tableColumnWidths = includePhoto
        ? {
            0: const pw.FixedColumnWidth(26), // No
            1: const pw.FixedColumnWidth(36), // Foto
            2: const pw.FlexColumnWidth(3), // Nama Tamu
            3: const pw.FixedColumnWidth(44), // Jam
            4: const pw.FixedColumnWidth(42), // Reguler
            5: const pw.FixedColumnWidth(36), // VIP
            6: const pw.FixedColumnWidth(42), // Titipan
            7: const pw.FixedColumnWidth(44), // Rombongan
          }
        : {
            0: const pw.FixedColumnWidth(26), // No
            1: const pw.FlexColumnWidth(3), // Nama Tamu
            2: const pw.FixedColumnWidth(44), // Jam
            3: const pw.FixedColumnWidth(42), // Reguler
            4: const pw.FixedColumnWidth(36), // VIP
            5: const pw.FixedColumnWidth(42), // Titipan
            6: const pw.FixedColumnWidth(44), // Rombongan
          };

    final List<String> tableHeaders = [
      'No',
      if (includePhoto) 'Foto',
      'Nama Tamu',
      'Jam',
      'Reguler',
      'VIP',
      'Titipan',
      'Romb.',
    ];

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          buildForeground: watermarkImage == null
              ? null
              : (pw.Context context) {
                  return pw.Center(
                    child: pw.Opacity(
                      opacity:
                          0.15, // Low opacity so table text is completely readable
                      child: pw.Image(watermarkImage, width: 300),
                    ),
                  );
                },
        ),
        build: (pw.Context context) {
          return [
            // Header
            pw.Center(
              child: pw.Text(
                'Buku Tamu Digital',
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Center(
              child: pw.Text(
                'by Kasih Usher',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontStyle: pw.FontStyle.italic,
                  color: PdfColors.grey700,
                ),
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Divider(color: primaryColor, thickness: 2),
            pw.SizedBox(height: 16),

            // Event Info
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Wedding of: ${acara.namaKlien}',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Tanggal: $formattedDate',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Tempat: ${acara.tempat}',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ),

                // Stats Box
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: primaryColor),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(4),
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Total Hadir: ${summary.totalHadir}',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Reguler: ${summary.totalReguler} | VIP: ${summary.totalVip} | Titipan: ${summary.totalNitip}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 24),

            // Table with Optional Photo Thumbnails & Categories
            pw.Table(
              border: null,
              columnWidths: tableColumnWidths,
              children: [
                // Header Row
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: primaryColor),
                  verticalAlignment: pw.TableCellVerticalAlignment.middle,
                  children: [
                    for (final header in tableHeaders)
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 6,
                        ),
                        child: pw.Text(
                          header,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                  ],
                ),
                // Data Rows
                ...List<pw.TableRow>.generate(sortedTamuList.length, (index) {
                  final tamu = sortedTamuList[index];
                  final cat = tamu.guestCategory.trim().toLowerCase();
                  final isReguler = cat == 'reguler';
                  final isVip = cat == 'vip';
                  final isNitip = cat == 'nitip' || cat == 'titipan';
                  final jamHadir = tamu.waktuKehadiran != null
                      ? DateFormat('HH:mm').format(tamu.waktuKehadiran!)
                      : '-';
                  final isOdd = index % 2 == 1;

                  // Load photo synchronously only when photo column is enabled
                  pw.Widget? fotoWidget;
                  if (includePhoto) {
                    if (tamu.fotoPath != null &&
                        File(tamu.fotoPath!).existsSync()) {
                      try {
                        final imageBytes = File(
                          tamu.fotoPath!,
                        ).readAsBytesSync();
                        final memoryImage = pw.MemoryImage(imageBytes);
                        fotoWidget = pw.Container(
                          width: 32,
                          height: 32,
                          child: pw.ClipRRect(
                            horizontalRadius: 4,
                            verticalRadius: 4,
                            child: pw.Image(memoryImage, fit: pw.BoxFit.cover),
                          ),
                        );
                      } catch (_) {
                        fotoWidget = pw.Center(
                          child: pw.Text(
                            '-',
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        );
                      }
                    } else {
                      fotoWidget = pw.Center(
                        child: pw.Text(
                          '-',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      );
                    }
                  }

                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: isOdd ? creamColor : null,
                      border: const pw.Border(
                        bottom: pw.BorderSide(
                          color: PdfColors.grey300,
                          width: .5,
                        ),
                      ),
                    ),
                    verticalAlignment: pw.TableCellVerticalAlignment.middle,
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        child: pw.Text(
                          '${index + 1}',
                          style: const pw.TextStyle(fontSize: 9),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      if (includePhoto && fotoWidget != null)
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 4,
                          ),
                          child: fotoWidget,
                        ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: pw.Text(
                          tamu.nama,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        child: pw.Text(
                          jamHadir,
                          style: const pw.TextStyle(fontSize: 9),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      _buildPdfCategoryCell(isReguler, primaryColor),
                      _buildPdfCategoryCell(isVip, primaryColor),
                      _buildPdfCategoryCell(isNitip, primaryColor),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        child: pw.Text(
                          '${tamu.rombongan}',
                          style: const pw.TextStyle(fontSize: 9),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                    ],
                  );
                }),
                // Footer Summary Row ("TOTAL" in wide Nama Tamu cell to avoid wrapping)
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: creamColor,
                    border: pw.Border(
                      top: pw.BorderSide(
                        color: primaryColor,
                        width: 1.5,
                      ),
                      bottom: pw.BorderSide(
                        color: primaryColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                  verticalAlignment: pw.TableCellVerticalAlignment.middle,
                  children: [
                    _buildPdfFooterCell('', primaryColor),
                    if (includePhoto) _buildPdfFooterCell('', primaryColor),
                    _buildPdfFooterCell(
                      'TOTAL',
                      primaryColor,
                      textAlign: pw.TextAlign.left,
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                    ),
                    _buildPdfFooterCell('', primaryColor),
                    _buildPdfFooterCell('${summary.totalReguler}', primaryColor),
                    _buildPdfFooterCell('${summary.totalVip}', primaryColor),
                    _buildPdfFooterCell('${summary.totalNitip}', primaryColor),
                    _buildPdfFooterCell(
                      '${summary.totalAttendingGuests}',
                      primaryColor,
                    ),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<void> exportPdfReport() async {
    if (currentAcara == null) return;
    if (allTamuList.isEmpty) {
      Get.snackbar('Informasi', 'Tidak ada data tamu untuk diexport.');
      return;
    }

    Get.snackbar(
      'Memproses...',
      'Membuat dokumen PDF...',
      backgroundColor: Colors.orange,
      colorText: Colors.white,
      showProgressIndicator: true,
      duration: const Duration(seconds: 2),
    );

    try {
      // Load Kasih Usher logo for watermark
      final ByteData imageByteData = await rootBundle.load(
        'assets/images/logo_kasih-usher.png',
      );
      final Uint8List imageUint8List = imageByteData.buffer.asUint8List();
      final logoImage = pw.MemoryImage(imageUint8List);

      final pdfBytes = await buildGuestbookPdfBytes(
        acara: currentAcara!,
        tamuList: allTamuList,
        watermarkImage: logoImage,
      );

      await Printing.sharePdf(
        bytes: pdfBytes,
        filename:
            'Laporan_Kasih_Usher_${currentAcara!.namaKlien.replaceAll(" ", "_")}.pdf',
      );

      await DbHelper.instance.updateStatusPdf(currentAcara!.id!);

      // Update local state to reflect change immediately if UsherAcaraController is loaded
      if (Get.isRegistered<npt_mobile_usher_acara.UsherAcaraController>()) {
        final acaraCtrl =
            Get.find<npt_mobile_usher_acara.UsherAcaraController>();
        final index = acaraCtrl.usherAcaraList.indexWhere(
          (a) => a.id == currentAcara!.id,
        );
        if (index != -1) {
          final acara = acaraCtrl.usherAcaraList[index];
          acaraCtrl.usherAcaraList[index] = acara.copyWith(statusPdf: true);
        }
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal membuat PDF: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }
}
