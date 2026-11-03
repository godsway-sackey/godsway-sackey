import 'package:flutter/material.dart';
import '../data/emr_store.dart';

/// Compact, settings-style facility dashboard. Navigation remains owned by
/// EmrRootShell; this screen never edits or caches clinical records.
class HomePage extends StatelessWidget {
  final EmrStore store;
  final VoidCallback onNavigateToPatients;
  final void Function(String? programFilter) onNavigateToRegisters;
  final VoidCallback onNavigateToReports;
  final VoidCallback onNavigateToSync;

  const HomePage({
    super.key,
    required this.store,
    required this.onNavigateToPatients,
    required this.onNavigateToRegisters,
    required this.onNavigateToReports,
    required this.onNavigateToSync,
  });

  static const _canvas = Color(0xFFF3F3F5);
  static const _ink = Color(0xFF1A1A1D);
  static const _muted = Color(0xFF747478);

  @override
  Widget build(BuildContext context) {
    final facility = store.facility;
    final programCounts = <String, int>{
      for (final register in store.registers) register.programTag: 0,
    };
    for (final entry in store.entries) {
      programCounts[entry.programTag] =
          (programCounts[entry.programTag] ?? 0) + 1;
    }
    final programs = programCounts.keys.toList()..sort();

    return ColoredBox(
      color: _canvas,
      child: SingleChildScrollView(
        key: const Key('emr_home_scroll'),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        facility.name,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${facility.type} · ${facility.subDistrict ?? facility.district}, ${facility.region} · ${facility.facilityCode}',
                        style: const TextStyle(fontSize: 13, color: _muted),
                      ),
                    ],
                  ),
                ),
                _group([
                  _menuRow(
                    key: const Key('emr_home_patients'),
                    icon: Icons.people_outline_rounded,
                    title: 'Registered Patients',
                    detail: store.totalPatientsCount.toString(),
                    onTap: onNavigateToPatients,
                  ),
                  _menuRow(
                    icon: Icons.event_note_outlined,
                    title: 'Encounters Today',
                    detail: store.todayVisitsCount.toString(),
                    onTap: () => onNavigateToRegisters(null),
                  ),
                  _menuRow(
                    icon: Icons.menu_book_outlined,
                    title: 'Standard Registers',
                    detail: store.totalRegistersCount.toString(),
                    onTap: () => onNavigateToRegisters(null),
                  ),
                  _menuRow(
                    key: const Key('emr_home_reports'),
                    icon: Icons.assessment_outlined,
                    title: 'GHS Monthly Reports',
                    onTap: onNavigateToReports,
                  ),
                  _menuRow(
                    icon: Icons.sync_rounded,
                    title: 'Pending Sync',
                    detail: store.unsyncedRecordsCount.toString(),
                    onTap: onNavigateToSync,
                  ),
                ]),
                const SizedBox(height: 28),
                _sectionHeading('Quick Actions'),
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 22, 10, 19),
                    child: Row(
                      children: [
                        _shortcut(
                          key: const Key('emr_quick_patients'),
                          icon: Icons.person_add_alt_1_outlined,
                          label: 'Patients',
                          onTap: onNavigateToPatients,
                        ),
                        _shortcut(
                          key: const Key('emr_quick_registers'),
                          icon: Icons.edit_note_outlined,
                          label: 'Registers',
                          onTap: () => onNavigateToRegisters(null),
                        ),
                        _shortcut(
                          key: const Key('emr_quick_reports'),
                          icon: Icons.bar_chart_outlined,
                          label: 'Reports',
                          onTap: onNavigateToReports,
                        ),
                        _shortcut(
                          key: const Key('emr_quick_sync'),
                          icon: Icons.qr_code_2_rounded,
                          label: 'Sync',
                          onTap: onNavigateToSync,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _sectionHeading('Service Delivery by Program'),
                const SizedBox(height: 12),
                if (programs.isEmpty)
                  _group([
                    const Padding(
                      padding: EdgeInsets.all(22),
                      child: Text(
                        'No service programs configured yet.',
                        style: TextStyle(color: _muted),
                      ),
                    ),
                  ])
                else
                  _group([
                    for (final program in programs)
                      _menuRow(
                        icon: Icons.medical_services_outlined,
                        title: program,
                        detail: '${programCounts[program] ?? 0} entries',
                        onTap: () => onNavigateToRegisters(program),
                      ),
                  ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeading(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: _ink,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _group(List<Widget> rows) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < rows.length; index++) ...[
            if (index > 0)
              const Padding(
                padding: EdgeInsets.only(left: 70, right: 20),
                child: Divider(
                  color: Color(0xFFE8E8EA),
                  height: 1,
                  thickness: 1,
                ),
              ),
            rows[index],
          ],
        ],
      ),
    );
  }

  Widget _menuRow({
    Key? key,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    String? detail,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          child: Row(
            children: [
              Icon(icon, color: _ink, size: 27),
              const SizedBox(width: 21),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (detail != null) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    detail,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 13, color: _muted),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: _muted, size: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shortcut({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    color: _canvas,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: _ink, size: 29),
                ),
                const SizedBox(height: 9),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
