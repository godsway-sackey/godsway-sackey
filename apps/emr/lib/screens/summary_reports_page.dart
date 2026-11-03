import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_ui/gs_ui.dart';

import '../data/emr_store.dart';
import '../services/summary_analytics.dart';
import 'standard_report_detail_page.dart';

/// Separate report workspace; all figures derive from local register entries.
class SummaryReportsPage extends StatefulWidget {
  const SummaryReportsPage({super.key, required this.store});
  final EmrStore store;
  @override
  State<SummaryReportsPage> createState() => _SummaryReportsPageState();
}

class _SummaryReportsPageState extends State<SummaryReportsPage> {
  SummaryPeriod _period = SummaryPeriod.thisMonth;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final snapshot = SummarySnapshot.fromData(
        entries: widget.store.entries,
        registers: widget.store.registers,
        period: _period,
      );
      final programs = snapshot.programCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return Scaffold(
        backgroundColor: const Color(0xFFF3F3F5),
        appBar: AppBar(title: const Text('Summary Reports')),
        body: ListView(
          key: const Key('emr_summary_reports'),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 34),
          children: [
            Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text(
                  'Descriptive analytics from locally available register entries. Not a certified regulatory return.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<SummaryPeriod>(
                    key: const Key('emr_summary_period'),
                    value: _period,
                    decoration: const InputDecoration(
                      labelText: 'Reporting period',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final period in SummaryPeriod.values)
                        DropdownMenuItem(value: period, child: Text(period.label)),
                    ],
                    onChanged: (period) {
                      if (period != null) setState(() => _period = period);
                    },
                  ),
                ),
                const SizedBox(height: 18),
                GsWorkstationGroup(children: [
                  GsWorkstationRow(
                    icon: Icons.description_outlined,
                    label: 'Register Entries',
                    value: '${snapshot.entryCount}',
                  ),
                  GsWorkstationRow(
                    icon: Icons.people_outline,
                    label: 'Unique Linked Patients',
                    value: '${snapshot.distinctPatientCount}',
                  ),
                  GsWorkstationRow(
                    icon: Icons.menu_book_outlined,
                    label: 'Configured Registers',
                    value: '${snapshot.registers}',
                  ),
                ]),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    key: const Key('emr_summary_csv'),
                    icon: const Icon(Icons.table_chart_outlined),
                    label: const Text('Generate Summary CSV'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _SummaryCsvPage(
                          csv: snapshot.toCsv(widget.store.registers),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Activity by Program',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                GsWorkstationGroup(children: [
                  if (programs.isEmpty)
                    const Padding(padding: EdgeInsets.all(22),
                        child: Text('No entries for this period.')),
                  for (final item in programs)
                    GsWorkstationRow(
                      icon: Icons.bar_chart_outlined,
                      label: item.key,
                      value: '${item.value}',
                    ),
                ]),
                const SizedBox(height: 24),
                const Text('Report Templates',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('Optional field-based summaries using the data recorded in each register.',
                    style: TextStyle(fontSize: 12)),
                const SizedBox(height: 12),
                GsWorkstationGroup(children: [
                  if (widget.store.standardReports.isEmpty)
                    const Padding(padding: EdgeInsets.all(22),
                        child: Text('No report templates configured.')),
                  for (final report in widget.store.standardReports)
                    GsWorkstationRow(
                      icon: Icons.assessment_outlined,
                      label: report.title,
                      description: '${widget.store.getRegisterById(report.registerId)?.name ?? 'Unlinked register'} · ${report.frequency}',
                      value: '${snapshot.registerCounts[report.registerId] ?? 0}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StandardReportDetailPage(
                            store: widget.store,
                            report: report,
                            selectedEntries: snapshot.entries,
                            periodLabel: _period.label,
                          ),
                        ),
                      ),
                    ),
                ]),
              ]),
            )),
          ],
        ),
      );
    },
  );
}

class _SummaryCsvPage extends StatelessWidget {
  const _SummaryCsvPage({required this.csv});
  final String csv;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Summary CSV'),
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
          constraints: const BoxConstraints(maxWidth: 800),
          child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace')),
        ),
      ),
    ),
  );
}
