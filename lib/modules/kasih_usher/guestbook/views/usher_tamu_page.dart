import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_acara_model.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';
import 'package:flutter/services.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/views/add_guest_kiosk_dialog.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/views/printer_settings_dialog.dart';

class UsherTamuPage extends StatefulWidget {
  const UsherTamuPage({Key? key}) : super(key: key);

  @override
  State<UsherTamuPage> createState() => _UsherTamuPageState();
}

class _UsherTamuPageState extends State<UsherTamuPage> {
  final UsherTamuController controller = Get.find<UsherTamuController>();
  late UsherAcaraModel acara;

  final FocusNode _searchFocusNode = FocusNode();

  // Kasih Usher Brand Colors
  static const Color brandMaroon = Color(0xFF782E2F);
  static const Color brandCream = Color(0xFFFFF7E4);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    HardwareKeyboard.instance.addHandler(_handleGlobalKey);
    acara = Get.arguments as UsherAcaraModel;
    controller.loadTamu(acara);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();
      Future.delayed(const Duration(milliseconds: 150), () {
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      });
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalKey);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool _handleGlobalKey(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (HardwareKeyboard.instance.isControlPressed &&
          event.logicalKey == LogicalKeyboardKey.keyN) {
        if (Get.isDialogOpen != true) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => const AddGuestKioskDialog(),
          );
          return true;
        }
      }
    }
    return false;
  }

  String _formatDateIndo(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final days = [
        'Senin',
        'Selasa',
        'Rabu',
        'Kamis',
        'Jumat',
        'Sabtu',
        'Minggu',
      ];
      final months = [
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
      return '${days[date.weekday - 1]}, ${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return DateFormat(
        'EEEE, dd MMMM yyyy',
      ).format(DateTime.parse(dateString));
    }
  }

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

  void _showGuestForm(BuildContext context, {UsherTamuModel? tamu}) {
    final isEdit = tamu != null;
    final namaCtrl = TextEditingController(text: tamu?.nama ?? '');
    final rombonganCtrl = TextEditingController(
      text: tamu?.rombongan.toString() ?? '1',
    );
    String selectedCategory = tamu?.guestCategory ?? 'Reguler';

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
                      isEdit ? 'Edit Tamu' : 'Tambah Tamu Baru',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: brandMaroon,
                      ),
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
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kategori Tamu',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: brandMaroon,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: ['Reguler', 'VIP', 'Nitip'].map((cat) {
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Radio<String>(
                                    value: cat,
                                    groupValue: selectedCategory,
                                    activeColor: brandMaroon,
                                    onChanged: (val) {
                                      if (val != null) {
                                        setModalState(() {
                                          selectedCategory = val;
                                        });
                                      }
                                    },
                                  ),
                                  Text(
                                    cat,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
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
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            if (namaCtrl.text.trim().isEmpty) {
                              Get.snackbar(
                                'Error',
                                'Nama tidak boleh kosong',
                                backgroundColor: brandCream,
                                colorText: brandMaroon,
                              );
                              return;
                            }
                            int rombongan =
                                int.tryParse(rombonganCtrl.text) ?? 1;
                            if (rombongan < 1) rombongan = 1;

                            controller.updateTamuData(
                              tamu.id!,
                              namaCtrl.text.trim(),
                              rombongan,
                              guestCategory: selectedCategory,
                            );
                            Get.back();
                          },
                          child: const Text(
                            'Simpan Perubahan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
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
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            if (namaCtrl.text.trim().isEmpty) {
                              Get.snackbar(
                                'Error',
                                'Nama tidak boleh kosong',
                                backgroundColor: brandCream,
                                colorText: brandMaroon,
                              );
                              return;
                            }
                            int rombongan =
                                int.tryParse(rombonganCtrl.text) ?? 1;
                            if (rombongan < 1) rombongan = 1;

                            controller.addTamuOnTheSpot(
                              namaCtrl.text.trim(),
                              rombongan,
                              guestCategory: selectedCategory,
                            );
                            Get.back();
                          },
                          child: const Text(
                            'Simpan & Check-in',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: brandMaroon,
                            side: const BorderSide(
                              color: brandMaroon,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            if (namaCtrl.text.trim().isEmpty) {
                              Get.snackbar(
                                'Error',
                                'Nama tidak boleh kosong',
                                backgroundColor: brandCream,
                                colorText: brandMaroon,
                              );
                              return;
                            }
                            int rombongan =
                                int.tryParse(rombonganCtrl.text) ?? 1;
                            if (rombongan < 1) rombongan = 1;

                            controller.addTamuWithoutCheckIn(
                              namaCtrl.text.trim(),
                              rombongan,
                              guestCategory: selectedCategory,
                            );
                            Get.back();
                          },
                          child: const Text(
                            'Simpan Saja',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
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
        return Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent) {
              final isAltPressed = HardwareKeyboard.instance.isAltPressed;
              final isEscape = event.logicalKey == LogicalKeyboardKey.escape;
              final isAltLeft =
                  isAltPressed &&
                  event.logicalKey == LogicalKeyboardKey.arrowLeft;

              if (isEscape || isAltLeft) {
                Navigator.of(context).pop();
                return KeyEventResult.handled;
              }
            }
            return KeyEventResult.ignored;
          },
          child: SafeArea(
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
                  leading: Icon(
                    tamu.isHadir ? Icons.cancel : Icons.check_box,
                    color: tamu.isHadir ? Colors.orange : Colors.green,
                  ),
                  title: Text(
                    tamu.isHadir ? 'Batalkan Kehadiran' : 'Check-in Kehadiran',
                  ),
                  onTap: () {
                    Get.back(); // close options sheet
                    if (!tamu.isHadir) {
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
                ListTile(
                  leading: const Icon(Icons.print, color: Colors.blueGrey),
                  title: const Text('Print Label'),
                  onTap: () {
                    Get.back();
                    controller.printLabelTamu(tamu);
                  },
                ),
                if (acara.usePhoto)
                  ListTile(
                    leading: const Icon(Icons.camera_alt, color: Colors.purple),
                    title: const Text('Ambil / Ubah Foto'),
                    onTap: () {
                      Get.back();
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => AddGuestKioskDialog(existingTamu: tamu),
                      );
                    },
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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            const SearchIntent(),
        LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyF):
            const SearchIntent(),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true):
            const AddGuestIntent(),
        LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyN):
            const AddGuestIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          SearchIntent: CallbackAction<SearchIntent>(
            onInvoke: (SearchIntent intent) {
              _searchFocusNode.requestFocus();
              return null;
            },
          ),
          AddGuestIntent: CallbackAction<AddGuestIntent>(
            onInvoke: (AddGuestIntent intent) {
              if (Get.isDialogOpen != true) {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const AddGuestKioskDialog(),
                );
              }
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          canRequestFocus: true,
          child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;

            final bool? shouldPop = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Tutup Buku Tamu?'),
                content: const Text(
                  'Apakah Anda yakin ingin keluar dari halaman ini?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(
                      'Batal',
                      style: TextStyle(color: brandMaroon),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandMaroon,
                    ),
                    child: const Text(
                      'Ya',
                      style: TextStyle(color: brandCream),
                    ),
                  ),
                ],
              ),
            );

            if (shouldPop == true) {
              if (!context.mounted) return;
              Navigator.of(context).pop();
            }
          },
          child: Scaffold(
            backgroundColor: Colors.grey[50],
            appBar: AppBar(
              automaticallyImplyLeading: false,
              toolbarHeight: 80.0,
              backgroundColor: brandCream,
              elevation: 0,
              scrolledUnderElevation: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1.0),
                child: Container(color: brandMaroon, height: 1.0),
              ),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    canRequestFocus: false,
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => const PrinterSettingsDialog(),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 4,
                      ),
                      child: Image.asset(
                        'assets/images/logo_kasih-usher.png',
                        height: 44,
                        errorBuilder: (context, error, stackTrace) {
                          return const Text(
                            'Kasih Usher',
                            style: TextStyle(
                              color: brandMaroon,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'DIGITAL GUESTBOOK',
                        style: TextStyle(
                          color: brandMaroon,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          fontFamily: 'serif',
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'by Kasih Usher',
                        style: TextStyle(
                          color: brandMaroon.withValues(alpha: 0.8),
                          fontStyle: FontStyle.italic,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            body: Stack(
              children: [
                Column(
                  children: [
                    // Elegant Header Stats (Floating Invitation Card)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: brandMaroon,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: brandCream.withValues(alpha: 0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: brandMaroon.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            "The Wedding Of",
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: brandCream.withValues(alpha: 0.8),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            acara.namaKlien,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: brandCream,
                              letterSpacing: 1.5,
                              fontFamily: 'serif',
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatDateIndo(acara.tanggal),
                            style: TextStyle(
                              color: brandCream.withValues(alpha: 0.9),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            acara.tempat,
                            style: TextStyle(
                              color: brandCream.withValues(alpha: 0.8),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Obx(
                            () => Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: brandCream,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.people_alt_rounded,
                                      size: 16,
                                      color: brandMaroon.withValues(alpha: 0.85),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Total Hadir',
                                      style: TextStyle(
                                        color: brandMaroon.withValues(alpha: 0.9),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      height: 16,
                                      width: 1,
                                      color: brandMaroon.withValues(alpha: 0.2),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${controller.totalHadir}',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.green.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Premium Search Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                      child: Container(
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: brandMaroon.withValues(alpha: 0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: TextField(
                          focusNode: _searchFocusNode,
                          autofocus: false,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            hintText: 'Cari nama tamu...',
                            hintStyle: TextStyle(color: Colors.grey),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: brandMaroon,
                              size: 22,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFFDFBF7),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: Colors.transparent,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: brandMaroon,
                                width: 1,
                              ),
                            ),
                          ),
                          onChanged: (val) => controller.searchTamu(val),
                        ),
                      ),
                    ),

                    // List View
                    Expanded(
                      child: Obx(() {
                        if (controller.isLoading.value) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: brandMaroon,
                            ),
                          );
                        }
                        if (controller.filteredTamuList.isEmpty) {
                          return Center(
                            child: Opacity(
                              opacity: 0.5,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.book_online,
                                    size: 64,
                                    color: brandMaroon.withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Belum ada daftar tamu.',
                                    style: TextStyle(
                                      color: brandMaroon.withValues(alpha: 0.5),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: controller.filteredTamuList.length,
                          itemBuilder: (context, index) {
                            final tamu = controller.filteredTamuList[index];
                            final bool isCheckedIn = tamu.isHadir;

                            return Focus(
                              onKeyEvent: (node, event) {
                                if (event is KeyDownEvent &&
                                    event.logicalKey ==
                                        LogicalKeyboardKey.enter) {
                                  _showGuestOptions(context, tamu);
                                  return KeyEventResult.handled;
                                }
                                return KeyEventResult.ignored;
                              },
                              child: Builder(
                                builder: (context) {
                                  final bool hasFocus = Focus.of(
                                    context,
                                  ).hasFocus;
                                  return Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 24, // Breathable margins
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFFDFBF7,
                                      ), // Soft cream/off-white
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: hasFocus
                                            ? brandMaroon
                                            : brandMaroon.withValues(
                                                alpha: 0.1,
                                              ),
                                        width: hasFocus ? 2 : 0.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: brandMaroon.withValues(
                                            alpha: 0.04,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () {
                                          if (!isCheckedIn) {
                                            controller.updateStatusHadir(
                                              tamu.id!,
                                              true,
                                            );
                                          } else {
                                            Get.defaultDialog(
                                              title: 'Batalkan Kehadiran',
                                              middleText:
                                                  'Batalkan status hadir untuk ${tamu.nama}?',
                                              textConfirm: 'Ya',
                                              textCancel: 'Tidak',
                                              confirmTextColor: brandCream,
                                              buttonColor: brandMaroon,
                                              cancelTextColor: brandMaroon,
                                              onConfirm: () {
                                                controller.updateStatusHadir(
                                                  tamu.id!,
                                                  false,
                                                );
                                                Get.back();
                                              },
                                            );
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(
                                            16.0,
                                          ), // Breathable padding
                                          child: Row(
                                            children: [
                                              GestureDetector(
                                                onTap: acara.usePhoto
                                                    ? () {
                                                        showDialog(
                                                          context: context,
                                                          barrierDismissible:
                                                              false,
                                                          builder: (_) =>
                                                              AddGuestKioskDialog(
                                                                existingTamu:
                                                                    tamu,
                                                              ),
                                                        );
                                                      }
                                                    : null,
                                                child: Stack(
                                                  children: [
                                                    Container(
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        border: Border.all(
                                                          color: isCheckedIn
                                                              ? Colors
                                                                    .green
                                                                    .shade300
                                                              : Colors
                                                                    .grey
                                                                    .shade300,
                                                          width: 2,
                                                        ),
                                                      ),
                                                      child: CircleAvatar(
                                                        radius:
                                                            28, // Slightly larger avatar
                                                        backgroundColor:
                                                            Colors.white,
                                                        backgroundImage:
                                                            acara.usePhoto &&
                                                                    tamu.fotoPath !=
                                                                        null &&
                                                                    File(
                                                                      tamu.fotoPath!,
                                                                    ).existsSync()
                                                                ? FileImage(
                                                                    File(
                                                                      tamu.fotoPath!,
                                                                    ),
                                                                  )
                                                                : null,
                                                        child:
                                                            acara.usePhoto &&
                                                                    tamu.fotoPath !=
                                                                        null &&
                                                                    File(
                                                                      tamu.fotoPath!,
                                                                    ).existsSync()
                                                                ? null
                                                                : Icon(
                                                                    isCheckedIn
                                                                        ? Icons
                                                                              .check
                                                                        : Icons
                                                                              .person,
                                                                    color:
                                                                        isCheckedIn
                                                                            ? Colors
                                                                                  .green
                                                                            : Colors
                                                                                  .grey
                                                                                  .shade400,
                                                                    size: 30,
                                                                  ),
                                                      ),
                                                    ),
                                                    if (acara.usePhoto)
                                                      Positioned(
                                                        bottom: 0,
                                                        right: 0,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: brandMaroon,
                                                            shape:
                                                                BoxShape.circle,
                                                            border: Border.all(
                                                              color: const Color(
                                                                0xFFFDFBF7,
                                                              ),
                                                              width: 2,
                                                            ),
                                                          ),
                                                          child: const Icon(
                                                            Icons.camera_alt,
                                                            size: 10,
                                                            color: brandCream,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      tamu.nama,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 18,
                                                        color: isCheckedIn
                                                            ? Colors.black87
                                                            : Colors.black54,
                                                        fontFamily: 'serif',
                                                        letterSpacing: 0.5,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Row(
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                                vertical: 4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: brandCream
                                                                .withValues(
                                                                  alpha: 0.5,
                                                                ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  20,
                                                                ),
                                                            border: Border.all(
                                                              color: brandMaroon
                                                                  .withValues(
                                                                    alpha: 0.2,
                                                                  ),
                                                            ),
                                                          ),
                                                          child: Text(
                                                            'Rombongan: ${tamu.rombongan}',
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 11,
                                                                  color:
                                                                      brandMaroon,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                          ),
                                                        ),
                                                        const SizedBox(width: 8),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                          decoration: BoxDecoration(
                                                            color: tamu.guestCategory == 'VIP'
                                                                ? Colors.amber.shade100
                                                                : tamu.guestCategory == 'Nitip'
                                                                    ? Colors.blue.shade100
                                                                    : Colors.grey.shade100,
                                                            borderRadius:
                                                                BorderRadius.circular(12),
                                                            border: Border.all(
                                                              color: tamu.guestCategory == 'VIP'
                                                                  ? Colors.amber.shade400
                                                                  : tamu.guestCategory == 'Nitip'
                                                                      ? Colors.blue.shade300
                                                                      : Colors.grey.shade300,
                                                              width: 0.8,
                                                            ),
                                                          ),
                                                          child: Text(
                                                            tamu.guestCategory,
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight.bold,
                                                              color: tamu.guestCategory == 'VIP'
                                                                  ? Colors.amber.shade900
                                                                  : tamu.guestCategory == 'Nitip'
                                                                      ? Colors.blue.shade900
                                                                      : Colors.grey.shade700,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 6),
                                                    if (isCheckedIn &&
                                                        tamu.waktuKehadiran !=
                                                            null)
                                                      Text(
                                                        'Hadir: ${DateFormat('HH:mm').format(tamu.waktuKehadiran!)}',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .green
                                                              .shade700,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      )
                                                    else
                                                      Text(
                                                        'Belum Hadir',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .grey
                                                              .shade500,
                                                          fontSize: 12,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  IconButton(
                                                    icon: const Icon(
                                                      Icons.print,
                                                      color: brandMaroon,
                                                    ),
                                                    onPressed: () => controller
                                                        .printLabelTamu(tamu),
                                                    tooltip: 'Print Label',
                                                  ),
                                                  Checkbox(
                                                    value: isCheckedIn,
                                                    activeColor: brandMaroon,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                    ),
                                                    side: BorderSide(
                                                      color: brandMaroon
                                                          .withValues(
                                                            alpha: 0.5,
                                                          ),
                                                      width: 1.5,
                                                    ),
                                                    onChanged: (val) {
                                                      if (val == true) {
                                                        controller
                                                            .updateStatusHadir(
                                                              tamu.id!,
                                                              true,
                                                            );
                                                      } else {
                                                        Get.defaultDialog(
                                                          title:
                                                              'Batalkan Kehadiran',
                                                          middleText:
                                                              'Batalkan status hadir untuk ${tamu.nama}?',
                                                          textConfirm: 'Ya',
                                                          textCancel: 'Tidak',
                                                          confirmTextColor:
                                                              brandCream,
                                                          buttonColor:
                                                              brandMaroon,
                                                          cancelTextColor:
                                                              brandMaroon,
                                                          onConfirm: () {
                                                            controller
                                                                .updateStatusHadir(
                                                                  tamu.id!,
                                                                  false,
                                                                );
                                                            Get.back();
                                                          },
                                                        );
                                                      }
                                                    },
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(
                                                      Icons.more_vert,
                                                      color: Colors.grey,
                                                    ),
                                                    onPressed: () =>
                                                        _showGuestOptions(
                                                          context,
                                                          tamu,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ],
                ),
                Obx(
                  () => controller.isLoading.value
                      ? Container(
                          color: Colors.black54,
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: brandCream),
                                SizedBox(height: 16),
                                Text(
                                  'Mengimpor data...',
                                  style: TextStyle(
                                    color: brandCream,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton(
              onPressed: () => showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => const AddGuestKioskDialog(),
              ),
              backgroundColor: brandMaroon,
              child: const Icon(Icons.person_add, color: brandCream),
            ),
          ),
        ),
      ),
    ),
  );
  }
}

class SearchIntent extends Intent {
  const SearchIntent();
}

class AddGuestIntent extends Intent {
  const AddGuestIntent();
}
