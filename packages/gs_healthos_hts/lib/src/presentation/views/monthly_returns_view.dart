import 'package:flutter/material.dart';
import '../../domain/hts_summary.dart';
import '../../data/hts_repository.dart';
import '../../print/hts_print_templates.dart';

class MonthlyReturnsView extends StatefulWidget {
  final HtsRepository repository;
  final String facilityId;
  final String facilityName;
  final String subdistrict;
  final String district;
  final String region;

  const MonthlyReturnsView({
    super.key,
    required this.repository,
    required this.facilityId,
    required this.facilityName,
    this.subdistrict = '',
    this.district = '',
    this.region = '',
  });

  @override
  State<MonthlyReturnsView> createState() => _MonthlyReturnsViewState();
}

class _MonthlyReturnsViewState extends State<MonthlyReturnsView> {
  HtsMonthlyReport? _report;
  bool _loading = true;
  late int _selectedYear;
  late int _selectedMonth;
  int _breakdownTab =
      0; // 0=Age&Sex, 1=Populations, 2=TestingPoints, 3=EntryPoints, 4=Organisations

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _loading = true);
    final rep = await widget.repository.generateMonthlyReport(
      facilityId: widget.facilityId,
      facilityName: widget.facilityName,
      subdistrict: widget.subdistrict,
      district: widget.district,
      region: widget.region,
      year: _selectedYear,
      month: _selectedMonth,
    );
    if (mounted) {
      setState(() {
        _report = rep;
        _loading = false;
      });
    }
  }

  void _showPrintModal() {
    if (_report == null) return;
    final html = HtsPrintTemplates.formatMonthlyReturnsHtml(report: _report!);

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('NASCP Monthly Returns Print Layout'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      'Monthly HTC return compiled from the active register for $_selectedMonth/$_selectedYear:'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: SelectableText(
                      html,
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.print),
              label: const Text('Simulate Print'),
              onPressed: () {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Monthly Returns sent to print preview.')),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _selectReportingMonth() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime(_selectedYear, _selectedMonth),
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 1, 12),
      helpText: 'Select a day in the reporting month',
    );
    if (selected == null) return;
    setState(() {
      _selectedYear = selected.year;
      _selectedMonth = selected.month;
    });
    await _loadReport();
  }

  Widget _buildSummaryMetric(String label, int value, {Color? color}) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          children: [
            Text(
              '$value',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color ?? theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _renderBreakdownTable(
    Map<String, HtsCategoryMetrics> metrics,
    List<String> categories,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 16,
            horizontalMargin: 8,
            columns: const [
              DataColumn(
                  label: Text('Category',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Sex',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Tests',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Clients',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Tested Pos',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Prev Pos',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Newly Pos',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Tested Neg',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Linked Care',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(
                  label: Text('Linked Prev',
                      style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            rows: [
              for (final cat in categories)
                for (final sex in ['Male', 'Female']) ...[
                  DataRow(cells: [
                    DataCell(Text(sex == 'Male' ? cat : '',
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Text(sex)),
                    DataCell(Text('${metrics['${cat}_$sex']?.hivTests ?? 0}')),
                    DataCell(
                        Text('${metrics['${cat}_$sex']?.clientsTested ?? 0}')),
                    DataCell(
                        Text('${metrics['${cat}_$sex']?.testedPositive ?? 0}')),
                    DataCell(Text(
                        '${metrics['${cat}_$sex']?.previouslyPositive ?? 0}')),
                    DataCell(
                        Text('${metrics['${cat}_$sex']?.newlyPositive ?? 0}')),
                    DataCell(
                        Text('${metrics['${cat}_$sex']?.testedNegative ?? 0}')),
                    DataCell(
                        Text('${metrics['${cat}_$sex']?.linkedHivCare ?? 0}')),
                    DataCell(Text(
                        '${metrics['${cat}_$sex']?.linkedPrevention ?? 0}')),
                  ]),
                ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final rep = _report;
    if (rep == null) {
      return const Center(child: Text('No report generated'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly HTC Returns',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'NASCP HTC monthly return  •  Period: $_selectedMonth/$_selectedYear',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            FilledButton.tonalIcon(
              onPressed: _selectReportingMonth,
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: const Text('Reporting month'),
            ),
            FilledButton.tonalIcon(
              onPressed: _showPrintModal,
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Print Returns'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Overall Totals Grid
        Row(
          children: [
            Expanded(child: _buildSummaryMetric('Total Tests', rep.totalTests)),
            Expanded(
                child: _buildSummaryMetric(
                    'Clients Tested', rep.totalClientsTested)),
            Expanded(
                child: _buildSummaryMetric(
                    'Newly Positive', rep.totalNewlyPositive,
                    color: Colors.red.shade800)),
          ],
        ),
        Row(
          children: [
            Expanded(
                child: _buildSummaryMetric('Total Negative', rep.totalNegative,
                    color: Colors.green.shade800)),
            Expanded(
                child:
                    _buildSummaryMetric('Linked to Care', rep.totalLinkedCare)),
            Expanded(
                child: _buildSummaryMetric(
                    'Linked Prev', rep.totalLinkedPrevention)),
          ],
        ),
        const SizedBox(height: 14),

        // Dimension Selector Tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('1. Age & Sex'),
                selected: _breakdownTab == 0,
                onSelected: (_) => setState(() => _breakdownTab = 0),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('2. Populations'),
                selected: _breakdownTab == 1,
                onSelected: (_) => setState(() => _breakdownTab = 1),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('3. Testing Points'),
                selected: _breakdownTab == 2,
                onSelected: (_) => setState(() => _breakdownTab = 2),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('4. Entry Points'),
                selected: _breakdownTab == 3,
                onSelected: (_) => setState(() => _breakdownTab = 3),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('5. Organisations'),
                selected: _breakdownTab == 4,
                onSelected: (_) => setState(() => _breakdownTab = 4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_breakdownTab == 0)
          _renderBreakdownTable(rep.ageSexMetrics, HtsSummaryCompiler.ageGroups)
        else if (_breakdownTab == 1)
          _renderBreakdownTable(
              rep.populationMetrics, HtsSummaryCompiler.populations)
        else if (_breakdownTab == 2)
          _renderBreakdownTable(
              rep.testingPointMetrics, HtsSummaryCompiler.testingPoints)
        else if (_breakdownTab == 3)
          _renderBreakdownTable(
              rep.entryPointMetrics, HtsSummaryCompiler.entryPoints)
        else
          _renderBreakdownTable(
              rep.organisationMetrics, HtsSummaryCompiler.organisations),
      ],
    );
  }
}
