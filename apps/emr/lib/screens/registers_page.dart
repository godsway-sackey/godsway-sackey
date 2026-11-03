import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../data/standard_reports.dart';
import 'register_entry_form_page.dart';
import 'register_entries_page.dart';
import 'register_builder_page.dart';
import 'standard_report_detail_page.dart';

class RegistersPage extends StatefulWidget {
  final EmrStore store;
  final String? initialProgramFilter;
  final int initialMode;

  const RegistersPage({
    super.key,
    required this.store,
    this.initialProgramFilter,
    this.initialMode = 0,
  });

  @override
  State<RegistersPage> createState() => _RegistersPageState();
}

class _RegistersPageState extends State<RegistersPage> {
  int _activeMode = 0; // 0: Registers, 1: Studio, 2: Standard Reports
  String _programFilter = 'all';
  String _linkageFilter = 'all';

  @override
  void initState() {
    super.initState();
    _activeMode = widget.initialMode;
    if (widget.initialProgramFilter != null) {
      _programFilter = widget.initialProgramFilter!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            title: const Text('Registers & GHS Returns', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: Column(
            children: [
              // Mode Switcher Cards (1. Registers, 2. Studio, 3. Reports)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildModeTab(
                        title: 'Registers',
                        subtitle: '22 GHS Books',
                        index: 0,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildModeTab(
                        title: 'Studio',
                        subtitle: 'Custom Builder',
                        index: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildModeTab(
                        title: 'Reports',
                        subtitle: '9 GHS Returns',
                        index: 2,
                      ),
                    ),
                  ],
                ),
              ),

              // Active View
              Expanded(
                child: _activeMode == 0
                    ? _buildRegistersList(context)
                    : _activeMode == 1
                        ? _buildStudioView(context)
                        : _buildStandardReportsView(context),
              ),
            ],
          ),
          floatingActionButton: _activeMode == 1
              ? FloatingActionButton.extended(
                  backgroundColor: GsColors.crimson,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create Register', style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RegisterBuilderPage(store: widget.store),
                      ),
                    );
                  },
                )
              : null,
        );
      },
    );
  }

  Widget _buildModeTab({required String title, required String subtitle, required int index}) {
    final isSelected = _activeMode == index;

    return InkWell(
      onTap: () => setState(() => _activeMode = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? GsColors.crimson : Colors.white.withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? GsColors.crimson : GsColors.crimson.withValues(alpha: 0.16),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: GsColors.crimson.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  )
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? Colors.white : GsColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? Colors.white.withValues(alpha: 0.9) : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------------
  // MODE 0: REGISTERS LIST
  // ------------------------------------------------------------------------
  Widget _buildRegistersList(BuildContext context) {
    final allRegisters = widget.store.registers;

    final filtered = allRegisters.where((r) {
      if (_linkageFilter == 'patient' && !r.patientLinked) return false;
      if (_linkageFilter == 'non_patient' && r.patientLinked) return false;
      if (_programFilter != 'all' && r.programTag != _programFilter) return false;
      return true;
    }).toList();

    final programs = ['all', ...{...allRegisters.map((r) => r.programTag)}];

    return Column(
      children: [
        // Filter bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _programFilter,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    labelText: 'Program',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: programs.map((p) => DropdownMenuItem(value: p, child: Text(p == 'all' ? 'All Programs' : p))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _programFilter = val);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _linkageFilter,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    labelText: 'Linkage',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Types')),
                    DropdownMenuItem(value: 'patient', child: Text('Patient-Linked')),
                    DropdownMenuItem(value: 'non_patient', child: Text('Non-Patient')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _linkageFilter = val);
                  },
                ),
              ),
            ],
          ),
        ),

        // List of Registers
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text('No registers match the selected filters.', style: TextStyle(color: Colors.grey.shade600)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final reg = filtered[index];
                    final entryCount = widget.store.getEntriesForRegister(reg.id).length;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: GsColors.crimson.withValues(alpha: 0.14), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: GsColors.crimson.withValues(alpha: 0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        reg.name,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: GsColors.ink),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: GsColors.crimson.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              reg.programTag,
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: GsColors.crimson),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            reg.patientLinked ? 'Patient-Linked' : 'Facility Line List',
                                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                          ),
                                          const SizedBox(width: 8),
                                          Text('• $entryCount Entries', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (reg.description != null && reg.description!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(reg.description!, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                            ],
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.table_rows_rounded, size: 16),
                                  label: const Text('View Entries'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: GsColors.ink,
                                    side: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RegisterEntriesPage(store: widget.store, register: reg),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('Enter Data'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: GsColors.crimson,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RegisterEntryFormPage(store: widget.store, register: reg),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------------
  // MODE 1: STUDIO BUILDER
  // ------------------------------------------------------------------------
  Widget _buildStudioView(BuildContext context) {
    final registers = widget.store.registers;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: registers.length,
      itemBuilder: (context, idx) {
        final reg = registers[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(reg.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Text(
              '${reg.programTag} • ${reg.fields.length} Fields • Version ${reg.version}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.edit_rounded, color: GsColors.crimson),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RegisterBuilderPage(store: widget.store, initialRegister: reg),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------------------
  // MODE 2: STANDARD GHS REPORTS
  // ------------------------------------------------------------------------
  Widget _buildStandardReportsView(BuildContext context) {
    final reports = widget.store.standardReports;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: reports.length,
      itemBuilder: (context, idx) {
        final rep = reports[idx];
        final reg = widget.store.getRegisterById(rep.registerId);
        final metrics = StandardReportsCatalog.computeMetrics(rep, widget.store.entries);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rep.title,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: GsColors.ink),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        rep.frequency,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Source Register: ${reg?.name ?? rep.registerId}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const Divider(height: 20),

                // Indicator metric summaries
                for (final metric in rep.metrics) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(metric.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                        ),
                        Text(
                          '${metrics[metric.label] ?? 0}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: GsColors.crimson),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.assessment_rounded, size: 16),
                    label: const Text('View Report & CSV'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GsColors.crimson,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StandardReportDetailPage(
                            store: widget.store,
                            report: rep,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
