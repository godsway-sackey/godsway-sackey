import 'package:flutter/material.dart';
import '../models/health_promotion_models.dart';
import '../services/source_catalog.dart';
import '../services/health_promotion_store.dart';

/// Dialog to schedule a planned health promotion activity in the Community Planner
class HealthPromotionPlanFormDialog extends StatefulWidget {
  final HealthPromotionStore store;
  final String facilityId;
  final String workerId;
  final String? initialCommunity;
  final DateTime? initialDate;

  const HealthPromotionPlanFormDialog({
    super.key,
    required this.store,
    required this.facilityId,
    required this.workerId,
    this.initialCommunity,
    this.initialDate,
  });

  @override
  State<HealthPromotionPlanFormDialog> createState() =>
      _HealthPromotionPlanFormDialogState();
}

class _HealthPromotionPlanFormDialogState
    extends State<HealthPromotionPlanFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _plannedDate;
  late TextEditingController _locationController;
  late TextEditingController _participantsController;

  String _activityKind = 'standalone_education';
  String _sessionType = 'health_education';
  final List<String> _selectedTopicCodes = ['CD01'];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _plannedDate = widget.initialDate ?? DateTime.now().add(const Duration(days: 1));
    _locationController =
        TextEditingController(text: widget.initialCommunity ?? '');
    _participantsController = TextEditingController(text: '20');
  }

  @override
  void dispose() {
    _locationController.dispose();
    _participantsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _plannedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _plannedDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTopicCodes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one topic')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final dateStr =
          '${_plannedDate.year.toString().padLeft(4, '0')}-${_plannedDate.month.toString().padLeft(2, '0')}-${_plannedDate.day.toString().padLeft(2, '0')}';
      final plan = HealthPromotionPlan(
        id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
        facilityId: widget.facilityId,
        recordedAt: DateTime.now().toIso8601String(),
        createdByWorkerId: widget.workerId,
        plannedDate: dateStr,
        plannedLocation: _locationController.text.trim(),
        sessionType: _sessionType,
        activityKind: _activityKind,
        topicCodes: _selectedTopicCodes,
        assignedWorkerIds: [widget.workerId],
        estimatedParticipants:
            int.tryParse(_participantsController.text.trim()) ?? 15,
        status: 'planned',
      );

      await widget.store.savePlan(plan);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Plan Health Promotion Activity'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Planned Date',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_month),
                    ),
                    child: Text(
                      '${_plannedDate.year}-${_plannedDate.month.toString().padLeft(2, '0')}-${_plannedDate.day.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Community / Target Location *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.place),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Location required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _activityKind,
                  decoration: const InputDecoration(
                    labelText: 'Activity Kind',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'standalone_education',
                      child: Text('Standalone Health Education Session'),
                    ),
                    DropdownMenuItem(
                      value: 'community_durbar',
                      child: Text('Community Durbar'),
                    ),
                    DropdownMenuItem(
                      value: 'committee_meeting',
                      child: Text('Health Committee Meeting'),
                    ),
                    DropdownMenuItem(
                      value: 'household_visit',
                      child: Text('Household Visit (Outreach)'),
                    ),
                    DropdownMenuItem(
                      value: 'social_group_meeting',
                      child: Text('Social Group Meeting'),
                    ),
                    DropdownMenuItem(
                      value: 'wellness_clinic',
                      child: Text('Wellness Clinic'),
                    ),
                    DropdownMenuItem(
                      value: 'community_screening',
                      child: Text('Community Health Screening'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _activityKind = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _sessionType,
                  decoration: const InputDecoration(
                    labelText: 'Session Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'health_education',
                      child: Text('Health Education'),
                    ),
                    DropdownMenuItem(
                      value: 'advocacy',
                      child: Text('Advocacy'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _sessionType = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _participantsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Estimated Participants',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Select Topic(s):', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: HealthPromotionSourceCatalog.topics.take(12).map((t) {
                    final isSel = _selectedTopicCodes.contains(t.registerCode);
                    return FilterChip(
                      label: Text('${t.registerCode} ${t.registerLabel}'),
                      selected: isSel,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedTopicCodes.add(t.registerCode);
                          } else {
                            _selectedTopicCodes.remove(t.registerCode);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF4511E),
            foregroundColor: Colors.white,
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save Plan'),
        ),
      ],
    );
  }
}
