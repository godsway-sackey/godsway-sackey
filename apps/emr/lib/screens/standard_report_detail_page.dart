import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../data/standard_reports.dart';

/// A descriptive summary derived from local register entries.
/// Internal class name retained for compatibility with older source imports.
class StandardReportDetailPage extends StatelessWidget {
  const StandardReportDetailPage({
    super.key,
    required this.store,
    required this.report,
    this.selectedEntries,
    this.periodLabel = 'All available data',
  });

  final EmrStore store;
  final StandardReport report;
  final List<RegisterEntry>? selectedEntries;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final entries = (selectedEntries ?? store.entries)
        .where((e) => e.registerId == report.registerId && !e.isDeleted)
        .toList();
    final metrics = StandardReportsCatalog.computeMetrics(report, entries);
    final register = store.getRegisterById(report.registerId);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F5),
      appBar: AppBar(
        title: const Text('Summary Report'),
        actions: [
          IconButton(
            tooltip: 'Generate Report CSV',
            icon: const Icon(Icons.table_chart_outlined),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => _ReportCsvView(
                  reportTitle: report.title,
                  csv: _makeCsv(
                    report: report,
                    periodLabel: periodLabel,
                    facility: store.facility,
                    metrics: metrics,
                  ),
                ),
              ));
            },
          ),
        ],
      ),
      body: ListView(
        key: const Key('emr_summary_report_detail'),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(report.title,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
                  const SizedBox(height: 6),
                  Text(
                    '${store.facility.name} · $periodLabel · ${entries.length} recorded entries',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Source: ${register?.name ?? report.registerId}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'This is an informational summary of locally available data, not an official return or a verified clinical indicator.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 22),
                  GsWorkstationGroup(
                    children: [
                      for (final metric in report.metrics)
                        GsWorkstationRow(
                          icon: Icons.bar_chart_outlined,
                          label: metric.label,
                          value: '${metrics[metric.label] ?? 0}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Only aggregated counts are shown here. The original register entries remain in Available Registers.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _makeCsv({
    required StandardReport report,
    required String periodLabel,
    required Facility facility,
    required Map<String, int> metrics,
  }) {
    final rows = <List<dynamic>>[
      ['REPORT', report.title],
      ['PERIOD', periodLabel],
      ['FACILITY', facility.name],
      [],
      ['INDICATOR', 'COUNT'],
      for (final item in metrics.entries) [item.key, item.value],
      [],
      ['NOTICE', 'Descriptive local-data summary; not an official or certified report.'],
    ];
    return const ListToCsvConverter().convert(rows);
  }
}

class _ReportCsvView extends StatelessWidget {
  const _ReportCsvView({required this.reportTitle, required this.csv});
  final String reportTitle;
  final String csv;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Report CSV'),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Copy CSV'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: csv));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('CSV copied to clipboard')),
              );
            }
          },
        ),
      ],
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(reportTitle, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              SelectableText(csv, style: const TextStyle(fontFamily: 'monospace')),
            ],
          ),
        ),
      ),
    ),
  );
}
