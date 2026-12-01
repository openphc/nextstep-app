import 'package:flutter/services.dart';

/// Keeps the 10-digit national number. A pasted "+91 98765 43210" or "09876543210"
/// becomes "9876543210" instead of being cut to the first 10 digits (a different number).
class IndianMobileFormatter extends TextInputFormatter {
  const IndianMobileFormatter();

  static String national(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 && digits.startsWith('91')) digits = digits.substring(2);
    if (digits.length > 10 && digits.startsWith('0')) digits = digits.substring(1);
    return digits.length > 10 ? digits.substring(0, 10) : digits;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = national(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
