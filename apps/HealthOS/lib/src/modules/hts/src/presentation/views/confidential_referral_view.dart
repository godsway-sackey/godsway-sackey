import 'package:flutter/material.dart';
import '../../domain/hts_referral.dart';
import '../../domain/hts_models.dart';
import '../../data/hts_repository.dart';
import '../widgets/hts_form_widgets.dart';

class ConfidentialReferralView extends StatefulWidget {
  final HtsRepository repository;
  final String facilityId;
  final String facilityName;
  final bool isHealthCentre; // If true, can perform independent verification and ART gate checks
  final bool canInitiateArt; // Service capability
  final String currentWorkerName;

  const ConfidentialReferralView({
    super.key,
    required this.repository,
    required this.facilityId,
    required this.facilityName,
    required this.isHealthCentre,
    required this.canInitiateArt,
    required this.currentWorkerName,
  });

  @override
  State<ConfidentialReferralView> createState() => _ConfidentialReferralViewState();
}

class _ConfidentialReferralViewState extends State<ConfidentialReferralView> {
  List<HtsConfidentialReferral> _referrals = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadReferrals();
  }

  Future<void> _loadReferrals() async {
    setState(() => _loading = true);
    final refs = await widget.repository.getReferrals();
    if (mounted) {
      setState(() {
        _referrals = refs;
        _loading = false;
      });
    }
  }

  void _showNewReferralModal() async {
    final patients = await widget.repository.getPatients();
    if (!mounted) return;

    HtsPatientIdentity? selectedPatient = patients.isNotEmpty ? patients.first : null;
    HtsReferralReason reason = HtsReferralReason.positiveAlgorithmRequiresIndependentVerification;
    final destCtrl = TextEditingController(text: 'Nkwanta Health Centre');
    final notesCtrl = TextEditingController(text: 'Reactive on initial screening. Referred for independent verification.');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Issue Confidential HTS Referral',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Secure referral to nearest facility for verification & ART assessment',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<HtsPatientIdentity>(
                      initialValue: selectedPatient,
                      decoration: const InputDecoration(labelText: 'Client *', border: OutlineInputBorder()),
                      items: patients
                          .map((p) => DropdownMenuItem(value: p, child: Text('${p.fullName} (${p.folderNumber})')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedPatient = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<HtsReferralReason>(
                      initialValue: reason,
                      decoration: const InputDecoration(labelText: 'Referral Reason *', border: OutlineInputBorder()),
                      items: HtsReferralReason.values
                          .map((r) => DropdownMenuItem(value: r, child: Text(r.label, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => reason = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: destCtrl,
                      decoration: const InputDecoration(labelText: 'Destination Facility *', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Confidential Clinical Notes', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () async {
                        if (selectedPatient == null) return;
                        final newRef = HtsConfidentialReferral(
                          id: 'ref-${DateTime.now().millisecondsSinceEpoch}',
                          sourceFacilityId: widget.facilityId,
                          sourceFacilityName: widget.facilityName,
                          destinationFacilityId: 'fac-health-centre-01',
                          destinationFacilityName: destCtrl.text.trim(),
                          patientId: selectedPatient!.id,
                          clientName: selectedPatient!.fullName,
                          folderNumber: selectedPatient!.folderNumber,
                          sourceEpisodeId: 'ep-adhoc',
                          reason: reason.code,
                          status: HtsReferralStatus.sent.name,
                          clinicalNotes: notesCtrl.text.trim(),
                          referringWorkerName: widget.currentWorkerName,
                          createdAt: DateTime.now(),
                        );
                        await widget.repository.saveReferral(newRef);
                        Navigator.of(ctx).pop();
                        await _loadReferrals();
                      },
                      child: const Text('Issue Referral'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showVerifyReferralModal(HtsConfidentialReferral ref) {
    String decision = 'confirmed';
    final assaySummaryCtrl = TextEditingController(
      text: 'Verified Reactive on Standard Q (Lot SQ-26A) and OraQuick (Lot OQ-26C)',
    );
    final careFolderCtrl = TextEditingController(text: 'ART-HC-${ref.folderNumber}');
    bool linkedCare = true;
    final feedbackCtrl = TextEditingController(
      text: 'Client seen at OPD. Independent confirmatory testing completed. Baseline lab drawn.',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Independent Verification Encounter',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Receiving facility: ${ref.destinationFacilityName}  •  Client: ${ref.clientName}',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    const HtsGuardBanner(
                      title: 'Independent Clinical Verification Mandatory',
                      message:
                          'National SOP: A single reactive screening result from CHPS must be independently verified with confirmatory assays before final diagnostic interpretation and ART initiation.',
                      icon: Icons.verified_user_outlined,
                      color: Colors.indigo,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: decision,
                      decoration: const InputDecoration(labelText: 'Verification Decision *', border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(value: 'confirmed', child: Text('Confirmed HIV Positive')),
                        DropdownMenuItem(value: 'not_confirmed', child: Text('Not Confirmed / Repeat Negative')),
                        DropdownMenuItem(value: 'inconclusive', child: Text('Discordant / Inconclusive (Retest 14d)')),
                        DropdownMenuItem(value: 'onward_referred', child: Text('Referred to PCR Lab / District Hospital')),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => decision = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: assaySummaryCtrl,
                      decoration: const InputDecoration(labelText: 'Verification Assay Summary *', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    if (decision == 'confirmed') ...[
                      if (!widget.canInitiateArt)
                        const HtsGuardBanner(
                          title: 'ART Authorization Gate',
                          message: 'This facility does not hold an authorized ART capability. Client must be linked onward to an accredited ART Centre for regimen initiation.',
                          icon: Icons.lock_outline,
                        ),
                      SwitchListTile(
                        title: const Text('Linked to Comprehensive HIV Care & ART'),
                        value: linkedCare,
                        onChanged: (v) => setModalState(() => linkedCare = v),
                      ),
                      if (linkedCare)
                        TextField(
                          controller: careFolderCtrl,
                          decoration: const InputDecoration(labelText: 'ART / Chronic Care Folder Number', border: OutlineInputBorder()),
                        ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: feedbackCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Feedback to Referring Facility', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () async {
                        final updated = ref.copyWith(
                          status: HtsReferralStatus.verified.name,
                          verificationDecision: decision,
                          verificationAssaySummary: assaySummaryCtrl.text.trim(),
                          careLinkageCompleted: linkedCare,
                          careFolderNumber: careFolderCtrl.text.trim().isEmpty ? null : careFolderCtrl.text.trim(),
                          verifiedByWorkerName: widget.currentWorkerName,
                          verifiedAt: DateTime.now(),
                          feedbackNotes: feedbackCtrl.text.trim(),
                        );
                        await widget.repository.saveReferral(updated);
                        Navigator.of(ctx).pop();
                        await _loadReferrals();
                      },
                      child: const Text('Record Verification & Feedback'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Confidential Referrals',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Closed-loop exchange between CHPS & Health Centre',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _showNewReferralModal,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Referral'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_referrals.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.swap_horiz, size: 48, color: theme.colorScheme.outline),
                  const SizedBox(height: 12),
                  const Text('No active confidential referrals'),
                ],
              ),
            ),
          )
        else
          ..._referrals.map((ref) {
            final isVerified = ref.status == HtsReferralStatus.verified.name;
            final reasonEnum = HtsReferralReasonX.fromCode(ref.reason);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          ref.clientName,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isVerified ? Colors.green.shade100 : Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isVerified ? 'VERIFIED' : 'PENDING VERIFICATION',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              color: isVerified ? Colors.green.shade900 : Colors.blue.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Folder: ${ref.folderNumber}  •  From: ${ref.sourceFacilityName} → To: ${ref.destinationFacilityName}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const Divider(height: 16),
                    Text(
                      'Reason: ${reasonEnum.label}',
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (ref.clinicalNotes != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Notes: ${ref.clinicalNotes}',
                        style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                    if (isVerified) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verification: ${ref.verificationDecision?.toUpperCase()}',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade900, fontSize: 12),
                            ),
                            if (ref.verificationAssaySummary != null)
                              Text('Assays: ${ref.verificationAssaySummary}', style: const TextStyle(fontSize: 11)),
                            if (ref.careFolderNumber != null)
                              Text('ART Folder: ${ref.careFolderNumber}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Issued: ${ref.createdAt.toIso8601String().split('T').first}',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                    ),
                    if (!isVerified) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonal(
                          onPressed: () => _showVerifyReferralModal(ref),
                          child: const Text('Record Verification'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
