class PhoneValue {
  const PhoneValue({required this.original, required this.e164});
  final String original;
  final String e164;
}

PhoneValue? normalisePhone(String input, {required String countryCode}) {
  final raw = input.trim();
  final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+')) {
    return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(digits)
        ? PhoneValue(original: raw, e164: digits)
        : null;
  }
  final prefix = countryCode == 'GH' ? '+233' : countryCode == 'NG' ? '+234' : null;
  if (prefix == null) return null;
  final local = digits.replaceFirst(RegExp(r'^0'), '');
  if (!RegExp(r'^\d{9,10}$').hasMatch(local)) return null;
  return PhoneValue(original: raw, e164: '$prefix$local');
}

/// Formats a Ghana phone number into the standard 10-digit spaced presentation:
/// `024 456 7890` (3 digits, space, 3 digits, space, 4 digits).
///
/// Accepts raw 10 digits (`0241234567`), E.164 (`+233241234567`), national without 0 (`233241234567`),
/// or 9 digits without leading zero (`241234567`).
/// Returns an empty string if input is null, empty, or does not start with '0'.
String formatGhanaPhone(String? input) {
  if (input == null) return '';
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';

  String digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (trimmed.startsWith('+233') || digits.startsWith('233')) {
    if (digits.startsWith('233')) {
      digits = '0${digits.substring(3)}';
    }
  } else if (digits.length == 9 && !digits.startsWith('0')) {
    digits = '0$digits';
  }

  if (!digits.startsWith('0')) {
    return '';
  }

  if (digits.length > 10) {
    digits = digits.substring(0, 10);
  }

  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i == 3 || i == 6) {
      buffer.write(' ');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Extracts clean 10-digit Ghana phone number starting with '0' (e.g. `0244567890`).
String cleanGhanaPhoneDigits(String? input) {
  if (input == null) return '';
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';

  String digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (trimmed.startsWith('+233') || digits.startsWith('233')) {
    if (digits.startsWith('233')) {
      digits = '0${digits.substring(3)}';
    }
  } else if (digits.length == 9 && !digits.startsWith('0')) {
    digits = '0$digits';
  }

  if (!digits.startsWith('0')) {
    return '';
  }

  if (digits.length > 10) {
    digits = digits.substring(0, 10);
  }
  return digits;
}

/// Checks if a string is a complete and valid 10-digit Ghana phone number starting with 0.
bool isValidGhanaPhoneNumber(String? input) {
  if (input == null) return false;
  final digits = cleanGhanaPhoneDigits(input);
  if (digits.length != 10) return false;
  return RegExp(r'^0[235][0-9]{8}$').hasMatch(digits);
}
