import 'package:flutter/material.dart';
import '../../terminology/formulary_dictionary.dart';

/// Searchable formulary medicine picker mimicking the patient selector
/// with checkboxes for selecting multiple medications at once without modal dialog forms.
class HealthOsMedicineSearchPicker extends StatelessWidget {
  final ValueChanged<List<FormularyMedicineEntry>> onMedicinesSelected;
  final String? level;
  final String label;

  const HealthOsMedicineSearchPicker({
    super.key,
    required this.onMedicinesSelected,
    this.level = 'A',
    this.label = 'Add Prescribed Medicines (Formulary)',
  });

  Future<void> _openSearchSheet(BuildContext context) async {
    final results = await showModalBottomSheet<List<FormularyMedicineEntry>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _MedicineSearchSheet(level: level),
    );

    if (results != null && results.isNotEmpty) {
      onMedicinesSelected(results);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _openSearchSheet(context),
        icon: const Icon(Icons.add_shopping_cart_outlined, size: 20),
        label: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
    );
  }
}

class _MedicineSearchSheet extends StatefulWidget {
  final String? level;

  const _MedicineSearchSheet({this.level});

  @override
  State<_MedicineSearchSheet> createState() => _MedicineSearchSheetState();
}

class _MedicineSearchSheetState extends State<_MedicineSearchSheet> {
  final Set<String> _selectedCodes = {};
  final Map<String, FormularyMedicineEntry> _selectedEntries = {};
  String _query = '';
  String _categoryFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allMatches = HealthOsFormulary.search(_query, level: widget.level);
    final filtered = allMatches.where((m) {
      if (_categoryFilter == 'all') return true;
      return m.category.toLowerCase().contains(_categoryFilter.toLowerCase());
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.medication, size: 24),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Select Prescribed Medicines',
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
                  hintText: 'Search medicine name, category or form (e.g. Paracetamol, AL)...',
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _categoryChip('all', 'All Medicines'),
                  _categoryChip('antimalarial', 'Antimalarials'),
                  _categoryChip('analgesic', 'Analgesics / Antipyretics'),
                  _categoryChip('antibacterial', 'Antibiotics'),
                  _categoryChip('rehydration', 'Rehydration / Fluids'),
                  _categoryChip('micronutrient', 'Nutrition / Zinc'),
                  _categoryChip('antihistamine', 'Antihistamines'),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  if (_query.trim().isNotEmpty &&
                      !filtered.any((m) => m.name.toLowerCase() == _query.trim().toLowerCase()))
                    ListTile(
                      leading: const Icon(Icons.add_box_outlined, color: Colors.blue),
                      title: Text('Add custom medicine: "${_query.trim()}"'),
                      subtitle: const Text('Prescribe non-formulary formulation'),
                      onTap: () {
                        final custom = FormularyMedicineEntry(
                          code: 'MED-CUST-${DateTime.now().millisecondsSinceEpoch % 10000}',
                          name: _query.trim(),
                          category: 'Custom Prescription',
                          form: 'Unit',
                          defaultDosage: 'As directed by clinician',
                          defaultDurationDays: 3,
                          defaultQuantity: 1,
                        );
                        setState(() {
                          _selectedCodes.add(custom.code);
                          _selectedEntries[custom.code] = custom;
                          _query = '';
                        });
                      },
                    ),
                  ...filtered.map((item) {
                    final isChecked = _selectedCodes.contains(item.code);
                    return CheckboxListTile(
                      value: isChecked,
                      title: Text(
                        item.name,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${item.category} • ${item.defaultDosage} • Qty: ${item.defaultQuantity}',
                        style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                      ),
                      secondary: CircleAvatar(
                        radius: 14,
                        backgroundColor: isChecked
                            ? theme.colorScheme.primaryContainer
                            : theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.medication_liquid,
                          size: 16,
                          color: isChecked ? theme.colorScheme.primary : Colors.grey,
                        ),
                      ),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedCodes.add(item.code);
                            _selectedEntries[item.code] = item;
                          } else {
                            _selectedCodes.remove(item.code);
                            _selectedEntries.remove(item.code);
                          }
                        });
                      },
                    );
                  }),
                  ..._selectedEntries.values
                      .where((item) => !allMatches.any((m) => m.code == item.code))
                      .map((custom) {
                    return CheckboxListTile(
                      value: true,
                      title: Text(custom.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${custom.category} • ${custom.defaultDosage}'),
                      secondary: const Icon(Icons.edit_note, color: Colors.blueGrey),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == false) {
                            _selectedCodes.remove(custom.code);
                            _selectedEntries.remove(custom.code);
                          }
                        });
                      },
                    );
                  }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _selectedEntries.isEmpty
                      ? null
                      : () => Navigator.pop(context, _selectedEntries.values.toList()),
                  icon: const Icon(Icons.check, size: 20),
                  label: Text(
                    'Add Selected (${_selectedEntries.length}) Medicines',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryChip(String catId, String label) {
    final isSelected = _categoryFilter == catId;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: isSelected,
        onSelected: (_) => setState(() => _categoryFilter = catId),
      ),
    );
  }
}

