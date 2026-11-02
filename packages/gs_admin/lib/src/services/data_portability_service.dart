class GsDataPortabilityService {
  const GsDataPortabilityService();

  static final RegExp _numericValuePattern = RegExp(r'^[+-]?\d+(\.\d+)?$');

  /// Converts tabular data into RFC 4180 CSV formatted string with spreadsheet
  /// formula-injection neutralization (`=`, `@`, `\t`, or non-numeric `+`/`-`).
  static String toCsv({
    required List<String> headers,
    required List<List<dynamic>> rows,
    bool neutralizeFormulas = true,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      headers
          .map(
              (h) => _escapeCsvField(h, neutralizeFormulas: neutralizeFormulas))
          .join(','),
    );
    for (final row in rows) {
      buffer.writeln(
        row
            .map(
              (field) => _escapeCsvField(
                field?.toString() ?? '',
                neutralizeFormulas: neutralizeFormulas,
              ),
            )
            .join(','),
      );
    }
    return buffer.toString();
  }

  /// Parses CSV string into headers and row maps (supporting UTF-8 BOM and RFC 4180 quotes).
  static List<Map<String, String>> parseCsv(String csvContent) {
    final normalized =
        csvContent.startsWith('\uFEFF') ? csvContent.substring(1) : csvContent;
    final lines = normalized
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.length < 2) return [];

    final headers = _parseCsvLine(lines.first);
    final results = <Map<String, String>>[];

    for (int i = 1; i < lines.length; i++) {
      final values = _parseCsvLine(lines[i]);
      final rowMap = <String, String>{};
      for (int h = 0; h < headers.length; h++) {
        final header = headers[h];
        final val = h < values.length ? values[h] : '';
        rowMap[header] = val;
      }
      results.add(rowMap);
    }
    return results;
  }

  static bool isPotentiallyDangerousFormula(String value) {
    if (value.isEmpty) return false;
    final first = value[0];
    if (first == '=' || first == '@' || first == '\t') return true;
    if ((first == '+' || first == '-') &&
        !_numericValuePattern.hasMatch(value)) {
      // Allow international phone numbers like +233 24 478 9900? Note Excel still treats
      // +233... as arithmetic unless quoted/prefixed, so prefixing with ' keeps phone safe in Excel.
      return true;
    }
    return false;
  }

  static String _escapeCsvField(
    String field, {
    required bool neutralizeFormulas,
  }) {
    final safe = neutralizeFormulas && isPotentiallyDangerousFormula(field)
        ? "'$field"
        : field;
    if (safe.contains(',') ||
        safe.contains('"') ||
        safe.contains('\n') ||
        safe.contains('\r')) {
      final escaped = safe.replaceAll('"', '""');
      return '"$escaped"';
    }
    return safe;
  }

  static List<String> _parseCsvLine(String line) {
    final result = <String>[];
    final buffer = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        result.add(_unescapeFormulaPrefix(buffer.toString().trim()));
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }
    result.add(_unescapeFormulaPrefix(buffer.toString().trim()));
    return result;
  }

  static String _unescapeFormulaPrefix(String value) {
    if (value.length >= 2 &&
        value.startsWith("'") &&
        isPotentiallyDangerousFormula(value.substring(1))) {
      return value.substring(1);
    }
    return value;
  }
}

// Backward compatibility aliases
typedef SoosDataPortabilityService = GsDataPortabilityService;
typedef gsDataPortabilityService = GsDataPortabilityService;
