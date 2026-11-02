import 'package:flutter/material.dart';
import '../../terminology/icd_dictionary.dart';

/// Single-select searchable ICD-10 & ICD-11 clinical condition picker.
///
/// Follows Ghana Health Service consulting room diagnostic standards,
/// displaying dual ICD-10 and ICD-11 codes alongside verified clinical descriptions.
class HealthOsIcdSearchPicker extends StatelessWidget {
  final IcdCodeEntry? selected;
  final ValueChanged<IcdCodeEntry> onSelected;
  final String label;
  final String? customValue;
  final ValueChanged<String>? onCustomSelected;
  final String? helperText;

  const HealthOsIcdSearchPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.label,
    this.customValue,
    this.onCustomSelected,
    this.helperText,
  });

  static Future<dynamic> showSearchSheet(
    BuildContext context, {
    String? selectedIcd10,
    String? initialQuery,
  }) async {
    return showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _IcdSearchPickerSheet(
        selectedIcd10: selectedIcd10,
        initialQuery: initialQuery ?? '',
      ),
    );
  }

  Future<void> _openSearchSheet(BuildContext context) async {
    final result = await showSearchSheet(
      context,
      selectedIcd10: selected?.icd10,
      initialQuery: customValue ?? '',
    );

    if (result != null && context.mounted) {
      if (result is IcdCodeEntry) {
        onSelected(result);
      } else if (result is String && onCustomSelected != null) {
        onCustomSelected!(result);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSelection = selected != null || (customValue != null && customValue!.isNotEmpty);

    String displayTitle;
    String displaySubtitle;
    if (selected != null) {
      displayTitle = selected!.label;
      displaySubtitle = 'ICD-10: ${selected!.icd10}  |  ICD-11: ${selected!.icd11}';
    } else if (customValue != null && customValue!.isNotEmpty) {
      displayTitle = customValue!;
      displaySubtitle = 'Custom Clinical Diagnosis (Non-catalogued)';
    } else {
      displayTitle = 'Tap to search full ICD-10 / ICD-11 catalog';
      displaySubtitle = 'Search by disease name, symptom, or code (e.g. B54, Malaria)';
    }

    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: () => _openSearchSheet(context),
        borderRadius: BorderRadius.circular(8),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            helperText: helperText,
            prefixIcon: const Icon(Icons.search_outlined, size: 22),
            suffixIcon: hasSelection
                ? const Icon(Icons.arrow_drop_down, size: 24)
                : const Icon(Icons.arrow_forward_ios, size: 16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                displayTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: hasSelection ? FontWeight.w700 : FontWeight.w500,
                  color: hasSelection ? theme.textTheme.bodyLarge?.color : theme.hintColor,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (hasSelection) ...[
                const SizedBox(height: 3),
                Text(
                  displaySubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IcdSearchPickerSheet extends StatefulWidget {
  final String? selectedIcd10;
  final String initialQuery;

  const _IcdSearchPickerSheet({
    this.selectedIcd10,
    this.initialQuery = '',
  });

  @override
  State<_IcdSearchPickerSheet> createState() => _IcdSearchPickerSheetState();
}

class _IcdSearchPickerSheetState extends State<_IcdSearchPickerSheet> {
  late String _query;
  String _categoryFilter = 'all';

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = HealthOsIcdDictionary.search(
      _query,
      category: _categoryFilter == 'all' ? null : _categoryFilter,
      limit: 60,
    );

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.medical_information, size: 24),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Search Clinical Diagnosis (ICD-10 / 11)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                autofocus: true,
                onChanged: (val) => setState(() => _query = val),
                decoration: InputDecoration(
                  hintText: 'Search condition name, code or synonym (e.g. Malaria, B54, URTI)...',
                  prefixIcon: const Icon(Icons.search, size: 22),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _query = ''),
                        )
                      : null,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  _filterChip('all', 'All Categories'),
                  _filterChip('general', 'General'),
                  _filterChip('infectious', 'Infectious'),
                  _filterChip('chronic_ncd', 'Chronic NCD'),
                  _filterChip('pregnancy', 'Maternal / ANC'),
                  _filterChip('pediatric', 'Pediatric'),
                  _filterChip('trauma_emergency', 'Trauma'),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_off, size: 48, color: Colors.grey),
                            const SizedBox(height: 12),
                            Text(
                              'No standard ICD matches found for "$_query"',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            if (_query.trim().isNotEmpty) ...[
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.add, size: 18),
                                label: Text('Use "$_query" as custom diagnosis'),
                                onPressed: () => Navigator.pop(context, _query.trim()),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: results.length + (_query.trim().isNotEmpty ? 1 : 0),
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        if (index == results.length) {
                          return ListTile(
                            leading: const Icon(Icons.edit_note, color: Colors.blueGrey),
                            title: Text('Use custom: "$_query"'),
                            subtitle: const Text('Record unlisted or provisional clinical diagnosis'),
                            onTap: () => Navigator.pop(context, _query.trim()),
                          );
                        }

                        final entry = results[index];
                        final isSelected = widget.selectedIcd10 == entry.icd10;

                        return ListTile(
                          selected: isSelected,
                          selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: entry.isReportable
                                ? const Color(0xFFFEF3C7)
                                : theme.colorScheme.surfaceContainerHighest,
                            child: Icon(
                              entry.isReportable ? Icons.warning_amber_rounded : Icons.label_outline,
                              size: 16,
                              color: entry.isReportable ? const Color(0xFFD97706) : theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            entry.label,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'ICD-10: ${entry.icd10}  •  ICD-11: ${entry.icd11}${entry.gdrg != null ? "  •  GDRG: ${entry.gdrg}" : ""}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
                          onTap: () => Navigator.pop(context, entry),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String categoryId, String label) {
    final isSelected = _categoryFilter == categoryId;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: isSelected,
        onSelected: (_) => setState(() => _categoryFilter = categoryId),
      ),
    );
  }
}

