import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../domain/patient.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/stat_badge.dart';

class PatientListScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final ValueChanged<Patient> onSelectPatient;
  final VoidCallback onRegisterNew;

  const PatientListScreen({
    super.key,
    required this.onNavigate,
    required this.onSelectPatient,
    required this.onRegisterNew,
  });

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Patient> _patients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchPatients();
  }

  Future<void> _fetchPatients([String? query]) async {
    final list = await HealthCentreLocalStore.instance.patients.getPatients(
      query: query,
    );
    if (mounted) {
      setState(() {
        _patients = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    return ResponsiveScaffold(
      title: 'Patient Register',
      activeWorkspace: HealthCentreWorkspace.patients,
      onWorkspaceSelected: widget.onNavigate,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onRegisterNew,
        backgroundColor: brand.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Register Patient'),
      ),
      body: Column(
        children: [
          // Search & Filter Header
          Padding(
            padding: const EdgeInsets.all(GSSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search by name, folder no., phone, NHIS...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                _fetchPatients();
                              },
                            )
                          : null,
                    ),
                    onChanged: (val) {
                      _fetchPatients(val);
                    },
                  ),
                ),
              ],
            ),
          ),

          // Patients List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _patients.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_search,
                                size: 48, color: brand.muted),
                            const SizedBox(height: GSSpacing.sm),
                            Text(
                              'No matching patients found',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: brand.muted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchPatients,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GSSpacing.md,
                            vertical: GSSpacing.sm,
                          ),
                          itemCount: _patients.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: GSSpacing.sm),
                          itemBuilder: (context, index) {
                            final p = _patients[index];
                            return _patientCard(context, p);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _patientCard(BuildContext context, Patient p) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => widget.onSelectPatient(p),
      borderRadius: BorderRadius.circular(brand.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(GSSpacing.md),
        decoration: BoxDecoration(
          color: brand.cardSolid,
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: brand.border),
          boxShadow: brand.shadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.sex == 'Female'
                    ? Colors.purple.shade50
                    : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(brand.buttonRadius),
                border: Border.all(
                  color: p.sex == 'Female'
                      ? Colors.purple.shade200
                      : Colors.blue.shade200,
                ),
              ),
              child: Icon(
                p.sex == 'Female' ? Icons.woman : Icons.man,
                color: p.sex == 'Female'
                    ? Colors.purple.shade700
                    : Colors.blue.shade700,
                size: 28,
              ),
            ),
            const SizedBox(width: GSSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          p.fullName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: brand.text,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: brand.background,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: brand.border),
                        ),
                        child: Text(
                          p.folderNumber,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                            color: brand.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${p.formattedAge} • ${p.sex}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: brand.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (p.community != null) ...[
                        Text(' • ', style: TextStyle(color: brand.muted)),
                        Text(
                          p.community!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: brand.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (p.sponsorType == 'NHIS')
                        StatBadge.insured(context)
                      else
                        StatBadge.nonInsured(context),
                      if (p.occupation.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: brand.background,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            p.occupation,
                            style: TextStyle(fontSize: 10, color: brand.muted),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Create referral',
                        icon: const Icon(Icons.swap_horiz_outlined),
                        onPressed: () =>
                            widget.onNavigate(HealthCentreWorkspace.referrals),
                      ),
                      IconButton(
                        tooltip: 'Book appointment',
                        icon: const Icon(Icons.event_available_outlined),
                        onPressed: () => widget
                            .onNavigate(HealthCentreWorkspace.appointments),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}
