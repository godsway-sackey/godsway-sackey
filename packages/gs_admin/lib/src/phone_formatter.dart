import 'package:flutter/services.dart';

/// Formats phone numbers strictly into 10 digits formatted as `024 478 9900`.
class GhanaPhoneFormatter extends TextInputFormatter {
  const GhanaPhoneFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Extract only digits
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');

    // Cap strictly at 10 digits
    final cappedDigits = digitsOnly.length > 10 ? digitsOnly.substring(0, 10) : digitsOnly;

    final buffer = StringBuffer();
    for (int i = 0; i < cappedDigits.length; i++) {
      if (i == 3 || i == 6) {
        buffer.write(' ');
      }
      buffer.write(cappedDigits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Formats a raw 10-digit string into `024 478 9900`.
String formatGhanaPhone(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 10) return input;
  return '${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6, 10)}';
}

/// Extracts only digits from a formatted phone string.
String cleanGhanaPhone(String input) => input.replaceAll(RegExp(r'\D'), '');

/// Validates that a phone string contains exactly 10 digits formatted like `024 478 9900`.
String? validateGhanaPhone(String? value, {bool required = true}) {
  final clean = cleanGhanaPhone(value ?? '');
  if (clean.isEmpty) {
    return required ? 'Phone number is required' : null;
  }
  if (!clean.startsWith('0')) {
    return 'Phone number must start with 0 (e.g. 024 478 9900)';
  }
  if (clean.length != 10) {
    return 'Phone must be exactly 10 digits (format: 024 478 9900)';
  }
  return null;
}

