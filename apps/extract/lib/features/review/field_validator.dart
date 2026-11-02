import '../../core/models.dart';

/// Local, deterministic checks on a field value. Produces warning flags;
/// never rewrites the value.
class FieldValidator {
  const FieldValidator._();

  static final _integer = RegExp(r'^[+-]?\d+$');
  static final _decimal = RegExp(r'^[+-]?(\d{1,3}(,\d{3})+|\d+)(\.\d+)?$');
  static final _dmy = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2}|\d{4})$');
  static final _iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final _time = RegExp(r'^([01]?\d|2[0-3])[:.]([0-5]\d)(\s?[ap]\.?m\.?)?$',
      caseSensitive: false);
  static const _bools = {'yes', 'no', 'y', 'n', 'true', 'false', '✓', '✗', 'x'};

  /// Markers a transcriber can type to flag unclear text.
  static final uncertainMarker =
      RegExp(r'\[\?\]|\[unclear\]|\[illegible\]', caseSensitive: false);
  static final unreadableCell =
      RegExp(r'^\s*(\?|\[\?\]|\[unreadable\]|\[illegible\])\s*$', caseSensitive: false);

  static List<String> check(ColumnType type, String? value) {
    if (value == null || value.trim().isEmpty) return const [];
    final v = value.trim();
    final flags = <String>[];
    if (uncertainMarker.hasMatch(v)) flags.add('Marked unclear');
    switch (type) {
      case ColumnType.text:
        break;
      case ColumnType.integer:
        if (!_integer.hasMatch(v)) flags.add('Not a whole number');
      case ColumnType.decimal:
        if (!_decimal.hasMatch(v)) flags.add('Not a number');
      case ColumnType.date:
        if (!_isValidDate(v)) flags.add('Date not recognised');
      case ColumnType.time:
        if (!_time.hasMatch(v)) flags.add('Time not recognised');
      case ColumnType.boolean:
        if (!_bools.contains(v.toLowerCase())) flags.add('Not yes / no');
    }
    return flags;
  }

  static bool _isValidDate(String v) {
    int y, m, d;
    final iso = _iso.firstMatch(v);
    final dmy = _dmy.firstMatch(v);
    if (iso != null) {
      y = int.parse(iso[1]!);
      m = int.parse(iso[2]!);
      d = int.parse(iso[3]!);
    } else if (dmy != null) {
      d = int.parse(dmy[1]!);
      m = int.parse(dmy[2]!);
      y = int.parse(dmy[3]!);
      if (y < 100) y += 2000;
    } else {
      return false;
    }
    if (m < 1 || m > 12 || d < 1) return false;
    final last = DateTime(y, m + 1, 0).day;
    return d <= last;
  }
}

