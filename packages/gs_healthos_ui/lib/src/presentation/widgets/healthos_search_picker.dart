import 'package:flutter/material.dart';

/// Shared, bounded offline-first search-and-select surface.
///
/// This is a patient *picker*, not a clinical data entry form. Patient-type
/// fields and permissions remain owned by each facility application.
class HealthOsSearchPicker<T> extends StatelessWidget {
  final List<T> items;
  final T? selected;
  final ValueChanged<T> onSelected;
  final String label;
  final String Function(T) idOf;
  final String Function(T) titleOf;
  final String Function(T) subtitleOf;
  final String Function(T) searchTextOf;
  final String emptyText;

  const HealthOsSearchPicker({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    required this.label,
    required this.idOf,
    required this.titleOf,
    required this.subtitleOf,
    required this.searchTextOf,
    this.emptyText = 'No matching registered patient',
  });

  Future<void> _open(BuildContext context) async {
    final result = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SearchPickerSheet<T>(
        items: items,
        idOf: idOf,
        titleOf: titleOf,
        subtitleOf: subtitleOf,
        searchTextOf: searchTextOf,
        emptyText: emptyText,
        selectedId: selected == null ? null : idOf(selected as T),
      ),
    );
    if (result != null && context.mounted) onSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = selected == null
        ? 'Search by name, folder, phone, community, or NHIS number'
        : '${titleOf(selected as T)} • ${subtitleOf(selected as T)}';
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: () => _open(context),
        borderRadius: BorderRadius.circular(8),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.person_search, size: 20),
            suffixIcon: const Icon(Icons.search),
          ),
          child: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

class _SearchPickerSheet<T> extends StatefulWidget {
  final List<T> items;
  final String Function(T) idOf;
  final String Function(T) titleOf;
  final String Function(T) subtitleOf;
  final String Function(T) searchTextOf;
  final String emptyText;
  final String? selectedId;

  const _SearchPickerSheet({
    required this.items,
    required this.idOf,
    required this.titleOf,
    required this.subtitleOf,
    required this.searchTextOf,
    required this.emptyText,
    required this.selectedId,
  });

  @override
  State<_SearchPickerSheet<T>> createState() => _SearchPickerSheetState<T>();
}

class _SearchPickerSheetState<T> extends State<_SearchPickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final qDigits = q.replaceAll(RegExp(r'\D'), '');
    final matches = widget.items.where((item) {
      if (q.isEmpty) return true;
      final search = widget.searchTextOf(item).toLowerCase();
      return search.contains(q) ||
          (qDigits.isNotEmpty &&
              search.replaceAll(RegExp(r'\D'), '').contains(qDigits));
    }).take(60).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  labelText: 'Search registered patients',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? Center(child: Text(widget.emptyText))
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final item = matches[index];
                        return ListTile(
                          leading: const Icon(Icons.person_outline),
                          selected: widget.selectedId == widget.idOf(item),
                          title: Text(widget.titleOf(item)),
                          subtitle: Text(widget.subtitleOf(item)),
                          onTap: () => Navigator.pop(context, item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
