import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import 'register_entries_page.dart';

/// Browse configured registers, then use each register's New Entry action.
/// No schema editing or analytics state is owned by this screen.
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

  void _openRegister(RegisterDef register) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => RegisterEntriesPage(store: widget.store, register: register),
    ));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final all = widget.store.registers;
      final programs = <String>['all', ...{for (final register in all) register.programTag}];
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
                const Text('Select a register to review entries, then tap New Entry to record data.'),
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
                    isExpanded: true,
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
                GsWorkstationGroup(children: [
                  if (filtered.isEmpty)
                    const Padding(padding: EdgeInsets.all(22),
                      child: Text('No registers match these filters.')),
                  for (final register in filtered)
                    GsWorkstationRow(
                      key: Key('emr_available_${register.id}'),
                      icon: Icons.menu_book_outlined,
                      label: register.name,
                      description: '${register.programTag} · ${register.patientLinked ? 'Patient-linked' : 'Facility records'}',
                      value: '${widget.store.getEntriesForRegister(register.id).length}',
                      onTap: () => _openRegister(register),
                    ),
                ]),
              ]),
            )),
          ],
        ),
      );
    },
  );
}
