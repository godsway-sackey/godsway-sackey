import 'package:flutter/material.dart';
import '../../core/data/health_centre_local_store.dart';
import '../../features/patients/domain/patient.dart';
import '../../features/patients/presentation/patient_register_screen.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';
import 'section_card.dart';

class ClinicalModuleMetric {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color? color;

  const ClinicalModuleMetric({
    required this.label,
    required this.value,
    this.subtitle,
    required this.icon,
    this.color,
  });
}

class ClinicalModuleQueueItem {
  final String id;
  final Patient patient;
  final String title;
  final String subtitle;
  final String statusLabel;
  final Color? statusColor;
  final IconData icon;
  final VoidCallback? onTap;

  const ClinicalModuleQueueItem({
    required this.id,
    required this.patient,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    this.statusColor,
    this.icon = Icons.assignment_outlined,
    this.onTap,
  });
}

/// Reusable Module Home dashboard implementing the universal HealthOS pattern:
/// Services -> Module Home -> Search/Recent Clients -> Client Summary
class ClinicalModuleHome extends StatefulWidget {
  final String moduleKey;
  final String title;
  final String subtitle;
  final IconData moduleIcon;
  final List<ClinicalModuleMetric> metrics;
  final ValueChanged<Patient> onSelectPatient;
  final bool Function(Patient)? patientFilter;
  final String searchLabel;
  final String searchHint;
  final String? queueTitle;
  final String? queueEmptyMessage;
  final List<Widget> queueCards;
  final List<Widget> supportingActions;
  final Widget? customTopBanner;
  final String Function(Patient)? patientContextSubtitle;

  const ClinicalModuleHome({
    super.key,
    required this.moduleKey,
    required this.title,
    required this.subtitle,
    required this.moduleIcon,
    required this.metrics,
    required this.onSelectPatient,
    this.patientFilter,
    this.searchLabel = 'Find Client for Service',
    this.searchHint =
        'Search by name, folder number, Ghana Card, NHIS (HIN), or phone number…',
    this.queueTitle,
    this.queueEmptyMessage,
    this.queueCards = const [],
    this.supportingActions = const [],
    this.customTopBanner,
    this.patientContextSubtitle,
  });

  @override
  State<ClinicalModuleHome> createState() => _ClinicalModuleHomeState();
}

