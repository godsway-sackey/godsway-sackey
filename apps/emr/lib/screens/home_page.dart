import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';

class HomePage extends StatelessWidget {
  final EmrStore store;
  final VoidCallback onNavigateToPatients;
  final Function(String? programFilter) onNavigateToRegisters;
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

  @override
  Widget build(BuildContext context) {
    final facility = store.facility;

    // Compute program activity counts
    final progCounts = <String, int>{};
    for (final reg in store.registers) {
      progCounts[reg.programTag] = 0;
    }
    for (final en in store.entries) {
      progCounts[en.programTag] = (progCounts[en.programTag] ?? 0) + 1;
    }

    return Scaffold(
      backgroundColor: GsColors.canvas,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Facility Welcome Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: GsColors.crimson.withValues(alpha: 0.16), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: GsColors.crimson.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          facility.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: GsColors.ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: GsColors.crimson.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Code: ${facility.facilityCode}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: GsColors.crimson,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${facility.type} • ${facility.subDistrict ?? facility.district}, ${facility.region} • In-Charge: ${facility.inCharge ?? "Staff"}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Metrics Grid (2x2)
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    label: 'Registered Patients',
                    value: store.totalPatientsCount.toString(),
                    icon: Icons.people_alt_rounded,
                    color: GsColors.crimson,
                    onTap: onNavigateToPatients,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    label: 'Encounters Today',
                    value: store.todayVisitsCount.toString(),
                    icon: Icons.event_available_rounded,
                    color: GsColors.blue,
                    onTap: () => onNavigateToRegisters(null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    label: 'Standard Registers',
                    value: store.totalRegistersCount.toString(),
                    icon: Icons.menu_book_rounded,
                    color: GsColors.emerald,
                    onTap: () => onNavigateToRegisters(null),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    label: 'Pending Sync',
                    value: store.unsyncedRecordsCount.toString(),
                    icon: Icons.cloud_sync_rounded,
                    color: store.unsyncedRecordsCount > 0 ? Colors.orange.shade700 : Colors.grey.shade600,
                    onTap: onNavigateToSync,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Quick Actions Bar
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: GsColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.person_add_alt_1_rounded,
                    label: 'Register Patient',
                    onTap: onNavigateToPatients,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.edit_note_rounded,
                    label: 'Enter Register',
                    onTap: () => onNavigateToRegisters(null),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.bar_chart_rounded,
                    label: 'GHS Reports',
                    onTap: onNavigateToReports,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Program Breakdown Section
            const Text(
              'Service Delivery Activity by Program',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: GsColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: Colors.white.withValues(alpha: 0.92),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: GsColors.crimson.withValues(alpha: 0.16), width: 1.2),
                borderRadius: BorderRadius.circular(22),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: progCounts.keys.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade200),
                itemBuilder: (context, idx) {
                  final prog = progCounts.keys.elementAt(idx);
                  final count = progCounts[prog] ?? 0;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text(
                      '$prog Program Registers',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: count > 0 ? GsColors.crimson.withOpacity(0.12) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$count Entries',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: count > 0 ? GsColors.crimson : Colors.grey.shade600,
                        ),
                      ),
                    ),
                    onTap: () => onNavigateToRegisters(prog),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: 0.18), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      value,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.92),
        foregroundColor: GsColors.ink,
        padding: const EdgeInsets.symmetric(vertical: 16),
        elevation: 1,
        shadowColor: GsColors.crimson.withValues(alpha: 0.12),
        side: BorderSide(color: GsColors.crimson.withValues(alpha: 0.18), width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: GsColors.crimson, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
