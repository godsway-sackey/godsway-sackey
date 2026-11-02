import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import '../../healthos_onboarding.dart';

/// Screen allowing a frontline health worker to connect to an existing facility
/// by entering a facility code, invitation link, or QR token, and either claiming
/// an invitation or requesting staff membership for administrator approval.
class JoinFacilityScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<StaffMember>? onJoined;

  const JoinFacilityScreen({
    super.key,
    required this.onBack,
    this.onJoined,
  });

  @override
  State<JoinFacilityScreen> createState() => _JoinFacilityScreenState();
}

class _JoinFacilityScreenState extends State<JoinFacilityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _pinController = TextEditingController();
  final _deviceController = TextEditingController(text: 'Frontline Tablet');

  String _selectedRole = 'Community Health Nurse';
  bool _isResolving = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;
  OnboardingFacility? _resolvedFacility;
  StaffInvitation? _matchedInvitation;

  final List<String> _roles = [
    'Community Health Nurse',
    'Staff Midwife',
    'Medical Officer / PA',
    'Pharmacist / Dispensing Tech',
    'Laboratory Technician',
    'Health Information Officer',
    'Facility Administrator',
  ];

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    _pinController.dispose();
    _deviceController.dispose();
    super.dispose();
  }

  void _resolveFacility() {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
      _isResolving = true;
    });

    final input = _codeController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _isResolving = false;
        _errorMessage =
            'Please enter a facility code, invitation token, or link.';
      });
      return;
    }

    // Check if input contains an invitation token
    String cleanToken = input;
    if (input.contains('token=')) {
      cleanToken = Uri.tryParse(input)?.queryParameters['token'] ?? input;
    }

    final matchedInvite =
        OnboardingService.instance.validateInvitation(cleanToken);
    final currentFac = OnboardingService.instance.facility;

    // Check against configured facility or token
    if (matchedInvite != null) {
      setState(() {
        _matchedInvitation = matchedInvite;
        _resolvedFacility = currentFac;
        _selectedRole = matchedInvite.targetRole;
        _isResolving = false;
      });
      return;
    }

    if (currentFac != null) {
      final codeMatches =
          input.toUpperCase() == currentFac.displayFacilityCode ||
              input.toLowerCase() == currentFac.id.toLowerCase() ||
              input.toLowerCase() == currentFac.identifier.toLowerCase();

      if (codeMatches || input.startsWith('HC-') || input.startsWith('CHPS-')) {
        setState(() {
          _resolvedFacility = currentFac;
          _isResolving = false;
        });
        return;
      }
    }

    // Fallback simulated resolved facility if matching code pattern
    if (input.toUpperCase().startsWith('HC-') ||
        input.toUpperCase().startsWith('CHPS-')) {
      final isChps = input.toUpperCase().startsWith('CHPS-');
      setState(() {
        _resolvedFacility = OnboardingFacility(
          id: 'fac-${input.toLowerCase()}',
          name: isChps ? 'Community CHPS Compound' : 'District Health Centre',
          identifier: input.toUpperCase(),
          tier: isChps ? FacilityTier.chpsCompound : FacilityTier.healthCentre,
          region: 'Greater Accra',
          district: 'Accra Metro',
          subdistrict: 'Central',
          communityOrTown: 'Town Center',
          contactPhone: '0302000000',
          contactEmail: 'facility@healthos.gh',
          facilityCode: input.toUpperCase(),
          isOnboarded: true,
        );
        _isResolving = false;
      });
    } else {
      setState(() {
        _isResolving = false;
        _errorMessage =
            'Facility could not be located. Check the facility code or invitation link and verify your network connection.';
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_resolvedFacility == null) {
      setState(() => _errorMessage = 'Please verify the facility first.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final deviceFingerprint =
          'FP-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).toUpperCase()}';

      if (_matchedInvitation != null) {
        // Direct Join through valid invitation
        final adminWorker = OnboardingService.instance.staff
                .where((s) => s.isAdmin)
                .firstOrNull ??
            const StaffMember(
              id: 'system-admin',
              name: 'Facility Administrator',
              username: 'admin',
              pin: '000000',
              professionalRole: 'Facility In-Charge',
              permissions: {'*'},
              isActive: true,
              isInitialAdmin: true,
            );

        final newStaff = StaffMember(
          id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
          name: _nameController.text.trim(),
          username: _usernameController.text.trim(),
          pin: _pinController.text.trim(),
          professionalRole: _selectedRole,
          permissions: _matchedInvitation!.permissions,
          isActive: true,
          isInitialAdmin: false,
        );

        await OnboardingService.instance
            .addStaffMember(newStaff, requester: adminWorker);
        await OnboardingService.instance.enrollDevice(
          EnrolledDevice(
            id: 'dev-${DateTime.now().millisecondsSinceEpoch}',
            facilityId: _resolvedFacility!.id,
            principalId: newStaff.id,
            deviceFingerprint: deviceFingerprint,
            displayName: _deviceController.text.trim(),
            roleName: _selectedRole,
            platform: 'Frontline Device',
            enrolledAt: DateTime.now(),
            lastSeenAt: DateTime.now(),
          ),
          requester: adminWorker,
        );

        setState(() {
          _isSubmitting = false;
          _successMessage = 'Successfully joined ${_resolvedFacility!.name}!';
        });

        widget.onJoined?.call(newStaff);
      } else {
        // Submit Membership Request for Admin Approval
        final req = StaffMembershipRequest(
          id: 'req-${DateTime.now().millisecondsSinceEpoch}',
          facilityId: _resolvedFacility!.id,
          applicantName: _nameController.text.trim(),
          username: _usernameController.text.trim(),
          pin: _pinController.text.trim(),
          requestedRole: _selectedRole,
          deviceFingerprint: deviceFingerprint,
          deviceDisplayName: _deviceController.text.trim(),
          requestedAt: DateTime.now(),
        );

        await OnboardingService.instance.submitMembershipRequest(req);

        setState(() {
          _isSubmitting = false;
          _successMessage =
              'Membership request submitted for ${_resolvedFacility!.name}. Your facility administrator will review and approve your account and device before access is granted.';
        });
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Join a Facility'),
        leading: IconButton(
          key: const Key('btn_back_join_facility'),
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Info Card
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                            color: theme.dividerColor.withValues(alpha: 0.2)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline,
                                color: theme.colorScheme.primary, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'A facility code or invitation link connects your device to the facility directory. Clinical access is granted only after your identity and role are authorised by the facility administrator.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? Colors.white70
                                      : const Color(0xFF475569),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Step 1: Locate Facility
                    Text(
                      '1. Enter Facility Locator',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('input_facility_code'),
                            controller: _codeController,
                            decoration: const InputDecoration(
                              labelText: 'Facility Code or Invitation Link',
                              hintText: 'e.g. HC-8K42-M7 or paste link',
                              prefixIcon: Icon(Icons.qr_code),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton(
                          key: const Key('btn_verify_facility_code'),
                          onPressed: _isResolving ? null : _resolveFacility,
                          child: _isResolving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Verify'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Resolved Facility Card Preview
                    if (_resolvedFacility != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.check_circle_outline,
                                    color: theme.colorScheme.primary, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _resolvedFacility!.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_resolvedFacility!.tier.name} • ${_resolvedFacility!.district}, ${_resolvedFacility!.region}',
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Code: ${_resolvedFacility!.displayFacilityCode}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            if (_matchedInvitation != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Valid Invitation Token: pre-approved as ${_matchedInvitation!.targetRole}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Step 2: Staff Details
                      Text(
                        '2. Frontline Staff Credentials',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('input_join_staff_name'),
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name *',
                          hintText: 'e.g. Ama Mensah',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Full name is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('input_join_username'),
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Desired Username *',
                          hintText: 'e.g. ama.mensah',
                          prefixIcon: Icon(Icons.alternate_email),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Username is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('input_join_pin'),
                        controller: _pinController,
                        obscureText: true,
                        maxLength: 6,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '6-Digit Access PIN *',
                          hintText: '••••••',
                          prefixIcon: Icon(Icons.pin_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty)
                            return 'PIN is required';
                          if (v.trim().length != 6)
                            return 'PIN must be exactly 6 digits';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: const Key('input_join_role'),
                        initialValue: _selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Clinical / Professional Role *',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        items: _roles
                            .map((r) =>
                                DropdownMenuItem(value: r, child: Text(r)))
                            .toList(),
                        onChanged: _matchedInvitation != null
                            ? null
                            : (val) {
                                if (val != null)
                                  setState(() => _selectedRole = val);
                              },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('input_join_device_name'),
                        controller: _deviceController,
                        decoration: const InputDecoration(
                          labelText: 'This Device Name *',
                          hintText: 'e.g. OPD Tablet 1 or Samsung Galaxy',
                          prefixIcon: Icon(Icons.devices_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Device name is required'
                            : null,
                      ),
                      const SizedBox(height: 24),

                      // Submit Button
                      FilledButton(
                        key: const Key('btn_submit_join_request'),
                        onPressed: _isSubmitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(_matchedInvitation != null
                                ? 'Claim Invitation & Open Facility'
                                : 'Submit Membership Request'),
                      ),
                    ],

                    // Messages
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: Colors.red, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (_successMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline,
                                color: Colors.green, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _successMessage!,
                                style: const TextStyle(
                                    color: Colors.green, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
