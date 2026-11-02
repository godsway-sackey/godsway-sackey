import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../domain/standard_commodity_catalog.dart';

/// Full-screen inventory setup. This deliberately is not a modal: it has a
/// long, reviewable checklist and a consequential write action.
class SeedCommoditiesScreen extends StatefulWidget {
  const SeedCommoditiesScreen({super.key});

  static Future<int?> open(BuildContext context) {
    return Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => const SeedCommoditiesScreen(),
    ));
  }

  @override
  State<SeedCommoditiesScreen> createState() => _SeedCommoditiesScreenState();
}

class _SeedCommoditiesScreenState extends State<SeedCommoditiesScreen> {
  final Set<String> _selectedGroupIds = {
    for (final g in StandardCommodityCatalog.groups) g.id,
  };
  bool _includeBatches = true;
  bool _submitting = false;

  void _toggleSelectAll() {
    setState(() {
      if (_selectedGroupIds.length == StandardCommodityCatalog.groups.length) {
        _selectedGroupIds.clear();
      } else {
        _selectedGroupIds.addAll(
          StandardCommodityCatalog.groups.map((g) => g.id),
        );
      }
    });
  }

  Future<void> _seed() async {
    if (_selectedGroupIds.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final count =
          await HealthCentreLocalStore.instance.inventory.seedCommodityGroups(
        groupIds: _selectedGroupIds,
        includeBatches: _includeBatches,
      );
      if (mounted) {
        Navigator.of(context).pop(count);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to seed commodities: $e'),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final allSelected =
        _selectedGroupIds.length == StandardCommodityCatalog.groups.length;
    final totalSelectedItems = StandardCommodityCatalog.groups
        .where((g) => _selectedGroupIds.contains(g.id))
        .fold<int>(0, (sum, g) => sum + g.items.length);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seed Standard Commodities'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed:
              _submitting ? null : () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(GSSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: brand.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.inventory_2_outlined,
                            color: brand.primary),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Seed Standard Commodities',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Pre-load verified Ghana Health Service standard essential medicines, family planning commodities, vaccines, diagnostics, and clinical consumables into facility inventory so reporting registers and store balance ledgers match official requirements.',
                    style: TextStyle(fontSize: 13, color: brand.muted),
                  ),
                  const SizedBox(height: GSSpacing.md),

                  // Select all / clear row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: _toggleSelectAll,
                        icon: Icon(
                          allSelected
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          size: 20,
                        ),
                        label: Text(
                          allSelected
                              ? 'Deselect All'
                              : 'Select All ${StandardCommodityCatalog.groups.length} Groups',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '$totalSelectedItems standard items selected',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: brand.primary,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),

                  // Group checklist
                  ...StandardCommodityCatalog.groups.map((group) {
                    final isChecked = _selectedGroupIds.contains(group.id);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isChecked
                              ? brand.primary.withValues(alpha: 0.5)
                              : brand.border,
                        ),
                        color: isChecked
                            ? brand.primary.withValues(alpha: 0.04)
                            : Colors.transparent,
                      ),
                      child: Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          leading: Checkbox(
                            value: isChecked,
                            onChanged: (val) {
                              setState(() {
                                if (val == true) {
                                  _selectedGroupIds.add(group.id);
                                } else {
                                  _selectedGroupIds.remove(group.id);
                                }
                              });
                            },
                          ),
                          title: Text(
                            group.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${group.items.length} items • ${group.description}',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: group.items.map((item) {
                                  return Chip(
                                    label: Text(
                                      '${item.name} (${item.unit})',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: GSSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Include Initial Stock Batches',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Seed ready-to-dispense stock batches with valid expiries (2028-2029) and standard packaging so items are immediately operational.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _includeBatches,
                    onChanged: (val) => setState(() => _includeBatches = val),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(GSSpacing.md),
        child: Row(children: [
          Expanded(
              child: OutlinedButton(
            onPressed:
                _submitting ? null : () => Navigator.of(context).maybePop(),
            child: const Text('Cancel'),
          )),
          const SizedBox(width: GSSpacing.sm),
          Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed:
                    _submitting || _selectedGroupIds.isEmpty ? null : _seed,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_done),
                label: Text(
                  _submitting
                      ? 'Seeding...'
                      : 'Seed $totalSelectedItems Selected Items',
                ),
              )),
        ]),
      ),
    );
  }
}
