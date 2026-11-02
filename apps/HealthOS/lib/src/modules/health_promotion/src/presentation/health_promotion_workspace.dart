import 'package:flutter/material.dart';
import '../models/health_promotion_models.dart';
import '../services/health_promotion_store.dart';
import 'session_form_screen.dart';
import 'plan_form_dialog.dart';
import 'register_print_view.dart';
import 'monthly_report_view.dart';

/// Primary workspace for Health Promotion in CHPS and Health Centre
class HealthPromotionWorkspace extends StatefulWidget {
  final HealthPromotionStore store;
  final String facilityId;
  final String workerId;
  final Map<String, String> facilitySnapshot;

  const HealthPromotionWorkspace({
    super.key,
    required this.store,
    required this.facilityId,
    required this.workerId,
    required this.facilitySnapshot,
  });

  @override
  State<HealthPromotionWorkspace> createState() =>
      _HealthPromotionWorkspaceState();
}

class _HealthPromotionWorkspaceState extends State<HealthPromotionWorkspace>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late String _currentMonth; // YYYY-MM

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final now = DateTime.now();
    _currentMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    widget.store.initialize();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _recordNewSession({String? planId, String? community, List<String>? topics}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HealthPromotionSessionFormScreen(
          store: widget.store,
          facilityId: widget.facilityId,
          workerId: widget.workerId,
          initialPlanId: planId,
          initialCommunity: community,
        ),
      ),
    );
  }

  void _planNewActivity() {
    showDialog(
      context: context,
      builder: (_) => HealthPromotionPlanFormDialog(
        store: widget.store,
        facilityId: widget.facilityId,
        workerId: widget.workerId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final sessions = widget.store.getSessions(month: _currentMonth);
        final plans = widget.store.getPlans(month: _currentMonth);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Health Promotion & Community Education'),
            backgroundColor: const Color(0xFF111827),
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: 'Plan Activity',
                onPressed: _planNewActivity,
              ),
              IconButton(
                icon: const Icon(Icons.campaign),
                tooltip: 'Record Session',
                onPressed: () => _recordNewSession(),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFFF4511E),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey.shade400,
              tabs: [
                Tab(
                  icon: const Icon(Icons.table_chart_outlined, size: 20),
                  text: 'Sessions & Register (${sessions.length})',
                ),
                Tab(
                  icon: const Icon(Icons.event_note, size: 20),
                  text: 'Planner (${plans.length})',
                ),
                const Tab(
                  icon: const Icon(Icons.assignment_outlined, size: 20),
                  text: 'Monthly Returns',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Sessions & Register
              HealthPromotionRegisterView(
                sessions: sessions,
                facilitySnapshot: widget.facilitySnapshot,
                reportingMonth: _currentMonth,
                onRecordNewSession: () => _recordNewSession(),
              ),

              // Tab 2: Planner (Plans Tracking)
              _buildPlannerView(plans),

              // Tab 3: Monthly Return Projection
              MonthlyHealthPromotionReportView(
                store: widget.store,
                facilityId: widget.facilityId,
                facilitySnapshot: widget.facilitySnapshot,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: const Color(0xFFF4511E),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Record Session'),
            onPressed: () => _recordNewSession(),
          ),
        );
      },
    );
  }

  Widget _buildPlannerView(List<HealthPromotionPlan> plans) {
    if (plans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_today, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(
                'No planned health promotion activities for this month.',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                'Integrate with Community Planner to schedule durbars, committee meetings, or talks.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Schedule Planned Activity'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF4511E),
                  foregroundColor: Colors.white,
                ),
                onPressed: _planNewActivity,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: plans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final plan = plans[idx];
        final isConducted = plan.status == 'conducted';
        final isPostponed = plan.status == 'postponed';
        final isMissed = plan.status == 'missed';

        Color statusBg = const Color(0xFFF1F5F9);
        Color statusFg = const Color(0xFF475569);
        if (isConducted) {
          statusBg = const Color(0xFFDCFCE7);
          statusFg = const Color(0xFF15803D);
        } else if (isPostponed) {
          statusBg = const Color(0xFFFEF3C7);
          statusFg = const Color(0xFFB45309);
        } else if (isMissed) {
          statusBg = const Color(0xFFFEE2E2);
          statusFg = const Color(0xFFB91C1C);
        }

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        plan.status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusFg,
                        ),
                      ),
                    ),
                    Text(
                      plan.plannedDate,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Location: ${plan.plannedLocation ?? "Community"} (${plan.activityKind.replaceAll('_', ' ').toUpperCase()})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  'Topics: ${plan.topicCodes.join(", ")} | Estimated Attendees: ${plan.estimatedParticipants ?? "N/A"}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
                if (plan.reasonNotConducted != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Reason: ${plan.reasonNotConducted}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ],
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!isConducted) ...[
                      TextButton.icon(
                        icon: const Icon(Icons.event_busy, size: 16),
                        label: const Text('Postpone / Missed'),
                        onPressed: () => _showPostponeDialog(plan),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Conduct Session'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _recordNewSession(
                          planId: plan.id,
                          community: plan.plannedLocation,
                          topics: plan.topicCodes,
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'Conducted & Logged in Register',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPostponeDialog(HealthPromotionPlan plan) {
    final reasonController = TextEditingController();
    String newStatus = 'postponed';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: const Text('Update Plan Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: newStatus,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'postponed', child: Text('Postponed')),
                  DropdownMenuItem(value: 'missed', child: Text('Missed')),
                  DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                ],
                onChanged: (v) {
                  if (v != null) setDlgState(() => newStatus = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason (Mandatory)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final reason = reasonController.text.trim();
                if (reason.isEmpty) return;
                await widget.store.updatePlanStatus(
                  planId: plan.id,
                  status: newStatus,
                  reasonNotConducted: reason,
                );
                if (mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save Status'),
            ),
          ],
        ),
      ),
    );
  }
}
