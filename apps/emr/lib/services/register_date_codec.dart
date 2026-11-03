import 'package:gs_ui/gs_ui.dart';

/// Presentation-only adapter for register date-only field values.
///
/// New and existing register values continue to use ISO calendar dates
/// (YYYY-MM-DD), without UTC conversion or a timezone offset. The user-facing
/// field instead displays and accepts DD-MM-YYYY. Unrecognised defaults stay
/// visible but fail field validation rather than being reinterpreted.
class RegisterDateCodec {
  const RegisterDateCodec._();

  static DateTime? parseIso(String raw) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$')
        .firstMatch(raw.trim());
    if (match == null) return null;
    return GsDate.parse('${match[3]}-${match[2]}-${match[1]}');
  }

  static String iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String display(String? stored) {
    if (stored == null) return '';
    final date = parseIso(stored);
    return date == null ? stored : GsDate.format(date);
  }

  /// Convert valid manual DD-MM-YYYY input to a date-only ISO string.
  /// Invalid/partial text stays visible and is rejected by GsDateField.
  static String toStored(String visible) {
    final text = visible.trim();
    final date = GsDate.parse(text);
    return date == null ? text : iso(date);
  }

  /// Keep historical ISO defaults, but canonicalize a valid DD-MM-YYYY
  /// schema default for new entries even if the user never edits the field.
  static String normalizeDefault(String raw) {
    final date = parseIso(raw) ?? GsDate.parse(raw);
    return date == null ? raw : iso(date);
  }
}
