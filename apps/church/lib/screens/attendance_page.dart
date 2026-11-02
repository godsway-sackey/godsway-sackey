import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/church_demo_store.dart';
import 'people_page.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  bool _markingVisitors = false;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    if (!store.canAccessModule('attendance')) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          GsSectionTitle('Attendance'),
          SizedBox(height: 12),
          GsPanel(
            child: Text(
              'Access restricted: your current staff role is not authorized to record or modify service attendance.',
              style: TextStyle(fontSize: 16, color: GsColors.muted),
            ),
          ),
        ],
      );
    }
    final activeMeeting = store.activeMeeting;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const GsSectionTitle('Attendance'),
        const Text(
          'Select or create a service date to record attendance for members and visitors.',
          style: TextStyle(fontSize: 16, color: GsColors.muted),
        ),
        const SizedBox(height: 16),

        // Meeting selection card with retro date support
        if (store.meetings.isNotEmpty) ...[
          GsPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Selected Meeting / Date',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.ink)),
                    if (activeMeeting != null)
                      Text(
                        _formatDate(activeMeeting.date),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: GsColors.purple),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: store.activeMeetingId,
                  isExpanded: true,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: [
                    for (final m in store.meetings)
                      DropdownMenuItem<String>(
                        value: m.id,
                        child: Text('${m.title} — ${_formatDate(m.date)}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      )
                  ],
                  onChanged: (id) {
                    if (id != null) store.chooseMeeting(id);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        GsLargeAction(
          label: 'Create Service / Retroactive Meeting',
          icon: Icons.calendar_today_outlined,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => MeetingFormPage(store: store),
          )),
        ),
        const SizedBox(height: 18),

        if (activeMeeting == null)
          const GsPanel(
            child: Text(
              'No meeting selected. Create a meeting or select a past date to start logging attendance.',
              style: TextStyle(fontSize: 16),
            ),
          )
        else ...[
          // ATTENDANCE METRICS
          GsPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${activeMeeting.title} Attendance Metrics',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: GsColors.ink),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _metricCard('Total Present', '${store.presentCount}', GsColors.purple, Icons.groups),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricCard('Members', '${store.memberPresentCount}', GsColors.blue, Icons.person),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricCard('Visitors', '${store.visitorPresentCount}', GsColors.emerald, Icons.emoji_people),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricCard('Rate', '${store.memberAttendanceRate.toStringAsFixed(0)}%', Colors.purple, Icons.percent),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Segment switcher: Members vs Visitors
          Row(
            children: [
              Expanded(
                child: _segment(
                  'Members (${store.memberPresentCount}/${store.memberCount})',
                  !_markingVisitors,
                  () => setState(() => _markingVisitors = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _segment(
                  'Visitors (${store.visitorPresentCount}/${store.visitors.length})',
                  _markingVisitors,
                  () => setState(() => _markingVisitors = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (!_markingVisitors) ...[
            // Members list for attendance
            if (store.members.isEmpty)
              const GsPanel(child: Text('No members registered yet. Add members under People.', style: TextStyle(fontSize: 16)))
            else
              for (final member in store.members) ...[
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: CheckboxListTile(
                    value: store.isPresent(member.id),
                    title: Text(member.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    subtitle: Text(member.phone.isNotEmpty ? member.phone : 'Member', style: const TextStyle(fontSize: 13, color: GsColors.muted)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (checked) => store.setPresent(memberId: member.id, present: checked ?? false),
                  ),
                ),
                const SizedBox(height: 6),
              ],
          ] else ...[
            // Visitors list for attendance
            if (store.visitors.isEmpty)
              GsPanel(
                child: Column(
                  children: [
                    const Text('No visitors registered yet.', style: TextStyle(fontSize: 15)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => VisitorFormPage(store: store),
                      )),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Register Visitor for this Meeting'),
                    ),
                  ],
                ),
              )
            else
              for (final visitor in store.visitors) ...[
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: CheckboxListTile(
                    value: store.isVisitorPresent(visitor.id),
                    title: Text(visitor.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      'Visitor • ${visitor.phone.isNotEmpty ? visitor.phone : "No phone"}',
                      style: const TextStyle(fontSize: 13, color: GsColors.muted),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (checked) => store.setVisitorPresent(visitorId: visitor.id, present: checked ?? false),
                  ),
                ),
                const SizedBox(height: 6),
              ],
          ],
        ],
      ],
    );
  }

  Widget _metricCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GsColors.ink), maxLines: 1),
        ],
      ),
    );
  }

  Widget _segment(String label, bool active, VoidCallback onTap) => SizedBox(
        height: 48,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: active ? GsColors.purple : Colors.white,
            foregroundColor: active ? Colors.white : GsColors.ink,
            side: BorderSide(color: active ? GsColors.purple : GsColors.line),
          ),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
        ),
      );

  String _formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class MeetingFormPage extends StatefulWidget {
  const MeetingFormPage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<MeetingFormPage> createState() => _MeetingFormPageState();
}

class _MeetingFormPageState extends State<MeetingFormPage> {
  final form = GlobalKey<FormState>();
  String name = 'Sunday Service';
  DateTime selectedDate = DateTime.now();
  final notesCtrl = TextEditingController();

  @override
  void dispose() {
    notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Create Meeting / Service')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Meeting Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: name,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Meeting Type *'),
                items: const [
                  'Sunday Service',
                  'Midweek Service',
                  'Prayer Meeting',
                  'Bible Study',
                  'Youth Meeting',
                  'Special Revival',
                  'Other'
                ].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
                onChanged: (value) => setState(() => name = value ?? 'Sunday Service'),
              ),
              const SizedBox(height: 18),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Meeting Date (Supports Past/Retro Dates) *',
                    suffixIcon: Icon(Icons.calendar_month, color: GsColors.purple),
                  ),
                  child: Text(
                    '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notes / Topic (optional)',
                  hintText: 'e.g. Guest Minister: Rev. Mensah',
                ),
              ),
              const SizedBox(height: 28),
              GsLargeAction(
                label: 'Start / Save Meeting',
                icon: Icons.check_circle_outline,
                onPressed: () {
                  widget.store.createMeeting(
                    name,
                    date: selectedDate,
                    notes: notesCtrl.text,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}
