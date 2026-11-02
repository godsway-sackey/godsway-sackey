import 'package:flutter/services.dart';

/// TextInputFormatter for Ghana phone numbers that:
/// 1. Ensures the number starts with '0'. Blocks non-'0' initial digits.
/// 2. Limits entry to a maximum of 10 digits.
/// 3. Blocks further entry beyond 10 digits.
/// 4. Automatically formats to `024 456 7890` (groups of 3, 3, 4 digits).
/// 5. Intelligently converts pasted `+233` or 9-digit numbers into standard `0XX` form.
class GhanaPhoneInputFormatter extends TextInputFormatter {
  const GhanaPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // If the input was cleared entirely, allow empty value
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final oldDigits = oldValue.text.replaceAll(RegExp(r'\D'), '');
    String newText = newValue.text;

    // Handle backspace when the cursor was immediately after a space:
    // e.g. "024 |456" -> backspace deletes the space. We also delete the digit preceding the space.
    if (oldValue.text.length == newValue.text.length + 1 &&
        oldValue.selection.isCollapsed &&
        oldValue.selection.baseOffset > 0 &&
        oldValue.text[oldValue.selection.baseOffset - 1] == ' ') {
      final spacePos = oldValue.selection.baseOffset - 1;
      if (spacePos > 0) {
        final prefix = oldValue.text.substring(0, spacePos - 1);
        final suffix = oldValue.text.substring(oldValue.selection.baseOffset);
        final adjusted = '$prefix$suffix';
        return formatEditUpdate(
          oldValue,
          TextEditingValue(
            text: adjusted,
            selection: TextSelection.collapsed(offset: spacePos - 1),
          ),
        );
      }
    }

    // Extract digits from the new text
    String digits = newText.replaceAll(RegExp(r'\D'), '');

    // Normalize international +233 or 233 pasted formats
    if (newText.trim().startsWith('+233') || digits.startsWith('233')) {
      if (digits.startsWith('233')) {
        digits = '0${digits.substring(3)}';
      }
    } else if (digits.length == 9 && !digits.startsWith('0')) {
      // 9 digits missing leading zero (e.g. 244123456)
      digits = '0$digits';
    }

    // If the string contains digits but does not start with '0', block it!
    if (digits.isNotEmpty && !digits.startsWith('0')) {
      return oldValue;
    }

    // Block further entry beyond 10 digits:
    // If old text already reached 10 digits and new text has >10 digits, reject.
    if (oldDigits.length >= 10 && digits.length > 10) {
      return oldValue;
    }

    // Cap at 10 digits if more were pasted
    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }

    // Build formatted string: "024 456 7890"
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i == 3 || i == 6) {
        buffer.write(' ');
      }
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();

    // Calculate cursor position based on number of digits before old/new cursor
    int digitsBeforeCursor = 0;
    final cursorEnd = newValue.selection.end;
    for (int i = 0; i < cursorEnd && i < newValue.text.length; i++) {
      if (RegExp(r'\d').hasMatch(newValue.text[i])) {
        digitsBeforeCursor++;
      }
    }

    // Adjust for +233 normalization if prepended 0
    if (digitsBeforeCursor > digits.length) {
      digitsBeforeCursor = digits.length;
    }

    int newCursorPos = 0;
    int digitCount = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (RegExp(r'\d').hasMatch(formatted[i])) {
        digitCount++;
      }
      if (digitCount == digitsBeforeCursor) {
        newCursorPos = i + 1;
        break;
      }
    }

    if (digitsBeforeCursor == 0) {
      newCursorPos = 0;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursorPos),
    );
  }
}

