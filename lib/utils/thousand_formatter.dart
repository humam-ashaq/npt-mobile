import 'package:flutter/services.dart';

class ThousandSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Calculate pure digits before cursor in raw input
    int cursorIndex = newValue.selection.baseOffset;
    if (cursorIndex < 0) cursorIndex = 0;
    if (cursorIndex > newValue.text.length) cursorIndex = newValue.text.length;

    int digitsBeforeCursor = 0;
    for (int i = 0; i < cursorIndex; i++) {
      if (RegExp(r'\d').hasMatch(newValue.text[i])) {
        digitsBeforeCursor++;
      }
    }

    // 2. Strip all non-digit characters from the new input
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    int originalDigitsLength = digitsOnly.length;
    
    // Remove leading zeros (except a lone '0')
    if (digitsOnly.length > 1) {
      digitsOnly = digitsOnly.replaceAll(RegExp(r'^0+'), '');
      if (digitsOnly.isEmpty) digitsOnly = '0';
    }

    int removedLeadingZeros = originalDigitsLength - digitsOnly.length;
    digitsBeforeCursor = (digitsBeforeCursor - removedLeadingZeros).clamp(0, digitsOnly.length);
    
    // 3. Insert dots as thousand separators (from right to left)
    //    "1200000" -> "1.200.000"
    String formatted = '';
    for (int i = 0; i < digitsOnly.length; i++) {
      if (i > 0 && (digitsOnly.length - i) % 3 == 0) {
        formatted += '.';
      }
      formatted += digitsOnly[i];
    }
    
    // 4. Calculate new cursor position by counting digits
    int newCursorOffset = 0;
    int digitCount = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (digitCount == digitsBeforeCursor) {
        break;
      }
      if (RegExp(r'\d').hasMatch(formatted[i])) {
        digitCount++;
      }
      newCursorOffset = i + 1;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursorOffset),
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
