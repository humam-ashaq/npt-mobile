import 'package:flutter/services.dart';

class ThousandSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Strip all non-digit characters from the new input
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    
    // 2. Remove leading zeros (except a lone '0')
    if (digitsOnly.length > 1) {
      digitsOnly = digitsOnly.replaceAll(RegExp(r'^0+'), '');
      if (digitsOnly.isEmpty) digitsOnly = '0';
    }
    
    // 3. Insert dots as thousand separators (from right to left)
    //    "1200000" -> "1.200.000"
    String formatted = '';
    for (int i = 0; i < digitsOnly.length; i++) {
      if (i > 0 && (digitsOnly.length - i) % 3 == 0) {
        formatted += '.';
      }
      formatted += digitsOnly[i];
    }
    
    // 4. Return the formatted value with cursor at the end
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static int parse(String formatted) {
    return int.tryParse(formatted.replaceAll('.', '')) ?? 0;
  }

  static String format(int value) {
    String digitsOnly = value.toString();
    String formatted = '';
    for (int i = 0; i < digitsOnly.length; i++) {
      if (i > 0 && (digitsOnly.length - i) % 3 == 0) {
        formatted += '.';
      }
      formatted += digitsOnly[i];
    }
    return formatted;
  }
}
