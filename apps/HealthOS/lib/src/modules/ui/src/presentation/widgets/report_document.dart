import 'package:flutter/material.dart';

import '../../theme/healthos_legacy_theme.dart';

/// Shared print-oriented document shell for read-only statutory outputs.
///
/// The application supplies the official form-specific rows and mapping state.
/// This widget deliberately contains no clinical/reporting rules.
class HealthOSPrintDocument extends StatelessWidget {
  const HealthOSPrintDocument({
    super.key,
    required this.child,
    this.width = 1200,
  });

  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: brand.cardSolid,
            border: Border.all(color: brand.text, width: 1.2),
          ),
          child: Padding(padding: const EdgeInsets.all(18), child: child),
        ),
      ),
    );
  }
}

class HealthOSReportNotice extends StatelessWidget {
  const HealthOSReportNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: brand.accentGlow,
        border: Border.all(color: brand.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class HealthOSReportHeader extends StatelessWidget {
  const HealthOSReportHeader({
    super.key,
    required this.title,
    required this.metadata,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Map<String, String> metadata;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 2),
        Text(subtitle!, textAlign: TextAlign.center),
      ],
      const SizedBox(height: 12),
      HealthOSReportTable(
        headers: metadata.keys.toList(growable: false),
        rows: [metadata.values.toList(growable: false)],
      ),
    ],
  );
}

class HealthOSReportSection extends StatelessWidget {
  const HealthOSReportSection({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: Colors.black87,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

class HealthOSReportTable extends StatelessWidget {
  const HealthOSReportTable({
    super.key,
    required this.headers,
    required this.rows,
    this.firstColumnFlex = 2.8,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final double firstColumnFlex;

  @override
  Widget build(BuildContext context) => Table(
    border: TableBorder.all(color: Colors.black54),
    columnWidths: {
      for (var index = 0; index < headers.length; index++)
        index: index == 0
            ? FlexColumnWidth(firstColumnFlex)
            : const FlexColumnWidth(),
    },
    children: [
      TableRow(
        decoration: const BoxDecoration(color: Color(0xffe5e7eb)),
        children: headers.map(_headerCell).toList(growable: false),
      ),
      ...rows.map(
        (row) => TableRow(children: row.map(_cell).toList(growable: false)),
      ),
    ],
  );

  Widget _headerCell(String text) => Padding(
    padding: const EdgeInsets.all(5),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );

  Widget _cell(String text) => Padding(
    padding: const EdgeInsets.all(5),
    child: Text(text, style: const TextStyle(fontSize: 11)),
  );
}
