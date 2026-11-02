import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../domain/facility_fp_pricing.dart';

class FacilityFpPricingSettingsScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const FacilityFpPricingSettingsScreen({super.key, required this.onNavigate});

  @override
  State<FacilityFpPricingSettingsScreen> createState() =>
      _FacilityFpPricingSettingsScreenState();
}

class _FacilityFpPricingSettingsScreenState
    extends State<FacilityFpPricingSettingsScreen> {
  List<FacilityFpPricing> _items = [];
  bool _loading = true;
  String _selectedCategory = 'ALL';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await HealthCentreLocalStore.instance.getFacilityFpPricing();
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  Future<void> _openEditDialog(FacilityFpPricing item) async {
    final unitPriceCtrl = TextEditingController(
      text: item.unitPriceGhs.toStringAsFixed(2),
    );
    final retainedCtrl = TextEditingController(
      text: item.retainedPercentage.toStringAsFixed(1),
    );
    final unitOfIssueCtrl = TextEditingController(text: item.unitOfIssue);
    final notesCtrl = TextEditingController(text: item.notes ?? '');
    bool isActive = item.isActive;
    bool isMohSubsidized = item.isMohSubsidized;

    final result = await showDialog<FacilityFpPricing>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Edit Tariff: ${item.commodityName}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Brand: ${item.brandName} • Category: ${item.category}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      const SizedBox(height: GSSpacing.md),
                      TextField(
                        controller: unitPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Unit Price (GHS) *',
                          hintText: 'e.g. 0.50 or 2.00',
                          prefixText: 'GH₵ ',
                          helperText: 'GHS Form B Col 10 (Unit Price in Cedis)',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: unitOfIssueCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Unit of Issue *',
                          hintText: 'e.g. 3 pieces, dose, cycle, piece',
                          helperText: 'Statutory unit denominator',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: retainedCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Retained Percentage (%) *',
                          hintText: 'e.g. 50.0',
                          suffixText: '%',
                          helperText:
                              'GHS Form B Col 12 (SDHS 50% retained factor)',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('MOH / GHS Subsidized'),
                        subtitle: const Text(
                          'Public health subsidy pricing regime',
                        ),
                        value: isMohSubsidized,
                        onChanged: (val) =>
                            setDialogState(() => isMohSubsidized = val),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Active Service Tariff'),
                        subtitle: const Text(
                          'Available for client billing and Form B calculations',
                        ),
                        value: isActive,
                        onChanged: (val) =>
                            setDialogState(() => isActive = val),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Clinical / Tariff Notes',
                          hintText:
                              'Optional remarks on billing or procurement.',
                        ),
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
                    final price = double.tryParse(unitPriceCtrl.text.trim()) ??
                        item.unitPriceGhs;
                    final retained =
                        double.tryParse(retainedCtrl.text.trim()) ??
                            item.retainedPercentage;
                    final unit = unitOfIssueCtrl.text.trim().isEmpty
                        ? item.unitOfIssue
                        : unitOfIssueCtrl.text.trim();

                    final updated = item.copyWith(
                      unitPriceGhs: price,
                      retainedPercentage: retained,
                      unitOfIssue: unit,
                      isMohSubsidized: isMohSubsidized,
                      isActive: isActive,
                      notes: notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    );
                    Navigator.of(dialogCtx).pop(updated);
                  },
                  child: const Text('Save Tariff'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() => _loading = true);
      await HealthCentreLocalStore.instance.saveFacilityFpPricing(result);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Updated tariff for ${result.commodityName}: GH₵ ${result.unitPriceGhs.toStringAsFixed(2)} / ${result.unitOfIssue}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _resetToGhsDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset FP Tariffs to GHS Defaults?'),
        content: const Text(
          'This will restore all 19 standard Ghana Health Service Family Planning Form B commodity unit prices and 50% SDHS retained percentages.\n\nCustom overrides will be overwritten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset Defaults'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _loading = true);
      await HealthCentreLocalStore.instance.resetFacilityFpPricing();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Reset FP tariffs to standard GHS Form B price list.',
            ),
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
      'Barrier',
      'Oral',
      'Injectable',
      'Implant',
      'IUD',
      'Natural',
      'Permanent',
    ];

    final filtered = _items.where((i) {
      if (_selectedCategory != 'ALL' && i.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = i.commodityName.toLowerCase().contains(q);
        final matchBrand = i.brandName.toLowerCase().contains(q);
        final matchCat = i.category.toLowerCase().contains(q);
        return matchName || matchBrand || matchCat;
      }
      return true;
    }).toList();

    return ResponsiveScaffold(
      title: 'Family Planning Tariffs & Pricing',
      activeWorkspace: HealthCentreWorkspace.settings,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () => Navigator.of(context).pop(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                const GuardBanner(
                  title: 'GHS Statutory Family Planning Tariffs (Form B)',
                  message:
                      'Ghana Health Service Family Planning commodities carry statutory public-health tariffs and Sub-District Health Services (SDHS) revenue-retained percentages (standard 50%). These unit prices directly populate Column 10 (Unit Price) and calculate Column 11 (Cedis Collected) and Column 12 (Cedis Retained) on GHS Form B returns.',
                  severity: GuardBannerSeverity.info,
                ),
                const SizedBox(height: GSSpacing.md),

                // Search and related action stack on compact devices.
                LayoutBuilder(
                  builder: (context, constraints) {
                    final searchField = TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: 'Search FP commodity or brand...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            brand.cardRadius,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.trim()),
                    );
                    final resetButton = OutlinedButton.icon(
                      onPressed: _resetToGhsDefaults,
                      icon: const Icon(Icons.restore),
                      label: const Text('Reset GHS Defaults'),
                    );

                    if (constraints.maxWidth < 600) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          searchField,
                          const SizedBox(height: GSSpacing.sm),
                          resetButton,
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: GSSpacing.sm),
                        resetButton,
                      ],
                    );
                  },
                ),
                const SizedBox(height: GSSpacing.sm),

                // Categories horizontal scroll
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
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                Text(
                  '${filtered.length} FP Commodities Configured',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: brand.muted,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),

                ...filtered.map((item) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: brand.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _categoryIcon(item.category),
                              color: brand.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.commodityName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    if (item.isMohSubsidized)
                                      Container(
                                        margin: const EdgeInsets.only(left: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade100,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'MOH Subsidized',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green.shade900,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Brand: ${item.brandName} • Category: ${item.category}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: brand.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      'Unit Price: GH₵ ${item.unitPriceGhs.toStringAsFixed(2)} / ${item.unitOfIssue}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: brand.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Retained: ${item.retainedPercentage.toStringAsFixed(0)}% (SDHS)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: brand.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: 'Edit Tariff',
                            onPressed: () => _openEditDialog(item),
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

  IconData _categoryIcon(String category) => switch (category.toLowerCase()) {
        'barrier' => Icons.shield_outlined,
        'oral' => Icons.medication_outlined,
        'injectable' => Icons.vaccines_outlined,
        'implant' => Icons.linear_scale,
        'iud' => Icons.device_hub,
        'natural' => Icons.eco_outlined,
        'permanent' => Icons.local_hospital_outlined,
        _ => Icons.family_restroom_outlined,
      };
}
