import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

import '../../models/onboarding_facility.dart';
import '../../models/onboarding_state.dart';
import '../../models/service_capability_config.dart';
import '../../models/staff_member.dart';
import '../../services/offline_token_file_helper.dart';
import '../../services/onboarding_service.dart';
import '../widgets/onboarding_ui_widgets.dart';

/// The only first-time facility setup flow. Services, regulatory records and
/// staff management deliberately live in Facility Administration after setup.
class FacilityOnboardingWizard extends StatefulWidget {
  final FacilityTier? facilityTier;
  final VoidCallback onCompleted;
  final VoidCallback? onBack;
  final OnboardingFacility? initialFacility;

  const FacilityOnboardingWizard({
    super.key,
    this.facilityTier,
    required this.onCompleted,
    this.onBack,
    this.initialFacility,
  });

  @override
  State<FacilityOnboardingWizard> createState() =>
      _FacilityOnboardingWizardState();
}

class _FacilityOnboardingWizardState extends State<FacilityOnboardingWizard> {
  final _detailsKey = GlobalKey<FormState>();
  final _adminKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _officialId;
  late final TextEditingController _region;
  late final TextEditingController _district;
  late final TextEditingController _subdistrict;
  late final TextEditingController _community;
  final _adminName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _devicePin = TextEditingController();
  int _step = 0;
  bool _saving = false;
  late FacilityTier _tier;
  String _ownership = 'Government';
  late String _facilityId;
  OnboardingFacility? _createdFacility;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFacility;
    _tier = initial?.tier ?? widget.facilityTier ?? FacilityTier.healthCentre;
    _facilityId = initial?.id.isNotEmpty == true ? initial!.id : _uuid();
    _name = TextEditingController(text: initial?.name ?? '');
    _officialId = TextEditingController(text: initial?.identifier ?? '');
    _region = TextEditingController(text: initial?.region ?? '');
    _district = TextEditingController(text: initial?.district ?? '');
    _subdistrict = TextEditingController(text: initial?.subdistrict ?? '');
    _community = TextEditingController(text: initial?.communityOrTown ?? '');
    _ownership = initial?.ownership ?? _ownership;
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _officialId,
      _region,
      _district,
      _subdistrict,
      _community,
      _adminName,
      _username,
      _password,
      _confirmPassword,
      _devicePin
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _continueDetails() {
    if (_detailsKey.currentState!.validate()) setState(() => _step = 1);
  }

