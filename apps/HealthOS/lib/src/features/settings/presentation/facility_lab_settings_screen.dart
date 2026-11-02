import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/responsive_action_group.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../domain/facility_lab.dart';

class FacilityLabSettingsScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const FacilityLabSettingsScreen({super.key, required this.onNavigate});

  @override
  State<FacilityLabSettingsScreen> createState() =>
      _FacilityLabSettingsScreenState();
}

class _FacilityLabSettingsScreenState extends State<FacilityLabSettingsScreen> {
  List<FacilityLabTest> _tests = [];
  bool _loading = true;
  String _selectedCategory = 'ALL';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await HealthCentreLocalStore.instance.getFacilityLabs();
    if (mounted) {
      setState(() {
        _tests = list;
        _loading = false;
      });
    }
  }

  Future<void> _openEditDialog([FacilityLabTest? existing]) async {
    final isNew = existing == null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final categoryCtrl =
        TextEditingController(text: existing?.category ?? 'Haematology');
    final specimenCtrl =
        TextEditingController(text: existing?.specimen ?? 'Capillary Blood');
    final internalChargeCtrl = TextEditingController(
      text: existing != null
          ? existing.internalChargeGhs.toStringAsFixed(2)
          : '15.00',
    );
    final nhisTariffCtrl = TextEditingController(
      text:
          existing != null ? existing.nhisTariffGhs.toStringAsFixed(2) : '0.00',
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? '');
    final normalRangeCtrl =
        TextEditingController(text: existing?.normalRange ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    bool isNhis = existing?.isNhisCovered ?? false;
    bool isActive = existing?.isActive ?? true;

    final result = await showDialog<FacilityLabTest>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final brand = Theme.of(context).extension<GSBrandExtension>() ??
                GSBrandExtension.godsway;

            return AlertDialog(
              title: Text(
                isNew
                    ? 'Add Facility Laboratory Test'
                    : 'Edit Lab: ${existing.name}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Test Name *',
                          hintText: 'e.g. Urine Pregnancy Test (hCG)',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      DropdownButtonFormField<String>(
                        initialValue: categoryCtrl.text,
                        decoration:
                            const InputDecoration(labelText: 'Category'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Haematology',
                            child: Text('Haematology'),
                          ),
                          DropdownMenuItem(
                            value: 'Chemical Pathology',
                            child: Text('Chemical Pathology'),
                          ),
                          DropdownMenuItem(
                            value: 'Parasitology',
                            child: Text('Parasitology'),
                          ),
                          DropdownMenuItem(
                            value: 'Serology & Immunology',
                            child: Text('Serology & Immunology'),
                          ),
                          DropdownMenuItem(
                            value: 'Urinalysis',
                            child: Text('Urinalysis'),
                          ),
                          DropdownMenuItem(
                            value: 'Point-of-Care',
                            child: Text('Point-of-Care'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => categoryCtrl.text = val);
                          }
                        },
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: specimenCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Specimen',
                          hintText: 'Capillary Blood, Urine, etc.',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: internalChargeCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Internal User Fee (GHS) *',
                          prefixText: 'GHS ',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Unit of Measure',
                          hintText: 'mmol/L, g/dL, etc.',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Covered by NHIS Tariff?'),
                        subtitle: Text(
                          isNhis
                              ? 'Eligible for NHIA claims reimbursement'
                              : 'Non-NHIS test (Facility cash user fee applies)',
                          style: TextStyle(fontSize: 12, color: brand.muted),
                        ),
                        value: isNhis,
                        onChanged: (val) {
                          setDialogState(() => isNhis = val);
                        },
                      ),
                      if (isNhis) ...[
                        TextField(
                          controller: nhisTariffCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Official NHIA Tariff (GHS)',
                            prefixText: 'GHS ',
                          ),
                        ),
                        const SizedBox(height: GSSpacing.sm),
                      ],
                      TextField(
                        controller: normalRangeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Normal Reference Range',
                          hintText: 'e.g. Negative, or 3.9 - 7.0 mmol/L',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Clinical & Operational Notes',
                          hintText:
                              'Reagent storage, batch notes, instructions',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Active Service'),
                        subtitle: const Text(
                          'Enable this test in routine clinical encounters',
                        ),
                        value: isActive,
                        onChanged: (val) {
                          setDialogState(() => isActive = val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    final internalCharge =
                        double.tryParse(internalChargeCtrl.text.trim()) ?? 0.0;
                    final nhisTariff = isNhis
                        ? (double.tryParse(nhisTariffCtrl.text.trim()) ?? 0.0)
                        : 0.0;

                    final updated = FacilityLabTest(
                      id: existing?.id ??
                          'lab-${DateTime.now().millisecondsSinceEpoch}',
                      name: name,
                      category: categoryCtrl.text.trim(),
                      specimen: specimenCtrl.text.trim(),
                      internalChargeGhs: internalCharge,
                      isNhisCovered: isNhis,
                      nhisTariffGhs: nhisTariff,
                      unit: unitCtrl.text.trim().isEmpty
                          ? null
                          : unitCtrl.text.trim(),
                      normalRange: normalRangeCtrl.text.trim().isEmpty
                          ? null
                          : normalRangeCtrl.text.trim(),
                      isActive: isActive,
                      notes: notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    );
                    Navigator.of(dialogCtx).pop(updated);
                  },
                  child: Text(isNew ? 'Add Test' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      await HealthCentreLocalStore.instance.saveFacilityLab(result);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${result.name}" successfully.')),
        );
      }
    }
  }

  Future<void> _resetToStandards() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Facility Lab Tests?'),
        content: const Text(
          'This will restore the standard Ghana Health Service primary care laboratory tests and recommended baseline internal charges.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset to Defaults'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HealthCentreLocalStore.instance.resetFacilityLabs();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Restored standard facility laboratory catalog.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final categories = [
      'ALL',
      ..._tests.map((t) => t.category).toSet().toList()..sort(),
    ];

    final filtered = _tests.where((t) {
      if (_selectedCategory != 'ALL' && t.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = t.name.toLowerCase().contains(q);
        final matchesCat = t.category.toLowerCase().contains(q);
        final matchesSpecimen = t.specimen.toLowerCase().contains(q);
        if (!matchesName && !matchesCat && !matchesSpecimen) return false;
      }
      return true;
    }).toList();

    final nhisCount = _tests.where((t) => t.isNhisCovered).length;
    final nonNhisCount = _tests.where((t) => !t.isNhisCovered).length;

    return ResponsiveScaffold(
      title: 'Facility Laboratory & Charges',
      activeWorkspace: HealthCentreWorkspace.settings,
      showBack: true,
      onBack: () => Navigator.of(context).pop(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                const GuardBanner(
                  title: 'FACILITY LABORATORY & INTERNAL CHARGES',
                  message:
                      'Manage laboratory tests performed at this health facility. Configure internal patient user fees (GHS) '
                      'and distinguish NHIS-reimbursed tariffs from internal cash charges for non-NHIS tests and uninsured clients.',
                  severity: GuardBannerSeverity.info,
                ),
                const SizedBox(height: GSSpacing.md),

                // Summary Row
                Wrap(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.sm,
                  children: [
                    _metricCard(
                      context,
                      'Total Tests',
                      '${_tests.length}',
                      brand.primary,
                      Icons.science,
                    ),
                    _metricCard(
                      context,
                      'NHIS Reimbursed',
                      '$nhisCount',
                      const Color(0xFF166534),
                      Icons.verified_outlined,
                    ),
                    _metricCard(
                      context,
                      'Non-NHIS User Fee',
                      '$nonNhisCount',
                      const Color(0xFFB45309),
                      Icons.payments_outlined,
                    ),
                    _metricCard(
                      context,
                      'Active Diagnostics',
                      '${_tests.where((t) => t.isActive).length}',
                      brand.accent,
                      Icons.check_circle_outline,
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),

                ResponsiveActionGroup(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.sm,
                  children: [
                    FilledButton.icon(
                      key: const Key('btn_add_facility_lab'),
                      onPressed: () => _openEditDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Custom Lab Test'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('btn_reset_facility_labs'),
                      onPressed: _resetToStandards,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Restore Standard Labs'),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),

                // Search & Filter
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText:
                        'Search lab test by name, category, or specimen...',
                  ),
                  onChanged: (val) {
                    setState(() => _searchQuery = val.trim());
                  },
                ),
                const SizedBox(height: GSSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: categories.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedCategory = cat);
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // Tests List
                Text(
                  'CONFIGURED FACILITY TESTS (${filtered.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.lg),
                    decoration: BoxDecoration(
                      color: brand.cardSolid,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: const Center(
                      child: Text('No matching facility lab tests found.'),
                    ),
                  )
                else
                  ...filtered.map((t) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        side: BorderSide(color: brand.border),
                      ),
                      color: brand.cardSolid,
                      child: Padding(
                        padding: const EdgeInsets.all(GSSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        t.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (!t.isActive)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade200,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            'INACTIVE',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${t.category} • Specimen: ${t.specimen}${t.unit != null ? " • Unit: ${t.unit}" : ""}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: brand.muted,
                                    ),
                                  ),
                                  if (t.normalRange != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Ref Range: ${t.normalRange}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: brand.primary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                  if (t.notes != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Notes: ${t.notes}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: brand.muted,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEFF6FF),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          border: Border.all(
                                            color: const Color(0xFFBFDBFE),
                                          ),
                                        ),
                                        child: Text(
                                          'Internal Fee: GHS ${t.internalChargeGhs.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                        ),
                                      ),
                                      if (t.isNhisCovered)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            border: Border.all(
                                              color: const Color(0xFFBBF7D0),
                                            ),
                                          ),
                                          child: Text(
                                            'NHIS Tariff: GHS ${t.nhisTariffGhs.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF166534),
                                            ),
                                          ),
                                        )
                                      else
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFEF3C7),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            border: Border.all(
                                              color: const Color(0xFFFDE68A),
                                            ),
                                          ),
                                          child: const Text(
                                            'Non-NHIS (Cash IGF)',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit Details & Charges',
                              onPressed: () => _openEditDialog(t),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Container(
      width: 155,
      padding: const EdgeInsets.all(GSSpacing.sm),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: brand.muted),
              ),
              Icon(icon, size: 16, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
