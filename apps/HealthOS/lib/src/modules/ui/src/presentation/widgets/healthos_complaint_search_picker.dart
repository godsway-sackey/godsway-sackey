import 'package:flutter/material.dart';

/// Clean, searchable presenting complaints selector.
///
/// Supports both single-select (primary chief complaint) and multi-select modes.
/// Follows standard Ghana Health Service consulting room triage conventions.
class HealthOsComplaintSearchPicker extends StatelessWidget {
  final List<String> selectedComplaints;
  final ValueChanged<List<String>> onChanged;
  final String label;
  final bool singleSelect;

  const HealthOsComplaintSearchPicker({
    super.key,
    required this.selectedComplaints,
    required this.onChanged,
    this.label = 'Presenting Complaints & Symptoms *',
    this.singleSelect = false,
  });

  static const List<String> standardComplaints = [
    'Fever and chills',
    'Headache and generalized body pains',
    'Cough and chest tightness',
    'Diarrhoea and watery stools',
    'Vomiting and nausea',
    'Abdominal pain / cramps',
    'Skin rash and itching',
    'Physical injury / minor wound / cut',
    'Joint and muscular pains',
    'Difficulty breathing / wheezing',
    'Burning urination / dysuria',
    'Loss of appetite / weakness / malaise',
    'Dizziness / lightheadedness',
    'Ear discharge / earache',
    'Eye redness / itching / discharge',
    'Sore throat / painful swallowing',
    'Vaginal discharge / lower abdominal pain',
  ];

  Future<void> _openSheet(BuildContext context) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _ComplaintSearchSheet(
        initialSelected: List<String>.from(selectedComplaints),
        singleSelect: singleSelect,
      ),
    );

    if (result != null) {
      onChanged(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSelection = selectedComplaints.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: () => _openSheet(context),
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                prefixIcon: const Icon(Icons.record_voice_over_outlined, size: 24),
                suffixIcon: singleSelect && hasSelection
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            tooltip: 'Clear chief complaint',
                            onPressed: () => onChanged([]),
                          ),
                          const Icon(Icons.arrow_drop_down, size: 24),
                          const SizedBox(width: 8),
                        ],
                      )
                    : const Icon(Icons.search, size: 24),
              ),
              child: Text(
                hasSelection
                    ? (singleSelect
                        ? selectedComplaints.first
                        : '${selectedComplaints.length} complaint${selectedComplaints.length == 1 ? "" : "s"} selected (tap to modify)')
                    : (singleSelect
                        ? 'Search & select primary chief complaint'
                        : 'Search & select presenting complaints / symptoms'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w400,
                  color: hasSelection ? theme.textTheme.bodyLarge?.color : theme.hintColor,
                ),
              ),
            ),
          ),
        ),
        if (hasSelection && !singleSelect) ...[
          const SizedBox(height: 8),
          Column(
            children: selectedComplaints.map((c) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 20, color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        c,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        final updated = List<String>.from(selectedComplaints)..remove(c);
                        onChanged(updated);
                      },
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

class _ComplaintSearchSheet extends StatefulWidget {
  final List<String> initialSelected;
  final bool singleSelect;

  const _ComplaintSearchSheet({
    required this.initialSelected,
    this.singleSelect = false,
  });

  @override
  State<_ComplaintSearchSheet> createState() => _ComplaintSearchSheetState();
}

class _ComplaintSearchSheetState extends State<_ComplaintSearchSheet> {
  late Set<String> _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();

    final matches = HealthOsComplaintSearchPicker.standardComplaints.where((c) {
      if (q.isEmpty) return true;
      return c.toLowerCase().contains(q);
    }).toList();

    final isCustomQueryNew = q.isNotEmpty &&
        !matches.any((m) => m.toLowerCase() == q) &&
        !_selected.any((s) => s.toLowerCase() == q);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.sick_outlined, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.singleSelect
                          ? 'Select Primary Chief Complaint'
                          : 'Select Presenting Complaints',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                  hintText: 'Search symptoms (e.g. fever, headache, cough)...',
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
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  if (isCustomQueryNew)
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline, color: Colors.blue),
                      title: Text('Use custom complaint: "$_query"'),
                      onTap: () {
                        if (widget.singleSelect) {
                          Navigator.pop(context, [_query.trim()]);
                        } else {
                          setState(() {
                            _selected.add(_query.trim());
                            _query = '';
                          });
                        }
                      },
                    ),
                  ...matches.map((item) {
                    final isChecked = _selected.contains(item);
                    if (widget.singleSelect) {
                      return ListTile(
                        leading: Icon(
                          isChecked ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                          color: isChecked ? theme.colorScheme.primary : Colors.grey,
                        ),
                        title: Text(
                          item,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isChecked ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                        onTap: () => Navigator.pop(context, [item]),
                      );
                    }
                    return CheckboxListTile(
                      value: isChecked,
                      title: Text(
                        item,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      secondary: Icon(
                        isChecked ? Icons.check_circle : Icons.circle_outlined,
                        size: 20,
                        color: isChecked ? theme.colorScheme.primary : Colors.grey,
                      ),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selected.add(item);
                          } else {
                            _selected.remove(item);
                          }
                        });
                      },
                    );
                  }),
                  ..._selected
                      .where((s) => !HealthOsComplaintSearchPicker.standardComplaints.contains(s))
                      .map((custom) {
                    if (widget.singleSelect) {
                      return ListTile(
                        leading: Icon(Icons.radio_button_checked, color: theme.colorScheme.primary),
                        title: Text(custom, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        onTap: () => Navigator.pop(context, [custom]),
                      );
                    }
                    return CheckboxListTile(
                      value: true,
                      title: Text(
                        custom,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      secondary: const Icon(Icons.edit_note, size: 20, color: Colors.blueGrey),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == false) {
                            _selected.remove(custom);
                          }
                        });
                      },
                    );
                  }),
                ],
              ),
            ),
            if (!widget.singleSelect)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, _selected.toList()),
                    icon: const Icon(Icons.check, size: 20),
                    label: Text(
                      'Done (${_selected.length} selected)',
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
}
