import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import 'register_entries_page.dart';
import 'register_entry_form_page.dart';

/// Separate register browsing and data-entry screen; no schema editing here.
class AvailableRegistersPage extends StatefulWidget {
  const AvailableRegistersPage({super.key, required this.store, this.initialProgramFilter});
  final EmrStore store;
  final String? initialProgramFilter;
  @override
  State<AvailableRegistersPage> createState() => _AvailableRegistersPageState();
}

class _AvailableRegistersPageState extends State<AvailableRegistersPage> {
  late String _program = widget.initialProgramFilter ?? 'all';
  String _linkage = 'all';

  void _viewEntries(RegisterDef r) => Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => RegisterEntriesPage(store: widget.store, register: r),
  ));

  void _enterData(RegisterDef r) => Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => RegisterEntryFormPage(store: widget.store, register: r),
  ));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final all = widget.store.registers;
      final programs = <String>['all', ...{for (final r in all) r.programTag}];
      programs.sort((a, b) => a == 'all' ? -1 : b == 'all' ? 1 : a.compareTo(b));
      final selected = programs.contains(_program) ? _program : 'all';
      final filtered = all.where((r) =>
        (selected == 'all' || r.programTag == selected) &&
        (_linkage == 'all' || (_linkage == 'patient' ? r.patientLinked : !r.patientLinked))).toList();
      return Scaffold(
        backgroundColor: const Color(0xFFF3F3F5),
        appBar: AppBar(title: const Text('Available Registers')),
        body: ListView(
          key: const Key('emr_available_registers'),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
          children: [
            Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Choose a register to enter data or review entries.'),
                const SizedBox(height: 18),
                Wrap(spacing: 12, runSpacing: 12, children: [
                  SizedBox(width: 220, child: DropdownButtonFormField<String>(
                    value: selected,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Program', filled: true,
                      fillColor: Colors.white, border: OutlineInputBorder()),
                    items: [for (final p in programs) DropdownMenuItem(
                      value: p, child: Text(p == 'all' ? 'All programs' : p))],
                    onChanged: (value) => setState(() => _program = value ?? 'all'),
                  )),
                  SizedBox(width: 220, child: DropdownButtonFormField<String>(
                    value: _linkage,
                    decoration: const InputDecoration(labelText: 'Record type', filled: true,
                      fillColor: Colors.white, border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All types')),
                      DropdownMenuItem(value: 'patient', child: Text('Patient-linked')),
                      DropdownMenuItem(value: 'non_patient', child: Text('Facility records')),
                    ],
                    onChanged: (value) => setState(() => _linkage = value ?? 'all'),
                  )),
                ]),
                const SizedBox(height: 18),
                Text('${filtered.length} available registers',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  const GsWorkstationGroup(children: [
                    Padding(padding: EdgeInsets.all(22),
                      child: Text('No registers match these filters.')),
                  ]),
                for (final register in filtered) ...[
                  _registerCard(register),
                  const SizedBox(height: 12),
                ],
              ]),
            )),
          ],
        ),
      );
    },
  );

  bool _canEnter(RegisterDef register) {
    if (widget.store.isReadOnly) return false;
    if (register.allowedRoles.isEmpty) return true;
    return register.allowedRoles.contains(widget.store.activeRole.name);
  }

  Widget _registerCard(RegisterDef register) {
    final count = widget.store.getEntriesForRegister(register.id).length;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.menu_book_outlined, size: 26),
            title: Text(register.name,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${register.programTag} · ${register.patientLinked ? 'Patient-linked' : 'Facility records'} · $count entries',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _viewEntries(register),
          ),
          if (register.description?.isNotEmpty ?? false)
            Padding(padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(register.description!,
                style: const TextStyle(fontSize: 12))),
          Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.list_alt_outlined, size: 18),
              label: const Text('View Entries'),
              onPressed: () => _viewEntries(register),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(_canEnter(register) ? 'Enter Data' : 'Restricted'),
              onPressed: _canEnter(register) ? () => _enterData(register) : null,
            ),
          ]),
        ]),
      ),
    );
  }
}
