import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../data/standard_reports.dart';

class StandardReportDetailPage extends StatelessWidget {
  final EmrStore store;
  final StandardReport report;

  const StandardReportDetailPage({
    super.key,
    required this.store,
    required this.report,
  });

  @override
  Widget build(BuildContext context) {
    final facility = store.facility;
    final reg = store.getRegisterById(report.registerId);
    final entries = store.entries.where((e) => e.registerId == report.registerId).toList();
    final metrics = StandardReportsCatalog.computeMetrics(report, entries);

    return Scaffold(
      backgroundColor: GsColors.canvas,
      appBar: AppBar(
        title: const Text('GHS Return Report', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Export Report CSV',
            onPressed: () => _exportReportCsv(context, facility, report, metrics),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Report Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.title,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: GsColors.ink),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Facility: ${facility.name} (${facility.facilityCode}) • District: ${facility.district} • Year: ${facility.reportingYear}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Source Register: ${reg?.name ?? report.registerId} (${entries.length} raw entries)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: GsColors.crimson),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Indicator Metric Tallies
            const Text(
              'Compiled Health Indicators',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: GsColors.ink),
            ),
            const SizedBox(height: 12),

            for (final metric in report.metrics) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        metric.label,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: GsColors.crimson.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${metrics[metric.label] ?? 0}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: GsColors.crimson,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Raw Source Entries Summary
            Text(
              'Contributing Register Records (${entries.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: GsColors.ink),
            ),
            const SizedBox(height: 12),

            if (entries.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: Text('No data recorded for this register yet.')),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: entries.length,
                itemBuilder: (context, idx) {
                  final en = entries[idx];
                  return Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      title: Text(
                        'Entry #${idx + 1} • ${en.timestamp.toLocal().toString().substring(0, 16)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      subtitle: Text(
                        en.values.entries.map((e) => '${e.key}: ${e.value}').join(', '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _exportReportCsv(
    BuildContext context,
    Facility facility,
    StandardReport report,
    Map<String, int> metrics,
  ) {
    final rows = <List<dynamic>>[];
    rows.add(['REPORT', report.title]);
    rows.add(['FACILITY', facility.name]);
    rows.add(['FACILITY_CODE', facility.facilityCode]);
    rows.add(['DISTRICT', facility.district]);
    rows.add(['REPORTING_YEAR', facility.reportingYear]);
    rows.add([]);
    rows.add(['INDICATOR_LABEL', 'TOTAL_COUNT']);

    for (final m in report.metrics) {
      rows.add([m.label, metrics[m.label] ?? 0]);
    }

    final csv = const ListToCsvConverter().convert(rows);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exported GHS Return CSV'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }
}
