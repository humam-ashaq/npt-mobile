import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';

import 'package:npt_mobile/modules/kasih_usher/guestbook/models/usher_tamu_model.dart';

enum KioskDialogStep { nameInput, rombonganInput, cameraPreview, photoConfirm }

class AddGuestKioskDialog extends StatefulWidget {
  final UsherTamuModel? existingTamu;

  const AddGuestKioskDialog({Key? key, this.existingTamu}) : super(key: key);

  @override
  State<AddGuestKioskDialog> createState() => _AddGuestKioskDialogState();
}

class _AddGuestKioskDialogState extends State<AddGuestKioskDialog> {
  // State
  KioskDialogStep _currentStep = KioskDialogStep.nameInput;
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _rombonganController = TextEditingController(
    text: '1',
  );
  String _guestCategory = 'Reguler';

  CameraController? _cameraController;
  String? _capturedImagePath;
  bool _isCameraInitialized = false;

  // Focus Nodes
  final FocusNode _dialogFocus = FocusNode();
  final FocusNode _namaFocus = FocusNode();
  final FocusNode _rombonganFocus = FocusNode();

  // Kasih Usher Brand Colors
  static const Color brandMaroon = Color(0xFF782E2F);
  static const Color brandCream = Color(0xFFFFF7E4);

  final UsherTamuController _controller = Get.find<UsherTamuController>();

  bool get _isPhotoEnabled => _controller.currentAcara?.usePhoto ?? true;

