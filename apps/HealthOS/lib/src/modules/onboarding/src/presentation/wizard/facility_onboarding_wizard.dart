import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

import '../../models/onboarding_facility.dart';
import '../../models/onboarding_state.dart';
import '../../models/service_capability_config.dart';
import '../../models/staff_member.dart';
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
        _header('Create a facility',
            'Step 1 of 2. Enter only the basics. More details can be added later in Facility Administration.'),
        OnboardingTextField(
          label: 'Facility name *',
          controller: _name,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Enter the facility name.'
              : null,
        ),
        DropdownButtonFormField<FacilityTier>(
          initialValue: _tier,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Facility type *', border: OutlineInputBorder()),
          items: FacilityTier.values.map((type) =>
            DropdownMenuItem(value: type, child: Text(type.label))).toList(),
          onChanged: (value) {
            if (value != null) setState(() => _tier = value);
          },
        ),
        const SizedBox(height: 18),
        const Text(
          'No internet or cloud account is required to create this local facility. '
          'Staff, optional network sharing and backups can be configured later.',
          style: TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 18),
        OnboardingNavButtons(onNext: _continueDetails, nextLabel: 'Continue'),
      ]));

  Widget _administrator() => Form(
      key: _adminKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _header('Local administrator',
            'Step 2 of 2. Create the first authorised user for this device. Staff can be invited later.'),
        OnboardingTextField(
          label: 'Administrator name *',
          controller: _adminName,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Enter the administrator name.'
              : null,
        ),
        OnboardingTextField(
          label: 'Username *',
          controller: _username,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Enter a username.'
              : null,
        ),
        OnboardingTextField(
          label: 'Offline device unlock PIN *',
          controller: _devicePin,
          obscureText: true,
          keyboardType: TextInputType.number,
          helperText: 'Six or more digits. This unlocks only this device, not another staff member’s account.',
          validator: (value) => value == null ||
                  !RegExp(r'^\d{6,}$').hasMatch(value)
              ? 'Use at least 6 digits.'
              : null,
        ),
        const SizedBox(height: 10),
        const Text(
          'If you later purchase paid modules, the owner-issued licence is activated separately. '
          'Creating a local administrator does not unlock a paid feature.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 18),
        OnboardingNavButtons(
          onBack: () => setState(() => _step = 0),
          onNext: _createFacility,
          nextLabel: 'Create facility',
          isSubmitting: _saving,
        ),
      ]));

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.verified_outlined, size: 52),
        const SizedBox(height: 16),
        _header('Facility ready on this device', facility.name),
        OnboardingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Facility reference',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: SelectableText(
                    facility.displayFacilityCode,
                    key: const Key('facility_code_value'),
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy facility reference',
                  onPressed: () => Clipboard.setData(
                    ClipboardData(text: facility.displayFacilityCode)),
                  icon: const Icon(Icons.copy_outlined),
                ),
                IconButton(
                  tooltip: 'Show facility reference QR',
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => Dialog(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text('Facility reference only'),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: 220,
                            height: 220,
                            child: QrImageView(data: facility.displayFacilityCode),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Close'),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_2_outlined),
                ),
              ]),
              const Text(
                'This reference identifies the facility. It is not a pairing invitation or a licence.',
                style: TextStyle(fontSize: 12),
              ),
              const Divider(height: 28),
              _statusRow(
                Icons.offline_bolt_outlined,
                Colors.green,
                'Local setup complete',
                'The facility and administrator are configured on this device. '
                    'You can continue without registering online.',
              ),
              _statusRow(
                Icons.router_outlined,
                Colors.orange,
                'Local network sharing not connected',
                'A verified node and approved staff invitations are needed before '
                    'records can be shared with other devices. No network address '
                    'or pairing code has been generated.',
              ),
              _statusRow(
                Icons.cloud_off_outlined,
                Colors.grey,
                'Cloud services optional',
                'Remote backup and paid modules can be arranged later. '
                    'No cloud registration or upload was performed.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OnboardingNavButtons(
          onNext: widget.onCompleted,
          nextLabel: 'Open dashboard',
        ),
      ],
    );
  }
}