class _ClinicalModuleHomeState extends State<ClinicalModuleHome> {
  final _store = HealthCentreLocalStore.instance;
  final _searchCtrl = TextEditingController();
  String _query = '';
  List<Patient> _allPatients = const [];
  List<Patient> _recentPatients = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant ClinicalModuleHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadData();
  }

  Future<void> _loadData() async {
    final all = await _store.patients.getPatients();
    var recent = await _store.getRecentPatients(
      module: widget.moduleKey,
      limit: 8,
      filter: widget.patientFilter,
    );
    if (recent.isEmpty) {
      recent = await _store.getRecentPatients(
        limit: 6,
        filter: widget.patientFilter,
      );
    }
    if (!mounted) return;
    setState(() {
      _allPatients = all;
      _recentPatients = recent;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Patient> _matchingPatients() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final matches = _allPatients.where((p) {
      if (widget.patientFilter != null && !widget.patientFilter!(p)) {
        return false;
      }
      return p.fullName.toLowerCase().contains(q) ||
          p.folderNumber.toLowerCase().contains(q) ||
          (p.ghanaCard?.toLowerCase().contains(q) ?? false) ||
          (p.mpiId?.toLowerCase().contains(q) ?? false) ||
          (p.phone?.toLowerCase().contains(q) ?? false) ||
          (p.nhisNumber?.toLowerCase().contains(q) ?? false);
    }).toList();
    return matches.take(25).toList();
  }

  Future<void> _handleSelectPatient(Patient patient) async {
    await _store.recordClientInteraction(
      patient.id,
      module: widget.moduleKey,
    );
    if (!mounted) return;
    widget.onSelectPatient(patient);
  }

  Future<void> _openNewPatientRegistration() async {
    final selectedOrCreated = await Navigator.of(context).push<Patient>(
      MaterialPageRoute(
        builder: (ctx) => PatientRegisterScreen(
          initialName: _query.trim(),
          embedded: true,
          onNavigate: (_) => Navigator.of(ctx).pop(),
          onCancel: () => Navigator.of(ctx).pop(),
          onRegistered: (patient) => Navigator.of(ctx).pop(patient),
        ),
      ),
    );

    if (!mounted) return;
    await _loadData();
    if (!mounted) return;
    if (selectedOrCreated != null) {
      await _handleSelectPatient(selectedOrCreated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);
    final facility = _store.currentFacility;
    final worker = _store.activeWorker;
    final searchResults = _matchingPatients();

    return ListView(
      padding: GSSpacing.pagePadding,
      children: [
        // 1. Module Header & Facility Context
        Container(
          padding: const EdgeInsets.all(GSSpacing.lg),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border),
            boxShadow: brand.shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: GSSpacing.sm,
                runSpacing: GSSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: brand.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        Icon(widget.moduleIcon, color: brand.primary, size: 26),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: brand.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: brand.muted,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              Wrap(
                spacing: GSSpacing.sm,
                runSpacing: GSSpacing.sm,
                children: [
                  _ContextPill(
                    icon: Icons.local_hospital_outlined,
                    label: facility != null
                        ? '${facility.name} (${facility.facilityType})'
                        : 'HealthOS Clinical Facility',
                  ),
                  _ContextPill(
                    icon: Icons.verified_user_outlined,
                    label: worker != null
                        ? 'Staff: ${worker.displayName} (${worker.role})'
                        : 'Authorized Clinical Staff',
                  ),
                  const _ContextPill(
                    icon: Icons.offline_pin_outlined,
                    label: 'Offline-First Local Store Active',
                  ),
                ],
              ),
              if (widget.supportingActions.isNotEmpty) ...[
                const SizedBox(height: GSSpacing.md),
                Wrap(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.sm,
                  children: widget.supportingActions,
                ),
              ],
            ],
          ),
        ),

        if (widget.customTopBanner != null) ...[
          const SizedBox(height: GSSpacing.md),
          widget.customTopBanner!,
        ],

        const SizedBox(height: GSSpacing.lg),

        // 2. Current-Period Service Metrics
        if (widget.metrics.isNotEmpty) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final cols = width >= 880 ? 4 : 2;
              final cardWidth = (width - (GSSpacing.md * (cols - 1))) / cols;
              return Wrap(
                spacing: GSSpacing.md,
                runSpacing: GSSpacing.md,
                children: widget.metrics.map((m) {
                  final accent = m.color ?? brand.primary;
                  return SizedBox(
                    width: cardWidth,
                    child: Container(
                      padding: const EdgeInsets.all(GSSpacing.md),
                      decoration: BoxDecoration(
                        color: brand.cardSolid,
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        border: Border.all(color: brand.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(m.icon, size: 20, color: accent),
                              const SizedBox(width: GSSpacing.xs),
                              Expanded(
                                child: Text(
                                  m.label,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: brand.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: GSSpacing.xs),
                          Text(
                            m.value,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: accent,
                              fontSize: 24,
                            ),
                          ),
                          if (m.subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              m.subtitle!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: brand.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: GSSpacing.lg),
        ],

        // 3. Client Search & New Client Action
        SectionCard(
          title: widget.searchLabel,
          subtitle:
              'Select a client to open their longitudinal summary before recording a service.',
          trailing: OutlinedButton.icon(
            onPressed: _openNewPatientRegistration,
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
            label: const Text('New Patient'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _query = val),
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'Search shared patient registry',
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.clear),
                        )
                      : null,
                ),
              ),
              if (_query.trim().isNotEmpty) ...[
                const SizedBox(height: GSSpacing.md),
                Text(
                  searchResults.isEmpty
                      ? 'No matching local client found for "${_query.trim()}"'
                      : 'Matching Clients (${searchResults.length}) — Tap to open Client Summary',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: brand.primary,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                if (searchResults.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.md),
                    decoration: BoxDecoration(
                      color: brand.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: brand.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Client not found in the local registry.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Verify spelling or folder number first to prevent duplicate records, or register a new client.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: brand.muted,
                          ),
                        ),
                        const SizedBox(height: GSSpacing.sm),
                        FilledButton.icon(
                          onPressed: _openNewPatientRegistration,
                          icon: const Icon(Icons.person_add_alt_1),
                          label: Text(
                            'Register "${_query.trim()}" as New Patient',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...searchResults.map(
                    (patient) => _PatientResultTile(
                      patient: patient,
                      contextSubtitle:
                          widget.patientContextSubtitle?.call(patient),
                      onTap: () => _handleSelectPatient(patient),
                    ),
                  ),
              ],
            ],
          ),
        ),

        const SizedBox(height: GSSpacing.lg),

        // 4. Work Queues (if provided by module)
        if (widget.queueTitle != null) ...[
          SectionCard(
            title: widget.queueTitle!,
            subtitle:
                'Tap any client in the queue to open their Client Summary and continue care.',
            child: widget.queueCards.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: GSSpacing.sm),
                    child: Text(
                      widget.queueEmptyMessage ??
                          'No pending items in this work queue.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: brand.muted,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: widget.queueCards,
                  ),
          ),
          const SizedBox(height: GSSpacing.lg),
        ],

        // 5. Recent Clients (ordered by actual staff interaction)
        SectionCard(
          title: 'Recent Clients Worked With',
          subtitle:
              'Ordered by your recent clinical interactions — tap a client to view their summary.',
          child: _recentPatients.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: GSSpacing.sm),
                  child: Text(
                    'No recent client interactions recorded yet in this session. Use the search bar above to look up a client by name, folder number, Ghana Card, or phone number.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: brand.muted,
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _recentPatients
                      .map(
                        (patient) => _PatientResultTile(
                          patient: patient,
                          contextSubtitle:
                              widget.patientContextSubtitle?.call(patient),
                          onTap: () => _handleSelectPatient(patient),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }
}

class _ContextPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ContextPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Padding(
      padding: const EdgeInsets.only(right: 14, top: 4, bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: brand.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: brand.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientResultTile extends StatelessWidget {
  final Patient patient;
  final String? contextSubtitle;
  final VoidCallback onTap;

  const _PatientResultTile({
    required this.patient,
    this.contextSubtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);
    final ghanaCard = (patient.ghanaCard ?? '').trim();
    final nhis = (patient.nhisNumber ?? '').trim();
    final phone = (patient.phone ?? '').trim();
    final initial = patient.fullName.trim().isNotEmpty
        ? patient.fullName.trim()[0].toUpperCase()
        : 'P';

    return Padding(
      padding: const EdgeInsets.only(bottom: GSSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          decoration: BoxDecoration(
            color: brand.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: brand.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: brand.primary.withValues(alpha: 0.12),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: brand.primary,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: GSSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.fullName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Folder: ${patient.folderNumber}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: brand.primary,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '• ${patient.sex} • ${patient.formattedAge}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: brand.muted,
                            fontSize: 13,
                          ),
                        ),
                        if (phone.isNotEmpty)
                          Text(
                            '• Tel: $phone',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: brand.muted,
                              fontSize: 13,
                            ),
                          ),
                        if (ghanaCard.isNotEmpty)
                          Text(
                            '• GHA: $ghanaCard',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: brand.muted,
                              fontSize: 13,
                            ),
                          ),
                        if (nhis.isNotEmpty)
                          Text(
                            '• NHIS (HIN): $nhis',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: brand.muted,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                    if (contextSubtitle != null &&
                        contextSubtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        contextSubtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.accent,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: GSSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: brand.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Summary',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: brand.primary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 13,
                      color: brand.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