  @override
  void initState() {
    super.initState();
    if (widget.existingTamu != null) {
      _guestCategory = widget.existingTamu!.guestCategory;
      _namaController.text = widget.existingTamu!.nama;
      _rombonganController.text = widget.existingTamu!.rombongan.toString();
      if (_isPhotoEnabled) {
        _currentStep = KioskDialogStep.cameraPreview;
        _initCamera();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _dialogFocus.requestFocus();
        });
      } else {
        _currentStep = KioskDialogStep.rombonganInput;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _rombonganFocus.requestFocus();
        });
      }
    } else {
      // Request focus on the nama field after the dialog is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _namaFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _rombonganController.dispose();
    _dialogFocus.dispose();
    _namaFocus.dispose();
    _rombonganFocus.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    if (_isCameraInitialized) return;

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        Get.snackbar('Error', 'Tidak ada kamera ditemukan');
        return;
      }

      // Try to find front camera, otherwise use the first one available
      CameraDescription? selectedCamera;
      for (var camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          selectedCamera = camera;
          break;
        }
      }
      selectedCamera ??= cameras.first;

      _cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.low, // Minimum resolution to save RAM and PDF size
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
        // Important: When camera is ready, ensure the dialog focus catches raw key events
        _dialogFocus.requestFocus();
      }
    } catch (e) {
      Get.snackbar('Camera Error', 'Gagal membuka kamera: $e');
    }
  }

  void _submitName() {
    if (_namaController.text.trim().isEmpty) {
      Get.snackbar(
        'Error',
        'Nama tidak boleh kosong',
        backgroundColor: brandCream,
        colorText: brandMaroon,
      );
      return;
    }
    setState(() {
      _currentStep = KioskDialogStep.rombonganInput;
    });
    _rombonganFocus.requestFocus();
  }

  void _submitRombongan() async {
    FocusManager.instance.primaryFocus?.unfocus();
    // Skip camera entirely if event photo option is disabled or guest category is Nitip
    if (!_isPhotoEnabled || _guestCategory == 'Nitip') {
      _saveAndPrint();
      return;
    }
    setState(() {
      _currentStep = KioskDialogStep.cameraPreview;
    });
    await _initCamera();
  }

  void _takePhoto() async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final XFile file = await _cameraController!.takePicture();

        final appDir = await getApplicationDocumentsDirectory();
        final usherDir = Directory('${appDir.path}/usher_photos');
        if (!await usherDir.exists()) {
          await usherDir.create(recursive: true);
        }
        final fileName = 'Kiosk_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedImage = File('${usherDir.path}/$fileName');
        await File(file.path).copy(savedImage.path);

        setState(() {
          _capturedImagePath = savedImage.path;
          _currentStep = KioskDialogStep.photoConfirm;
        });
      } catch (e) {
        Get.snackbar('Error', 'Gagal mengambil foto: $e');
      }
    }
  }

  void _discardPhoto() async {
    if (_capturedImagePath != null) {
      final file = File(_capturedImagePath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    setState(() {
      _capturedImagePath = null;
      _currentStep = KioskDialogStep.cameraPreview;
    });
  }

  void _saveAndPrint() async {
    int rombongan = int.tryParse(_rombonganController.text) ?? 1;
    if (rombongan < 1) rombongan = 1;

    if (widget.existingTamu != null) {
      Get.snackbar(
        'Menyimpan...',
        'Memperbarui data tamu',
        backgroundColor: brandMaroon,
        colorText: brandCream,
        duration: const Duration(seconds: 1),
      );

      await _controller.updateTamuFotoKiosk(
        widget.existingTamu!.id!,
        _capturedImagePath,
      );
      await _controller.updateTamuData(
        widget.existingTamu!.id!,
        _namaController.text.trim(),
        rombongan,
        guestCategory: _guestCategory,
      );
    } else {
      Get.snackbar(
        'Menyimpan...',
        'Mencetak label tamu',
        backgroundColor: brandMaroon,
        colorText: brandCream,
        duration: const Duration(seconds: 1),
      );

      await _controller.addTamuKiosk(
        _namaController.text.trim(),
        rombongan,
        _capturedImagePath,
        guestCategory: _guestCategory,
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop(); // Close dialog
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final isAltPressed = HardwareKeyboard.instance.isAltPressed;

    if (key == LogicalKeyboardKey.escape || (isAltPressed && key == LogicalKeyboardKey.arrowLeft)) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    switch (_currentStep) {
      case KioskDialogStep.nameInput:
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          _submitName();
          return KeyEventResult.handled;
        }
        break;

      case KioskDialogStep.rombonganInput:
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          _submitRombongan();
          return KeyEventResult.handled;
        }
        break;

      case KioskDialogStep.cameraPreview:
        if (key == LogicalKeyboardKey.space) {
          _takePhoto();
          return KeyEventResult.handled;
        }
        break;

      case KioskDialogStep.photoConfirm:
        if (key == LogicalKeyboardKey.backspace) {
          _discardPhoto();
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          _saveAndPrint();
          return KeyEventResult.handled;
        }
        break;
    }
    return KeyEventResult.ignored;
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: brandMaroon.withOpacity(0.5), fontSize: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: brandMaroon.withOpacity(0.5), width: 1),
      ),
    );
  }

  Widget _buildStepIndicator() {
    String stepText = '';
    switch (_currentStep) {
      case KioskDialogStep.nameInput:
        stepText = 'Nama Tamu';
        break;
      case KioskDialogStep.rombonganInput:
        stepText = 'Jumlah Rombongan';
        break;
      case KioskDialogStep.cameraPreview:
        stepText = 'Ambil Foto';
        break;
      case KioskDialogStep.photoConfirm:
        stepText = 'Konfirmasi';
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 16),
      child: Text(
        stepText,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: brandMaroon,
          fontSize: 28,
          fontWeight: FontWeight.bold,
          fontFamily: 'serif',
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_currentStep) {
      case KioskDialogStep.nameInput:
        return Padding(
          padding: const EdgeInsets.fromLTRB(40, 0, 40, 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              TextFormField(
                controller: _namaController,
                focusNode: _namaFocus,
                decoration: _inputDecoration('Masukkan Nama Tamu'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: brandMaroon,
                ),
                textAlign: TextAlign.center,
                onFieldSubmitted: (_) => _submitName(),
                textInputAction: TextInputAction.next,
              ),
            ],
          ),
        );

      case KioskDialogStep.rombonganInput:
        return Padding(
          padding: const EdgeInsets.fromLTRB(40, 0, 40, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Tamu: ${_namaController.text.trim()}',
                style: TextStyle(
                  fontSize: 16,
                  color: brandMaroon.withOpacity(0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _rombonganController,
                focusNode: _rombonganFocus,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration('Jumlah Rombongan'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: brandMaroon,
                ),
                textAlign: TextAlign.center,
                onFieldSubmitted: (_) => _submitRombongan(),
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: brandMaroon.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kategori Tamu:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: brandMaroon,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: ['Reguler', 'VIP', 'Nitip'].map((category) {
                        final isSelected = _guestCategory == category;
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _guestCategory = category;
                            });
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Radio<String>(
                                  value: category,
                                  groupValue: _guestCategory,
                                  activeColor: brandMaroon,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _guestCategory = val);
                                    }
                                  },
                                ),
                                Text(
                                  category,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? brandMaroon
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Builder(
                builder: (context) {
                  final skipPhoto = !_isPhotoEnabled || _guestCategory == 'Nitip';
                  return SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _submitRombongan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brandMaroon,
                        foregroundColor: brandCream,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        skipPhoto ? Icons.print : Icons.arrow_forward,
                        color: brandCream,
                      ),
                      label: Text(
                        skipPhoto ? 'Simpan & Print' : 'Lanjut ke Foto',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );

      case KioskDialogStep.cameraPreview:
        if (!_isCameraInitialized || _cameraController == null) {
          return const Center(
            child: CircularProgressIndicator(color: brandMaroon),
          );
        }
        return Column(
          children: [
            Text(
              "${_namaController.text.trim()} • ${_rombonganController.text} Orang • $_guestCategory",
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox.expand(
                    child: OverflowBox(
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width:
                              _cameraController!.value.previewSize?.height ?? 1,
                          height:
                              _cameraController!.value.previewSize?.width ?? 1,
                          child: CameraPreview(_cameraController!),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Premium Shutter Button
            GestureDetector(
              onTap: _takePhoto,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: brandMaroon, width: 4),
                  color: Colors.transparent,
                ),
                child: Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: brandMaroon,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: brandCream,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );

      case KioskDialogStep.photoConfirm:
        if (_capturedImagePath == null) return const SizedBox.shrink();
        return Column(
          children: [
            Text(
              "${_namaController.text.trim()} • ${_rombonganController.text} Orang • $_guestCategory",
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox.expand(
                    child: Image.file(
                      File(_capturedImagePath!),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _discardPhoto,
                  icon: const Icon(Icons.refresh, color: brandMaroon),
                  label: const Text(
                    'Ulangi',
                    style: TextStyle(
                      color: brandMaroon,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: brandMaroon, width: 1.5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _saveAndPrint,
                  icon: const Icon(Icons.print, color: brandCream),
                  label: const Text(
                    'Simpan & Print',
                    style: TextStyle(
                      color: brandCream,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandMaroon,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCameraStep =
        _currentStep == KioskDialogStep.cameraPreview ||
        _currentStep == KioskDialogStep.photoConfirm;

    return Focus(
      autofocus: true,
      focusNode: _dialogFocus,
      onKeyEvent: (node, event) => _handleKeyEvent(event),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Container(
            width: 500,
            height: isCameraStep
                ? MediaQuery.of(context).size.height * 0.85
                : null,
            decoration: BoxDecoration(
              color: const Color(0xFFFDFBF7), // Premium Cream
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: brandMaroon, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 30,
                  spreadRadius: 5,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildStepIndicator(),
                if (isCameraStep)
                  Expanded(child: _buildContent())
                else
                  _buildContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