  Future<void> _createFacility() async {
    if (!_adminKey.currentState!.validate()) return;
    if (_password.text != _confirmPassword.text) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passwords do not match.')));
      return;
    }
    setState(() => _saving = true);
    final facility = OnboardingFacility(
      id: _facilityId,
      name: _name.text.trim(),
      identifier: _officialId.text.trim(),
      tier: _tier,
      ownership: _ownership,
      region: _region.text.trim(),
      district: _district.text.trim(),
      subdistrict: _subdistrict.text.trim(),
      communityOrTown: _community.text.trim(),
      contactPhone: '',
      contactEmail: '',
    );
    // A device PIN unlocks only local offline storage. Online identity must be
    // handled by the configured cloud identity provider, never by this PIN.
    final admin = StaffMember(
      id: 'admin-$_facilityId',
      name: _adminName.text.trim(),
      username: _username.text.trim(),
      pin: _devicePin.text.trim(),
      professionalRole: StandardRoles.facilityAdmin,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
      isInitialAdmin: true,
    );
    await OnboardingService.instance.setAdminCloudPassword(
      _password.text.trim(),
    );
    await OnboardingService.instance.completeOnboarding(OnboardingState(
      facility: facility,
      initialAdmin: admin,
      enabledServices: ServiceCapabilityCatalog.defaultCapabilitiesFor(_tier),
    ));
    if (!mounted) return;
    setState(() {
      _createdFacility = facility;
      _saving = false;
      _step = 2;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Set up HealthOS'),
          leading: _step == 0 && widget.onBack != null
              ? IconButton(
                  key: const Key('btn_back_from_wizard'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onBack,
                )
              : null,
          bottom: _step < 2
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: LinearProgressIndicator(value: (_step + 1) / 2))
              : null,
        ),
        body: SafeArea(
            child: LayoutBuilder(
                builder: (context, constraints) => Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: 640, minHeight: constraints.maxHeight),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(20, 24, 20,
                              24 + MediaQuery.viewInsetsOf(context).bottom),
                          child: switch (_step) {
                            0 => _details(),
                            1 => _administrator(),
                            _ => _complete()
                          },
                        ),
                      ),
                    ))),
      );

  Widget _header(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(subtitle),
        ]),
      );

  Widget _details() => Form(
      key: _detailsKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header('Facility details',
            'Step 1 of 2. Configure services and regulatory information later in Facility Administration.'),
        OnboardingTextField(
            label: 'Facility name *',
            controller: _name,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Enter the facility name.'
                : null),
        DropdownButtonFormField<FacilityTier>(
            initialValue: _tier,
            isExpanded: true,
            decoration: const InputDecoration(
                labelText: 'Facility type *', border: OutlineInputBorder()),
            items: FacilityTier.values
                .map((type) =>
                    DropdownMenuItem(value: type, child: Text(type.label)))
                .toList(),
            onChanged: (value) => setState(() => _tier = value!)),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
            initialValue: _ownership,
            isExpanded: true,
            decoration: const InputDecoration(
                labelText: 'Ownership *', border: OutlineInputBorder()),
            items: const [
              'Government',
              'CHAG',
              'Private',
              'Faith-based',
              'Other'
            ]
                .map((value) =>
                    DropdownMenuItem(value: value, child: Text(value)))
                .toList(),
            onChanged: (value) => setState(() => _ownership = value!)),
        const SizedBox(height: 16),
        OnboardingTextField(
            label: 'Region *',
            controller: _region,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter the region.' : null),
        OnboardingTextField(
            label: 'District *',
            controller: _district,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter the district.' : null),
        OnboardingTextField(
            label: 'Sub-district *',
            controller: _subdistrict,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Enter the sub-district.'
                : null),
        OnboardingTextField(
            label: 'Community or location *',
            controller: _community,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Enter the community or location.'
                : null),
        OnboardingTextField(
            label: 'Official facility identifier (optional)',
            controller: _officialId,
            helperText:
                'A permanent HealthOS facility ID is generated securely.'),
        OnboardingNavButtons(onNext: _continueDetails, nextLabel: 'Continue'),
      ]));

  Widget _administrator() => Form(
      key: _adminKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header('Administrator account',
            'Step 2 of 2. This administrator can invite staff and approve access.'),
        OnboardingTextField(
            label: 'Administrator name *',
            controller: _adminName,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Enter the administrator name.'
                : null),
        OnboardingTextField(
            label: 'Work username or email *',
            controller: _username,
            keyboardType: TextInputType.emailAddress,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Enter a username or email.'
                : null),
        OnboardingTextField(
            label: 'Account password *',
            controller: _password,
            obscureText: true,
            helperText:
                'Used for online identity sign-in; never replace this with a PIN.',
            validator: (v) => v == null || v.length < 12
                ? 'Use at least 12 characters.'
                : null),
        OnboardingTextField(
            label: 'Confirm password *',
            controller: _confirmPassword,
            obscureText: true,
            validator: (v) =>
                v == null || v.isEmpty ? 'Confirm the password.' : null),
        OnboardingTextField(
            label: 'Offline device unlock PIN *',
            controller: _devicePin,
            obscureText: true,
            keyboardType: TextInputType.number,
            helperText: 'Only for this device while offline.',
            validator: (v) =>
                v == null || v.length < 6 ? 'Use at least 6 digits.' : null),
        OnboardingNavButtons(
            onBack: () => setState(() => _step = 0),
            onNext: _createFacility,
            nextLabel: 'Create facility',
            isSubmitting: _saving),
      ]));

  FacilitySyncResult? _sync;
  OfflineTokenFileBundle? _tokenBundle;
  String? _localHubUrl;
  bool _syncing = false;
  bool _finalising = false;

  Future<void> _finalise() async {
    if (_finalising) return;
    _finalising = true;
    setState(() => _syncing = true);
    // Strict sequence: 1. Show facility code → 2. Sync details to cloud → 3. Auto-download encrypted offline token file → 4. Activate Local LAN Hub Node.
    final result = await OnboardingService.instance.syncFacilityToCloud();
    final bundle =
        await OnboardingService.instance.autoDownloadOfflineTokenFile(
      recipientDeviceSecret: _password.text.trim(),
    );
    final hubUrl = await OnboardingService.instance.activateLocalHubNode();
    if (!mounted) return;
    setState(() {
      _sync = result;
      _tokenBundle = bundle;
      _localHubUrl = hubUrl;
      _createdFacility =
          OnboardingService.instance.facility ?? _createdFacility;
      _syncing = false;
    });
  }

  Widget _statusRow(IconData icon, Color color, String title, String detail,
          {Widget? trailing}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(detail, style: const TextStyle(fontSize: 13)),
              ])),
          if (trailing != null) trailing,
        ]),
      );

  Widget _complete() {
    final facility = _createdFacility!;
    if (_sync == null && !_finalising) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finalise());
    }
    final sync = _sync;
    final bundle = _tokenBundle;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.verified_outlined, size: 52),
      const SizedBox(height: 16),
      _header('Facility ready', facility.name),
      OnboardingCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('1. Facility code',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
              child: SelectableText(facility.displayFacilityCode,
                  key: const Key('facility_code_value'),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1))),
          IconButton(
              tooltip: 'Copy code',
              onPressed: () => Clipboard.setData(
                  ClipboardData(text: facility.displayFacilityCode)),
              icon: const Icon(Icons.copy_outlined)),
          IconButton(
              tooltip: 'Show facility QR',
              onPressed: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Facility code QR',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: 240,
                                  height: 240,
                                  child: QrImageView(
                                      data: facility.displayFacilityCode),
                                ),
                                const SizedBox(height: 16),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Close'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )),
              icon: const Icon(Icons.qr_code_2_outlined)),
        ]),
        const Text(
            'Staff use this code to join. It only locates the facility; every worker still signs in and is approved.',
            style: TextStyle(fontSize: 12)),
        const Divider(height: 28),
        _statusRow(
          _syncing || sync == null
              ? Icons.cloud_sync_outlined
              : sync.isRegistered
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
          sync == null
              ? Colors.grey
              : sync.isRegistered
                  ? Colors.green
                  : Colors.orange,
          '2. Sync details to cloud',
          sync == null ? 'Registering facility…' : sync.message,
          trailing: sync != null && !sync.isRegistered
              ? TextButton(
                  key: const Key('retry_cloud_sync'),
                  onPressed: () {
                    setState(() {
                      _sync = null;
                      _finalising = false;
                    });
                  },
                  child: const Text('Retry'))
              : (sync == null
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null),
        ),
        _statusRow(
          bundle != null
              ? Icons.file_download_done_outlined
              : Icons.hourglass_empty,
          bundle != null ? Colors.green : Colors.grey,
          '3. Encrypted offline token file',
          bundle != null
              ? 'Automatically downloaded (${bundle.suggestedFilename}). Keep this encrypted file safe to sign in and restore your details on a new device when offline.'
              : 'Generating & downloading encrypted token file…',
          trailing: bundle != null
              ? OutlinedButton.icon(
                  key: const Key('download_offline_token'),
                  onPressed: () =>
                      OfflineTokenFileHelper.downloadBundle(bundle),
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Download File'),
                )
              : null,
        ),
        _statusRow(
          Icons.router_outlined,
          Colors.teal,
          '4. Local Facility Hub Node (Offline Wi-Fi / LAN)',
          'Node active at ${_localHubUrl ?? facility.displayHubAddress} • Pairing code: ${facility.displayPairingCode}. Other workstations on the same Wi-Fi connect here without internet.',
          trailing: IconButton(
            key: const Key('copy_local_hub_url'),
            tooltip: 'Copy local node address',
            onPressed: () => Clipboard.setData(
              ClipboardData(text: _localHubUrl ?? facility.displayHubAddress),
            ),
            icon: const Icon(Icons.copy_outlined, size: 18),
          ),
        ),
      ])),
      OnboardingNavButtons(
          onNext: widget.onCompleted,
          isSubmitting: _syncing,
          nextLabel: 'Open dashboard'),
    ]);
  }
}
