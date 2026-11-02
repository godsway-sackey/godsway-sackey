import 'package:flutter/material.dart';

import '../models/myhealth_family.dart';
import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'myhealth_profile_form_screen.dart';

/// Family & Dependent Management Screen (Bottom Navigation Tab 2).
///
/// Features:
/// - Active profile banner with one-tap switcher between self and dependants.
/// - Clear authority basis separation (parental authority vs adult representation).
/// - Guided modal to add a family member.
/// - Profiles keep distinct medical records and tracking vaults.
class MyHealthFamilyScreen extends StatefulWidget {
  final MyHealthService service;
  final VoidCallback? onProfileSwitched;

  const MyHealthFamilyScreen({
    super.key,
    required this.service,
    this.onProfileSwitched,
  });

  @override
  State<MyHealthFamilyScreen> createState() => _MyHealthFamilyScreenState();
}

class _MyHealthFamilyScreenState extends State<MyHealthFamilyScreen> {
  PatientProfile? _masterProfile;
  List<MyHealthDependant> _dependants = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _masterProfile = widget.service.getMasterPatientProfile();
      _dependants = widget.service.getDependants();
    });
  }

  void _switchActiveProfile(String? subjectId) {
    widget.service.setActiveSubject(subjectId);
    _refresh();
    widget.onProfileSwitched?.call();
    final name = subjectId == null || subjectId == 'SELF'
        ? (_masterProfile?.fullName ?? 'Account Owner')
        : (_dependants.firstWhere((d) => d.dependantId.value == subjectId, orElse: () => _dependants.first).fullName);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Switched active profile to: $name'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showAddFamilyMemberDialog([MyHealthDependant? dependant]) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MyHealthProfileFormScreen(
          service: widget.service,
          isFamilyMember: true,
          dependant: dependant,
        ),
      ),
    );
    if (result == true) {
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              dependant == null
                  ? 'Family member added successfully.'
                  : 'Family member updated.',
            ),
          ),
        );
      }
    }
  }

  void _confirmDeleteDependant(MyHealthDependant dependant) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${dependant.fullName}?'),
        content: const Text(
          'This will remove this family profile from your local vault. Clinical records previously received remain preserved in the device vault.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () {
              widget.service.deleteDependant(dependant.dependantId);
              if (widget.service.activeSubjectId == dependant.dependantId.value) {
                widget.service.setActiveSubject(null);
              }
              Navigator.of(ctx).pop();
              _refresh();
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final master = _masterProfile;
    final activeSubjectId = widget.service.activeSubjectId;
    final isManagingSelf = activeSubjectId == 'SELF' || activeSubjectId == master?.profileUuid.value;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('My Family'),
        backgroundColor: brand.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            tooltip: 'Add family member',
            onPressed: _showAddFamilyMemberDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
        children: [
          // Active Profile Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: brand.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: brand.accent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: brand.accent,
                  child: const Icon(Icons.check, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ACTIVE PROFILE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: brand.accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isManagingSelf
                            ? (master?.fullName.isNotEmpty == true ? master!.fullName : 'Account Owner (You)')
                            : (_dependants.firstWhere((d) => d.dependantId.value == activeSubjectId, orElse: () => _dependants.first).fullName),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isManagingSelf
                            ? 'Viewing your own health records and tracking'
                            : 'Managing records as authorized caregiver',
                        style: TextStyle(fontSize: 12, color: brand.muted),
                      ),
                    ],
                  ),
                ),
                if (!isManagingSelf)
                  TextButton(
                    onPressed: () => _switchActiveProfile('SELF'),
                    child: const Text('Switch to Me'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profiles in this Vault',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${_dependants.length + 1} profiles',
                style: TextStyle(fontSize: 12, color: brand.muted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Primary Account Owner Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isManagingSelf ? brand.accent : brand.border,
                width: isManagingSelf ? 2 : 1,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: isManagingSelf ? brand.accent : Colors.grey.shade400,
                child: Text(
                  master?.givenName.isNotEmpty == true ? master!.givenName[0].toUpperCase() : 'Y',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      master?.fullName.isNotEmpty == true ? master!.fullName : 'Account Owner',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: brand.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Primary',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: brand.accent),
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                master?.phoneNumber ?? 'Primary device holder',
                style: TextStyle(color: brand.muted, fontSize: 12),
              ),
              trailing: isManagingSelf
                  ? const Chip(
                      label: Text('Active', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      padding: EdgeInsets.zero,
                    )
                  : OutlinedButton(
                      onPressed: () => _switchActiveProfile('SELF'),
                      child: const Text('Switch'),
                    ),
            ),
          ),
          const SizedBox(height: 10),

          // Dependants List
          if (_dependants.isEmpty)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.people_outline, size: 40, color: brand.muted),
                    const SizedBox(height: 12),
                    const Text(
                      'No dependants added yet',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add your children, elderly parents, or wards to securely store and manage their health records.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: brand.muted, fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add Family Member'),
                      onPressed: _showAddFamilyMemberDialog,
                    ),
                  ],
                ),
              ),
            )
          else
            ..._dependants.map((dependant) {
              final isThisActive = activeSubjectId == dependant.dependantId.value;

              return Card(
                key: ValueKey(dependant.dependantId.value),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isThisActive ? brand.accent : brand.border,
                    width: isThisActive ? 2 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: isThisActive ? brand.accent : Colors.teal.shade700,
                            child: Text(
                              dependant.givenName.isNotEmpty
                                  ? dependant.givenName[0].toUpperCase()
                                  : 'F',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        dependant.fullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.teal.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        dependant.relationship,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.teal.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${dependant.ageLabel} • ${dependant.gender}',
                                  style: TextStyle(color: brand.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            tooltip: 'Edit family member details',
                            onPressed: () => _showAddFamilyMemberDialog(dependant),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: Colors.red.shade400,
                            tooltip: 'Remove family member',
                            onPressed: () => _confirmDeleteDependant(dependant),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.verified_user_outlined, size: 14, color: brand.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Authority: ${dependant.authorizationStatus}',
                              style: TextStyle(color: brand.muted, fontSize: 11.5),
                            ),
                          ),
                          if (isThisActive)
                            const Chip(
                              label: Text('Active', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              padding: EdgeInsets.zero,
                            )
                          else
                            FilledButton.tonal(
                              onPressed: () => _switchActiveProfile(dependant.dependantId.value),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                minimumSize: Size.zero,
                              ),
                              child: const Text('Switch Profile', style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
