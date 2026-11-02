import 'dart:math';

/// 13-Character Human-Readable Patient ID Generator and Modulo-36 Checksum Validator.
///
/// Format: FFRRYYNNXXC (13 characters)
/// Segment  Meaning
/// FF       Facility code (2 chars)
/// RR       Region or district code (2 chars)
/// YY       Year of first registration (2 digits)
/// NNNN     Sequential or random integer (4 digits)
/// XX       Patient name code (2 letters)
/// C        Alphanumeric Modulo-36 Checksum (1 char)
class PatientIdGenerator {
  static const String _charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  /// Generates a compliant 13-character ID directly from code parameters.
  static String generateWithCodes({
    required String facilityCode,
    required String regionCode,
    required int year,
    required String patientName,
    int? sequenceNumber,
  }) {
    final ff = _sanitizeCode(facilityCode, defaultVal: 'FC');
    final rr = _sanitizeCode(regionCode, defaultVal: 'RG');
    final yy = (year % 100).toString().padLeft(2, '0');

    final nVal = sequenceNumber != null
        ? (sequenceNumber % 10000)
        : (Random().nextInt(9000) + 1000);
    final nnnn = nVal.toString().padLeft(4, '0');

    final xx = _nameCode(patientName);
    final base = '$ff$rr$yy$nnnn$xx'; // 12 characters
    final c = _checksum(base);
    return '$base$c'; // Exactly 13 characters
  }

  /// Verifies whether a 13-character patient code has a valid checksum.
  static bool validate(String code) {
    final clean = code.trim().toUpperCase();
    if (clean.length != 13) return false;

    final base = clean.substring(0, 12);
    final expectedChecksum = clean[12];
    final calculated = _checksum(base);

    return expectedChecksum == calculated;
  }

  static String _sanitizeCode(String val, {required String defaultVal}) {
    final s = val.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (s.isEmpty) return defaultVal;
    if (s.length == 1) return '${s}0';
    return s.substring(0, 2);
  }

  static String _nameCode(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'XX';
    if (parts.length == 1) {
      final single =
          parts[0].replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
      if (single.isEmpty) return 'XX';
      if (single.length == 1) return '${single}X';
      return single.substring(0, 2);
    }

    final first =
        parts.first.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final last = parts.last.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();

    final fChar = first.isNotEmpty ? first[0] : 'X';
    final lChar = last.isNotEmpty ? last[0] : 'X';

    return '$fChar$lChar';
  }

  static String _checksum(String base12) {
    var sum = 0;
    for (var i = 0; i < base12.length; i++) {
      final char = base12[i];
      final val = _charset.indexOf(char);
      if (val != -1) {
        sum += val * (i + 1);
      }
    }
    return _charset[sum % 36];
  }
}

