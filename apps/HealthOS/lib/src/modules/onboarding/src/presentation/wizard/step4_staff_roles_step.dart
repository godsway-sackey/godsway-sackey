import 'package:flutter/material.dart';

import '../../models/staff_member.dart';
import '../widgets/onboarding_ui_widgets.dart';

class Step4StaffRolesStep extends StatefulWidget {
  final List<StaffMember> initialStaff;
  final ValueChanged<List<StaffMember>> onSave;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const Step4StaffRolesStep({
    super.key,
    required this.initialStaff,
    required this.onSave,
    required this.onBack,
    required this.onNext,
  });

  @override
  State<Step4StaffRolesStep> createState() => _Step4StaffRolesStepState();
}

class _Step4StaffRolesStepState extends State<Step4StaffRolesStep> {
  late List<StaffMember> _staff;

  @override
  void initState() {
    super.initState();
    _staff = List<StaffMember>.from(widget.initialStaff);
  }

  void _showAddStaffDialog({StaffMember? existing, int? index}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final userCtrl = TextEditingController(text: existing?.username ?? '');
    final pinCtrl = TextEditingController(text: existing?.pin ?? '');
    String selectedRole =
        existing?.professionalRole ?? StandardRoles.staffNurse;
    Set<String> selectedPerms = Set<String>.from(
      existing?.permissions ??
          StandardRoles.defaultPermissionsFor(selectedRole),
    );

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title:
              Text(existing == null ? 'Add Staff Member' : 'Edit Staff Member'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name *',
                      hintText: 'e.g. Grace Cudjoe',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Username *', hintText: 'e.g. gcudjoe'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '6-digit Access PIN *',
                      hintText: 'Enter 6-digit PIN',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration:
                        const InputDecoration(labelText: 'Professional Role *'),
                    items: StandardRoles.allRoles
                        .filter((r) => r != StandardRoles.facilityAdmin)
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedRole = val;
                          selectedPerms =
                              StandardRoles.defaultPermissionsFor(val);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Assigned Module Authorisations:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _permChip('patient.write', 'Registration', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('opd.consult', 'OPD Consult', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('rch.anc', 'ANC', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('rch.delivery', 'Delivery', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('rch.cwc', 'CWC / EPI', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('rch.fp', 'Family Planning', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('community.outreach', 'Community',
                          selectedPerms, (v) => setDialogState(() {})),
                      _permChip('stores.dispense', 'Dispensary', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('claims.prepare', 'NHIS Claims', selectedPerms,
                          (v) => setDialogState(() {})),
                      _permChip('reports.generate', 'GHS Reports',
                          selectedPerms, (v) => setDialogState(() {})),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final username = userCtrl.text.trim();
                final pin = pinCtrl.text.trim();
                if (name.isEmpty || username.isEmpty || pin.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill all required fields')),
                  );
                  return;
                }
                if (pin.length != 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('PIN must be exactly 6 digits')),
                  );
                  return;
                }

                final member = StaffMember(
                  id: existing?.id ??
                      'staff-${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  username: username,
                  pin: pin,
                  professionalRole: selectedRole,
                  permissions: selectedPerms,
                );

                setState(() {
                  if (index != null && index >= 0) {
                    _staff[index] = member;
                  } else {
                    _staff.add(member);
                  }
                });
                Navigator.pop(dialogCtx);
              },
              child: const Text('Save Worker'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _permChip(
      String code, String label, Set<String> set, ValueChanged<bool> onChange) {
    final active = set.contains(code);
    return FilterChip(
      label: Text(label),
      selected: active,
      onSelected: (val) {
        if (val) {
          set.add(code);
        } else {
          set.remove(code);
        }
        onChange(val);
      },
    );
  }

  void _submit() {
    widget.onSave(_staff);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingHeader(
            step: 4,
            title: 'Staff Roster & Professional Roles',
            subtitle:
                'Register clinical workers, nurses, midwives and records officers with explicit duty assignments.',
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Registered Staff (${_staff.length})',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              FilledButton.icon(
                onPressed: () => _showAddStaffDialog(),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add Worker'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_staff.isEmpty)
            const OnboardingCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'No staff members registered yet. Tap "Add Worker" above.'),
                ),
              ),
            ),
          ..._staff.asMap().entries.map((entry) {
            final idx = entry.key;
            final worker = entry.value;

            return OnboardingCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.15),
                    child: Text(
                      worker.name.isNotEmpty ? worker.name[0] : 'S',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          worker.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          '${worker.professionalRole} • @${worker.username}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (worker.qualificationSummary.isNotEmpty)
                          Text(
                            worker.qualificationSummary,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey.shade600,
                                    ),
                          ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          children: worker.permissions
                              .take(4)
                              .map((p) => Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.grey.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(p,
                                        style: const TextStyle(fontSize: 10)),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        _showAddStaffDialog(existing: worker, index: idx),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _staff.removeAt(idx);
                      });
                    },
                  ),
                ],
              ),
            );
          }),
          OnboardingNavButtons(
            onBack: widget.onBack,
            onNext: _submit,
            nextLabel: 'Continue to NHIS & Licensing',
          ),
        ],
      ),
    );
  }
}

extension _IterableFilter<T> on Iterable<T> {
  Iterable<T> filter(bool Function(T) test) => where(test);
}
