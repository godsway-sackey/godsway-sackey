import 'package:flutter/material.dart';
import '../../domain/hts_models.dart';
import '../../data/hts_repository.dart';
import '../../print/hts_print_templates.dart';

class HtcRegisterView extends StatefulWidget {
  final HtsRepository repository;
  final String facilityId;
  final String facilityName;
  final VoidCallback onNewEncounter;

  const HtcRegisterView({
    super.key,
    required this.repository,
    required this.facilityId,
    required this.facilityName,
    required this.onNewEncounter,
  });

  @override
  State<HtcRegisterView> createState() => _HtcRegisterViewState();
}

class _HtcRegisterViewState extends State<HtcRegisterView> {
  List<HtsEpisode> _episodes = [];
  bool _loading = true;
  final TextEditingController _searchCtrl = TextEditingController();
  String _resultFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
  }

  @override
  void didUpdateWidget(covariant HtcRegisterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadEpisodes();
  }

  Future<void> _loadEpisodes() async {
    setState(() => _loading = true);
    final list = await widget.repository.getEpisodes(facilityId: widget.facilityId);
    if (mounted) {
      setState(() {
        _episodes = list;
        _loading = false;
      });
    }
  }

  List<HtsEpisode> get _filteredEpisodes {
    final query = _searchCtrl.text.trim().toLowerCase();
    return _episodes.where((e) {
      final r = e.registerRow;
      final matchesQuery = query.isEmpty ||
          r.clientName.toLowerCase().contains(query) ||
          r.registrationNumber.toLowerCase().contains(query) ||
          (r.phoneNumber?.toLowerCase().contains(query) ?? false) ||
          r.dateOfVisit.contains(query);

      final matchesResult = _resultFilter == 'ALL' ||
          (_resultFilter == 'POSITIVE' && r.finalTestResult.toLowerCase().contains('pos')) ||
          (_resultFilter == 'NEGATIVE' && r.finalTestResult.toLowerCase().contains('neg')) ||
          (_resultFilter == 'INDETERMINATE' && !r.finalTestResult.toLowerCase().contains('pos') && !r.finalTestResult.toLowerCase().contains('neg'));

      return matchesQuery && matchesResult;
    }).toList();
  }

  void _show28ColumnDetails(HtsEpisode episode) {
    final r = episode.registerRow;
    final theme = Theme.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ListView(
                controller: scrollCtrl,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HTC Register Record (28 Columns)',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'GHS NASCP Authorised Format (October 2025)',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const Divider(),
                  _buildColumnItem('1. Serial No', '${r.serialNo ?? 1}'),
                  _buildColumnItem('2. Date of Visit', r.dateOfVisit),
                  _buildColumnItem('3. Client Name', r.clientName),
                  _buildColumnItem('4. Phone Number', r.phoneNumber ?? 'None recorded'),
                  _buildColumnItem('5. Traceable Address', r.traceableAddress ?? 'None recorded'),
                  _buildColumnItem('6. Reg / Folder Number', r.registrationNumber),
                  _buildColumnItem('7. NHIS Number', r.nhisNumber ?? 'None'),
                  _buildColumnItem('8. ECOWAS Ghana Card', r.ecowasGhanaCardNumber ?? 'None'),
                  _buildColumnItem('9. Sex', r.sex),
                  _buildColumnItem('10. DOB / Age', r.dateOfBirthOrAge),
                  _buildColumnItem('11. Marital Status', r.maritalStatus),
                  _buildColumnItem('12. Entry Point', r.entryPoint),
                  _buildColumnItem('13. Service Location', r.serviceLocation),
                  _buildColumnItem('14. Testing Point', r.testingPoint),
                  _buildColumnItem('15. Testing Modality', r.testingModality),
                  _buildColumnItem('16. Client Type', r.clientType),
                  _buildColumnItem('17. Assay 1 (Standard Q)', r.assay1StandardQ, isHighlighted: true),
                  _buildColumnItem('18. Assay 2 (OraQuick)', r.assay2OraQuick ?? 'Not indicated / Not done'),
                  _buildColumnItem('19. Assay 3 (Abbott Bioline)', r.assay3AbbottBioline ?? 'Not indicated / Not done'),
                  _buildColumnItem('20. Final Test Result', r.finalTestResult, isResult: true),
                  _buildColumnItem('21. HIV Type', r.hivType ?? 'N/A'),
                  _buildColumnItem('22. Previously Tested Positive', r.previouslyTestedPositive ? 'Yes' : 'No'),
                  _buildColumnItem('23. Linked to HIV Care', r.linkedToHivCare ? 'Yes' : 'No'),
                  _buildColumnItem('24. Linked to Prevention', r.linkedToPrevention ? 'Yes' : 'No'),
                  _buildColumnItem('25. Prevention Type', r.preventionServiceType ?? 'None'),
                  _buildColumnItem('26. Comments / Remarks', r.comments ?? 'None'),
                  _buildColumnItem('27. Service Provider', r.serviceProviderName),
                  _buildColumnItem('28. Organisation', r.organisation),
                  const SizedBox(height: 20),
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildColumnItem(String label, String value, {bool isHighlighted = false, bool isResult = false}) {
    final theme = Theme.of(context);
    Color? textColor;
    if (isResult) {
      textColor = value.toLowerCase().contains('pos')
          ? Colors.red.shade900
          : (value.toLowerCase().contains('neg') ? Colors.green.shade900 : Colors.amber.shade900);
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: (isHighlighted || isResult) ? FontWeight.w700 : FontWeight.w500,
                color: textColor ?? theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPrintExportModal() {
    final rows = _filteredEpisodes.map((e) => e.registerRow).toList();
    final html = HtsPrintTemplates.formatHtcRegisterHtml(
      facilityName: widget.facilityName,
      rows: rows,
      period: 'October 2026',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('HTC Register Export & Print Layout'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Generated HTML export ready for thermal/A4 printing or GHS submission (${rows.length} rows):'),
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
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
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
                  const SnackBar(content: Text('HTC Register sent to print preview.')),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                  'HTC Register & Recent Activity',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'All 28 GHS columns preserved  •  ${_filteredEpisodes.length} entries',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: widget.onNewEncounter,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Encounter'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _showPrintExportModal,
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: const Text('Print / Export'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Search & Filter Bar
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Filter by client name, folder #, date...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),

        // Result Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('All Results'),
                selected: _resultFilter == 'ALL',
                onSelected: (_) => setState(() => _resultFilter = 'ALL'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Reactive / Positive'),
                selected: _resultFilter == 'POSITIVE',
                onSelected: (_) => setState(() => _resultFilter = 'POSITIVE'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Negative'),
                selected: _resultFilter == 'NEGATIVE',
                onSelected: (_) => setState(() => _resultFilter = 'NEGATIVE'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Indeterminate'),
                selected: _resultFilter == 'INDETERMINATE',
                onSelected: (_) => setState(() => _resultFilter = 'INDETERMINATE'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_filteredEpisodes.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Icon(Icons.inventory_outlined, size: 48, color: theme.colorScheme.outline),
                  const SizedBox(height: 12),
                  const Text('No HTC register records matching search'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: widget.onNewEncounter,
                    icon: const Icon(Icons.add),
                    label: const Text('Record New Encounter'),
                  ),
                ],
              ),
            ),
          )
        else
          ..._filteredEpisodes.map((ep) {
            final r = ep.registerRow;
            final isPos = r.finalTestResult.toLowerCase().contains('pos');
            final isNeg = r.finalTestResult.toLowerCase().contains('neg');

            Color badgeBg = isPos ? Colors.red.shade100 : (isNeg ? Colors.green.shade100 : Colors.amber.shade100);
            Color badgeText = isPos ? Colors.red.shade900 : (isNeg ? Colors.green.shade900 : Colors.amber.shade900);

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _show28ColumnDetails(ep),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            r.clientName,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              r.finalTestResult,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                color: badgeText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Date: ${r.dateOfVisit}  •  Folder: ${r.registrationNumber}  •  ${r.sex}, ${r.dateOfBirthOrAge} yrs',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const Divider(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Chip(
                            label: Text('A1: ${r.assay1StandardQ}', style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                          if (r.assay2OraQuick != null)
                            Chip(
                              label: Text('A2: ${r.assay2OraQuick}', style: const TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                            ),
                          if (r.assay3AbbottBioline != null)
                            Chip(
                              label: Text('A3: ${r.assay3AbbottBioline}', style: const TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                            ),
                          if (r.linkedToHivCare)
                            const Chip(
                              avatar: Icon(Icons.check, size: 14, color: Colors.green),
                              label: Text('Linked to Care', style: TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                            ),
                          if (r.linkedToPrevention)
                            const Chip(
                              avatar: Icon(Icons.shield_outlined, size: 14, color: Colors.blue),
                              label: Text('Linked to Prevention', style: TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Provider: ${r.serviceProviderName}',
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontStyle: FontStyle.italic),
                          ),
                          TextButton(
                            onPressed: () => _show28ColumnDetails(ep),
                            child: const Text('View 28 Columns →'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
