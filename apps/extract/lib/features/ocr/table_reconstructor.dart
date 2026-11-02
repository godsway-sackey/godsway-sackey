import 'dart:math' as math;

import '../../core/models.dart';
import 'ocr_engine.dart';

/// A tentative record built from Stage A text, before review.
class CandidateRow {
  CandidateRow({required this.sourceRow, required this.cells, List<String>? warnings})
      : warnings = warnings ?? [];

  final int sourceRow;

  /// Column key -> raw text, `null` when nothing was found for that column.
  final Map<String, String?> cells;
  final List<String> warnings;
}

class ReconstructionResult {
  const ReconstructionResult({required this.rows, required this.notes});
  final List<CandidateRow> rows;

  /// Job-level notes, e.g. ignored header columns.
  final List<String> notes;
}

/// Turns OCR lines (with or without geometry) into candidate rows using local,
/// explainable rules only. It never invents values: anything it cannot place
/// is kept as a visible warning, and unknown columns stay `null`.
class TableReconstructor {
  const TableReconstructor();

  static final _manualCellSplit = RegExp(r'\s*\|\s*|\t|\s{3,}');
  static final _kvSplit = RegExp(r'\s*[:=]\s*|\t');

  ReconstructionResult reconstruct(List<OcrLine> lines, ExtractionProfile profile) {
    final usable = lines.where((l) => l.text.trim().isNotEmpty).toList();
    if (usable.isEmpty) {
      return const ReconstructionResult(rows: [], notes: ['No text found.']);
    }
    return switch (profile.mode) {
      ExtractionMode.plainText => _plain(lines),
      ExtractionMode.table => _table(_rowsOfCells(usable), profile.columns),
      ExtractionMode.keyValue => _keyValue(_rowsOfCells(usable), profile.columns),
    };
  }

  /// Convenience for typed / pasted text (no geometry).
  ReconstructionResult fromText(String text, ExtractionProfile profile) =>
      reconstruct(text.split(RegExp(r'\r\n|\r|\n')).map(OcrLine.new).toList(), profile);

  // ---------------------------------------------------------------- grouping

  List<List<String>> _rowsOfCells(List<OcrLine> lines) {
    final withBox = lines.every((l) => l.box != null);
    if (!withBox) {
      return [
        for (final l in lines)
          l.text.trim().split(_manualCellSplit).map((c) => c.trim()).toList(),
      ];
    }
    final sorted = [...lines]..sort((a, b) => a.box!.centerY.compareTo(b.box!.centerY));
    final heights = sorted.map((l) => l.box!.height).toList()..sort();
    final tolerance = heights[heights.length ~/ 2] * 0.6;
    final groups = <List<OcrLine>>[];
    for (final line in sorted) {
      if (groups.isNotEmpty) {
        final g = groups.last;
        final center = g.map((l) => l.box!.centerY).reduce((a, b) => a + b) / g.length;
        if ((line.box!.centerY - center).abs() <= tolerance) {
          g.add(line);
          continue;
        }
      }
      groups.add([line]);
    }
    return [
      for (final g in groups)
        (g..sort((a, b) => a.box!.left.compareTo(b.box!.left)))
            .map((l) => l.text.trim())
            .toList(),
    ];
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[*:#.]+$'), '').replaceAll('_', ' ').trim();

  static int? _columnIndexFor(List<String> header, ColumnSpec col) {
    final names = col.matchNames.toSet();
    for (var i = 0; i < header.length; i++) {
      if (names.contains(_norm(header[i]))) return i;
    }
    return null;
  }

  // ------------------------------------------------------------------ table

  ReconstructionResult _table(List<List<String>> rows, List<ColumnSpec> columns) {
    final notes = <String>[];
    Map<String, int?>? headerMap;
    var start = 0;

    final first = rows.first;
    final matches = {for (final c in columns) c.key: _columnIndexFor(first, c)};
    final matched = matches.values.whereType<int>().length;
    if (columns.isNotEmpty && matched >= math.max(1, (columns.length / 2).ceil())) {
      headerMap = matches;
      start = 1;
      final used = matches.values.whereType<int>().toSet();
      final ignored = [
        for (var i = 0; i < first.length; i++)
          if (!used.contains(i) && first[i].isNotEmpty) first[i],
      ];
      if (ignored.isNotEmpty) {
        notes.add('Ignored columns not in this template: ${ignored.join(', ')}');
      }
      for (final c in columns) {
        if (matches[c.key] == null) notes.add('Column "${c.label}" not found in page header.');
      }
    } else {
      notes.add('No header row matched; cells were placed left to right. Check each row.');
    }

    final out = <CandidateRow>[];
    for (var r = start; r < rows.length; r++) {
      final cells = rows[r];
      final row = CandidateRow(sourceRow: r - start + 1, cells: {});
      if (headerMap != null) {
        for (final c in columns) {
          final i = headerMap[c.key];
          row.cells[c.key] = (i != null && i < cells.length && cells[i].isNotEmpty) ? cells[i] : null;
        }
        if (cells.length > first.length) {
          row.warnings.add('Extra text not placed: ${cells.sublist(first.length).join(' | ')}');
        }
      } else {
        for (var i = 0; i < columns.length; i++) {
          row.cells[columns[i].key] = (i < cells.length && cells[i].isNotEmpty) ? cells[i] : null;
        }
        if (cells.length > columns.length) {
          row.warnings.add('Extra text not placed: ${cells.sublist(columns.length).join(' | ')}');
        }
      }
      for (final c in columns) {
        if (c.required && row.cells[c.key] == null) row.warnings.add('Required "${c.label}" is missing');
      }
      out.add(row);
    }
    return ReconstructionResult(rows: out, notes: notes);
  }

  // -------------------------------------------------------------- key/value

  ReconstructionResult _keyValue(List<List<String>> rows, List<ColumnSpec> columns) {
    final row = CandidateRow(sourceRow: 1, cells: {for (final c in columns) c.key: null});
    for (final cells in rows) {
      String label;
      String value;
      if (cells.length >= 2) {
        label = cells.first;
        value = cells.sublist(1).join(' ');
      } else {
        final parts = cells.first.split(_kvSplit);
        if (parts.length < 2) {
          row.warnings.add('Not matched to a field: ${cells.first}');
          continue;
        }
        label = parts.first;
        value = parts.sublist(1).join(': ');
      }
      final col = columns.where((c) => c.matchNames.contains(_norm(label))).firstOrNull;
      if (col == null) {
        row.warnings.add('Not matched to a field: ${cells.join(' ')}');
      } else if (row.cells[col.key] != null) {
        row.warnings.add('Second value for "${col.label}" kept aside: ${value.trim()}');
      } else if (value.trim().isNotEmpty) {
        row.cells[col.key] = value.trim();
      }
    }
    return ReconstructionResult(rows: [row], notes: const []);
  }

  // ------------------------------------------------------------- plain text

  ReconstructionResult _plain(List<OcrLine> lines) {
    final withBox = lines.isNotEmpty && lines.every((l) => l.box != null);
    final text = withBox
        ? _rowsOfCells(lines).map((cells) => cells.join(' ')).join('\n')
        : lines.map((l) => l.text).join('\n');
    final paragraphs = text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.replaceAll(RegExp(r'[ \t]+$', multiLine: true), '').trim())
        .where((p) => p.isNotEmpty)
        .toList();
    return ReconstructionResult(
      rows: [
        for (var i = 0; i < paragraphs.length; i++)
          CandidateRow(sourceRow: i + 1, cells: {ExtractionProfile.textColumn.key: paragraphs[i]}),
      ],
      notes: const [],
    );
  }
}

