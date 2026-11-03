/// Stable, XLSForm-safe field names generated from user-facing labels.
/// Imported field names are never rewritten by this helper.
class FieldKeyService {
  static String create(
    String label, {
    Iterable<String> existingKeys = const [],
    int fallbackOrder = 0,
  }) {
    var base = label.trim().toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (base.isEmpty) base = 'field_${fallbackOrder + 1}';
    if (!RegExp(r'^[a-z_]').hasMatch(base)) base = 'field_$base';
    final used = existingKeys.map((s) => s.toLowerCase()).toSet();
    var candidate = base;
    var suffix = 2;
    while (used.contains(candidate)) {
      candidate = '${base}_${suffix++}';
    }
    return candidate;
  }
}
