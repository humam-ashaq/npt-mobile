import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/modules/kasih_usher/guestbook/controllers/usher_tamu_controller.dart';

class PrinterSettingsDialog extends StatefulWidget {
  const PrinterSettingsDialog({super.key});

  @override
  State<PrinterSettingsDialog> createState() => _PrinterSettingsDialogState();
}

class _PrinterSettingsDialogState extends State<PrinterSettingsDialog> {
  static const Color brandMaroon = Color(0xFF782E2F);
  static const Color brandCream = Color(0xFFFFF7E4);

  final UsherTamuController _controller = Get.find<UsherTamuController>();
  late TextEditingController _paddingController;
  late int _currentPadding;

  @override
  void initState() {
    super.initState();
    _currentPadding = _controller.totalPaddingDots.value;
    _paddingController = TextEditingController(text: '$_currentPadding');
  }

  @override
  void dispose() {
    _paddingController.dispose();
    super.dispose();
  }

  void _adjustPadding(int delta) {
    setState(() {
      _currentPadding = (_currentPadding + delta).clamp(0, 500);
      _paddingController.text = '$_currentPadding';
    });
  }

  void _resetDefault() {
    setState(() {
      _currentPadding = UsherTamuController.defaultPaddingDots;
      _paddingController.text = '$_currentPadding';
    });
  }

  void _saveSettings() {
    final parsed = int.tryParse(_paddingController.text.trim()) ?? _currentPadding;
    final finalValue = parsed.clamp(0, 500);
    _controller.savePrinterPadding(finalValue);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: 440,
        decoration: BoxDecoration(
          color: const Color(0xFFFDFBF7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: brandMaroon, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: brandMaroon.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.print, color: brandMaroon, size: 28),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengaturan Printer',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: brandMaroon,
                        ),
                      ),
                      Text(
                        'Kalibrasi Jarak Vertikal Label',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber.shade900, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ubah nilai padding vertikal untuk mencegah teks bergeser (drift) setelah 100+ kali cetak.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Total Padding (Dots):',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: brandMaroon,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => _adjustPadding(-5),
                  icon: const Text(
                    '-5',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: brandMaroon,
                    ),
                  ),
                  tooltip: '-5 dots',
                  style: IconButton.styleFrom(
                    backgroundColor: brandMaroon.withValues(alpha: 0.1),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  onPressed: () => _adjustPadding(-1),
                  icon: const Icon(Icons.remove, size: 20),
                  tooltip: '-1 dot',
                  style: IconButton.styleFrom(
                    backgroundColor: brandMaroon.withValues(alpha: 0.1),
                    foregroundColor: brandMaroon,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _paddingController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: brandMaroon,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: brandMaroon.withValues(alpha: 0.3)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: brandMaroon, width: 2),
                      ),
                      suffixText: 'dots',
                      suffixStyle: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    onChanged: (val) {
                      final n = int.tryParse(val);
                      if (n != null) {
                        _currentPadding = n;
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () => _adjustPadding(1),
                  icon: const Icon(Icons.add, size: 20),
                  tooltip: '+1 dot',
                  style: IconButton.styleFrom(
                    backgroundColor: brandMaroon.withValues(alpha: 0.1),
                    foregroundColor: brandMaroon,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  onPressed: () => _adjustPadding(5),
                  icon: const Text(
                    '+5',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: brandMaroon,
                    ),
                  ),
                  tooltip: '+5 dots',
                  style: IconButton.styleFrom(
                    backgroundColor: brandMaroon.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _resetDefault,
                icon: const Icon(Icons.restore, size: 16),
                label: const Text(
                  'Reset Default (142 dots)',
                  style: TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(foregroundColor: brandMaroon),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal', style: TextStyle(color: Colors.grey)),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandMaroon,
                    foregroundColor: brandCream,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text(
                    'Simpan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
