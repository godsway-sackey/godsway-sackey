import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:health_centre_app/src/modules/client_portal/main.dart'
    show browserLocalGet, browserLocalSet;

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/data/local_storage_adapter.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../core/security/facility_oidc_service.dart';
import '../../../core/security/signed_licence_service.dart';

enum ClinicalEntryMode { signIn, joinFacility, setupFacility }

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final VoidCallback? onBack;
  final bool initialOfflineTokenMode;
  final bool hasEnrolledFacility;
  final ClinicalEntryMode entryMode;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.onBack,
    this.initialOfflineTokenMode = false,
    this.hasEnrolledFacility = false,
    this.entryMode = ClinicalEntryMode.signIn,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _oidcInvitationCtrl = TextEditingController();
  final _firebaseEmailCtrl = TextEditingController();
  final _firebasePasswordCtrl = TextEditingController();
  final _offlinePinCtrl = TextEditingController();
  final _offlinePinConfirmationCtrl = TextEditingController();
  final _oidcService = FacilityOidcService.shared;

  bool _showOfflineTokenScreen = false;
  bool _showOnlineSignIn = false;
  bool _obscurePassword = true;
  bool _obscureOfflinePin = true;
  bool _submitting = false;
  String? _error;
  OfflineTokenFileBundle? _verifiedBundle;
  FacilityOidcSession? _oidcSession;
  List<FacilityMembership> _oidcMemberships = const [];
  FacilityMembership? _selectedOidcMembership;

  @override
  void initState() {
    super.initState();
    _showOfflineTokenScreen = widget.initialOfflineTokenMode;
    final verifiedSession = _oidcService.activeSession;
    if (verifiedSession != null &&
        verifiedSession.expiresAt.isAfter(DateTime.now().toUtc())) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final memberships = await _oidcService.memberships(verifiedSession);
          if (mounted)
            setState(() {
              _oidcSession = verifiedSession;
              _oidcMemberships = memberships;
              _selectedOidcMembership =
                  memberships.length == 1 ? memberships.single : null;
            });
        } catch (e) {
          if (mounted)
            setState(() => _error =
                'The verified facility session could not be restored: $e');
        }
      });
    }
    if (kIsWeb) {
      final token = Uri.base.queryParameters['invitation_token'] ??
          Uri.base.queryParameters['invitation'];
      if (token != null && token.isNotEmpty) {
        _oidcInvitationCtrl.text = token;
      }
    }
    if (widget.hasEnrolledFacility) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final workers =
              await HealthCentreLocalStore.instance.workers.getWorkers();
          if (workers.isNotEmpty && mounted && _usernameCtrl.text.isEmpty) {
            setState(() {
              _usernameCtrl.text = workers.first.username;
            });
          }
        } catch (_) {}
      });
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _oidcInvitationCtrl.dispose();
    _firebaseEmailCtrl.dispose();
    _firebasePasswordCtrl.dispose();
    _offlinePinCtrl.dispose();
    _offlinePinConfirmationCtrl.dispose();
    super.dispose();
  }

  List<WorkerPermission> _permissionsForRole(String role) {
    final lower = role.toLowerCase();
    if (lower.contains('admin') || lower.contains('in-charge')) {
      return WorkerPermission.values;
    }
    switch (role) {
      case 'Facility In-Charge / Administrator':
      case 'Facility Administrator':
        return WorkerPermission.values;
      case 'Physician Assistant (PA)':
      case 'Medical Officer':
        return const [
          WorkerPermission.patientRead,
          WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite,
          WorkerPermission.maternalWrite,
          WorkerPermission.childHealthWrite,
          WorkerPermission.screeningWrite,
          WorkerPermission.stockDispense,
          WorkerPermission.nhisPrepare,
          WorkerPermission.reportsRead,
        ];
      case 'Midwife':
        return const [
          WorkerPermission.patientRead,
          WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite,
          WorkerPermission.maternalWrite,
          WorkerPermission.childHealthWrite,
          WorkerPermission.screeningWrite,
          WorkerPermission.stockDispense,
          WorkerPermission.reportsRead,
        ];
      case 'Pharmacy / Dispensing Technician':
        return const [
          WorkerPermission.patientRead,
          WorkerPermission.stockManage,
          WorkerPermission.stockDispense,
          WorkerPermission.reportsRead,
        ];
      case 'Records / Health Information Officer':
        return const [
          WorkerPermission.patientRead,
          WorkerPermission.patientWrite,
          WorkerPermission.nhisPrepare,
          WorkerPermission.reportsRead,
        ];
      case 'Staff Nurse':
      default:
        return const [
          WorkerPermission.patientRead,
          WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite,
          WorkerPermission.maternalWrite,
          WorkerPermission.childHealthWrite,
          WorkerPermission.screeningWrite,
          WorkerPermission.stockDispense,
          WorkerPermission.reportsRead,
        ];
    }
  }

  Future<void> _syncWorkerToOnboarding(Worker worker, {String? rawPin}) async {
    await OnboardingService.instance.syncActiveWorker(
      id: worker.id,
      name: worker.displayName,
      username: worker.username,
      role: worker.role,
      permissions: {
        ...worker.permissions.map((p) => p.value),
        if (worker.isAdmin) ...{
          'facility.manage',
          'facility.write',
          'facility.admin',
          'staff.manage',
        },
      },
      isInitialAdmin: worker.isAdmin,
    );
    if (rawPin != null && rawPin.isNotEmpty) {
      await OnboardingService.instance.setAdminCloudPassword(rawPin);
    }
  }

  Future<Worker?> _tryLocalAuthenticate(
      String username, String password) async {
    final cleanUser = username.trim().toLowerCase();
    final cleanPass = password.trim();

    // 1. Check HealthCentreLocalStore workers
    final direct = await HealthCentreLocalStore.instance.workers.authenticate(
      cleanUser,
      cleanPass,
    );
    if (direct != null) return direct;

    // 2. Check OnboardingService staff or admin cloud password
    final adminPass = OnboardingService.instance.adminCloudPassword;
    for (final staff in OnboardingService.instance.staff) {
      if (staff.username.trim().toLowerCase() == cleanUser) {
        final matchesPin = staff.pin.trim() == cleanPass;
        final matchesAdminPass =
            staff.isAdmin && adminPass != null && adminPass.trim() == cleanPass;
        if (matchesPin || matchesAdminPass) {
          final worker = Worker(
            id: staff.id,
            displayName: staff.name,
            username: staff.username,
            pinHash: Worker.hashPin(cleanPass),
            role: staff.professionalRole,
            permissions: _permissionsForRole(staff.professionalRole),
          );
          await HealthCentreLocalStore.instance.workers.saveWorker(worker);
          await HealthCentreLocalStore.instance.workers.setActiveWorker(worker);
          return worker;
        }
      }
    }
    return null;
  }

  Future<void> _unlockEnrolledStation() async {
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _error = 'Please enter your username and password.';
      });
      return;
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    try {
      // A station PIN only unlocks a worker already persisted on this device.
      // It never contacts the legacy cloud-PIN endpoint or creates privileges.
      final localWorker = await _tryLocalAuthenticate(username, password);
      if (localWorker != null) {
        await _syncWorkerToOnboarding(localWorker, rawPin: password);
        if (mounted) {
          setState(() => _submitting = false);
          widget.onLoginSuccess();
        }
        return;
      }
      if (mounted) {
        setState(() {
          _submitting = false;
          _error =
              'This station is not enrolled for that local username and PIN. Sign in with your approved identity to enrol it, or restore its encrypted .healthos file.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = error.toString().replaceFirst('StateError: ', '');
        });
      }
    }
  }

  Future<void> _beginOidcSignIn() async {
    if (!_oidcService.canAuthenticate) {
      setState(() => _error =
          'Approved online sign-in is not configured in this release. Build misconfiguration: missing Firebase configuration.');
      return;
    }
    setState(() {
      _error = null;
      _submitting = true;
    });
    try {
      final session = await _oidcService.authenticateWithEmail(
        email: _firebaseEmailCtrl.text.trim(),
        password: _firebasePasswordCtrl.text,
      );
      final memberships = await _oidcService.memberships(session);
      if (!mounted) return;
      setState(() {
        _oidcSession = session;
        _oidcMemberships = memberships;
        _selectedOidcMembership =
            memberships.length == 1 ? memberships.single : null;
        _submitting = false;
      });
      // Invitation URLs originate from Client Portal. Bind the one-time token
      // to this verified OIDC subject before offering station enrolment.
      if (_oidcInvitationCtrl.text.trim().isNotEmpty) {
        await _claimOidcInvitation();
      }
    } catch (error) {
      if (mounted)
        setState(() {
          _submitting = false;
          _error = error.toString().replaceFirst('StateError: ', '');
        });
    }
  }

  Future<void> _registerFirebaseEmail() async {
    if (!_oidcService.canAuthenticate) {
      setState(() => _error =
          'Approved online sign-in is not configured in this release. Build misconfiguration: missing Firebase configuration.');
      return;
    }
    if (_firebaseEmailCtrl.text.trim().isEmpty ||
        _firebasePasswordCtrl.text.length < 8) {
      setState(() => _error =
          'Enter your email and a password of at least eight characters.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _oidcService.registerWithFirebaseEmail(
        email: _firebaseEmailCtrl.text.trim(),
        password: _firebasePasswordCtrl.text,
      );
      if (mounted)
        setState(() => _error =
            'Verification email sent. Open the email link, then sign in again.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('StateError: ', ''));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetFirebasePassword() async {
    if (!_oidcService.canAuthenticate) {
      setState(() => _error =
          'Approved online sign-in is not configured in this release. Build misconfiguration: missing Firebase configuration.');
      return;
    }
    if (!_firebaseEmailCtrl.text.contains('@')) {
      setState(() => _error = 'Enter your email address first.');
      return;
    }
    try {
      await _oidcService.sendPasswordReset(_firebaseEmailCtrl.text.trim());
      if (mounted)
        setState(() => _error =
            'If this account exists, password-reset instructions have been sent to your email.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('StateError: ', ''));
    }
  }

  Future<void> _claimOidcInvitation() async {
    final session = _oidcSession;
    final token = _oidcInvitationCtrl.text.trim();
    if (session == null || token.isEmpty) {
      setState(() => _error =
          'Enter the invitation token issued for this verified identity.');
      return;
    }
    setState(() {
      _error = null;
      _submitting = true;
    });
    try {
      await _oidcService.claimInvitation(session, token);
      final memberships = await _oidcService.memberships(session);
      if (!mounted) return;
      setState(() {
        _oidcMemberships = memberships;
        _selectedOidcMembership =
            memberships.length == 1 ? memberships.single : null;
        _submitting = false;
      });
    } catch (error) {
      if (mounted)
        setState(() {
          _submitting = false;
          _error = error.toString().replaceFirst('StateError: ', '');
        });
    }
  }

  /// Register a new facility only after Firebase identity has been verified.
  /// Server-side D1 determines the resulting role and facility permissions.
  /// Uses a dedicated routed full-page form screen per AGENTS.md rule 1 (NO MODAL FORMS).
  Future<void> _openFacilityCreationDialog() async {
    final session = _oidcSession;
    if (session == null || !mounted) return;

    final memberships = await Navigator.push<List<FacilityMembership>>(
      context,
      MaterialPageRoute(
        builder: (context) => _FacilityCreationPage(
          oidcService: _oidcService,
          session: session,
        ),
      ),
    );

    if (memberships != null && mounted) {
      setState(() {
        _oidcMemberships = memberships;
        _selectedOidcMembership =
            memberships.length == 1 ? memberships.single : null;
        _error = null;
      });
    }
  }

  List<WorkerPermission> _oidcPermissions(Set<String> granted) {
    const mapping = <String, WorkerPermission>{
      'facility.write': WorkerPermission.facilityManage,
      'patient.read': WorkerPermission.patientRead,
      'patient.write': WorkerPermission.patientWrite,
      'encounter.write': WorkerPermission.encounterWrite,
      'maternal.write': WorkerPermission.maternalWrite,
      'delivery.write': WorkerPermission.deliveryWrite,
      'child_health.write': WorkerPermission.childHealthWrite,
      'screening.write': WorkerPermission.screeningWrite,
      'stores.read': WorkerPermission.stockManage,
      'stores.write': WorkerPermission.stockManage,
      'stock.dispense': WorkerPermission.stockDispense,
      'nhis.prepare': WorkerPermission.nhisPrepare,
      'reports.read': WorkerPermission.reportsRead,
    };
    return granted
        .map((permission) => mapping[permission])
        .whereType<WorkerPermission>()
        .toSet()
        .toList(growable: false);
  }

  Future<void> _completeOidcEnrollment() async {
    final session = _oidcSession;
    final membership = _selectedOidcMembership;
    final pin = _offlinePinCtrl.text.trim();
    if (session == null || membership == null) return;
    if (pin.length < 6 || pin != _offlinePinConfirmationCtrl.text.trim()) {
      setState(() => _error =
          'Choose and confirm a local unlock PIN of at least 6 characters.');
      return;
    }
    setState(() {
      _error = null;
      _submitting = true;
    });
    try {
      // Native commercial builds verify the signed, facility-bound control-
      // plane licence BEFORE creating an offline device worker or database
      // enrolment. Existing pilot builds keep this gated until a safe
      // read/export-only expired state and production key distribution are
      // verified, avoiding accidental lockout of real facility data.
      if (healthOsSignedLicenceEnforcement) {
        await HealthOsSignedLicenceService().activateForFacility(
          session: session,
          facilityId: membership.id,
        );
      }
      final existing =
          await HealthCentreLocalStore.instance.facility.getFacility();
      if (existing != null && existing.id != membership.id) {
        throw StateError(
            'This station is already enrolled to another facility. Restore the correct encrypted .healthos file or contact an administrator.');
      }
      final facility = Facility(
        id: membership.id,
        name: membership.displayName,
        district: membership.district ?? '',
        subdistrict: membership.subdistrict ?? '',
        community: membership.community ?? '',
        facilityType: membership.facilityType,
        evaluationMode: false,
        licenceEvidence: 'OIDC-enrolled control-plane facility',
        // Service capability is not inferred from an identity token.
        capabilities: const FacilityCapabilities(
          // Community patient registration and OPD remain available
          // indefinitely after verified facility membership and licence.
          opd: true,
          diagnostics: false,
          anc: false,
          pnc: false,
          cwc: false,
          immunisation: false,
          familyPlanning: false,
          authorisedDelivery: false,
          observationBeds: false,
          nhisClaims: false,
        ),
        createdAt: DateTime.now(),
      );
      await HealthCentreLocalStore.instance.facility.saveFacility(facility);
      final isAdmin = membership.roleCode == 'facility_admin';
      final worker = Worker(
        id: session.subject,
        displayName:
            isAdmin ? 'Facility administrator' : 'Verified clinical staff',
        username: session.subject,
        pinHash: Worker.hashPin(pin),
        role: isAdmin ? 'Facility Administrator' : 'Clinical Staff',
        permissions: _oidcPermissions(membership.permissions),
      );
      await HealthCentreLocalStore.instance.workers.saveWorker(worker);
      await HealthCentreLocalStore.instance.workers.setActiveWorker(worker);
      // Keep the legacy/local governance workspace in lockstep with the
      // production OIDC membership. Without this hydration the app can open
      // with a local worker while Facility Administration still reports that
      // no facility is configured.
      final tier = membership.facilityType == 'HEALTH_CENTRE'
          ? FacilityTier.healthCentre
          : FacilityTier.chpsCompound;
      final onboardingFacility = OnboardingFacility(
        id: membership.id,
        name: membership.displayName,
        identifier: membership.id,
        tier: tier,
        region: '',
        district: membership.district ?? '',
        subdistrict: membership.subdistrict ?? '',
        communityOrTown: membership.community ?? '',
        contactPhone: '',
        contactEmail: '',
        isOnboarded: true,
        isCloudRegistered: true,
        cloudUrl: _oidcService
            .configurationEndpoint('/v1/facilities/${membership.id}')
            .toString(),
      );
      await OnboardingService.instance.completeOnboarding(
        OnboardingState(
          facility: onboardingFacility,
          initialAdmin: StaffMember(
            id: worker.id,
            name: worker.displayName,
            username: worker.username,
            pin: pin,
            professionalRole: worker.role,
            permissions: {
              ...membership.permissions,
              if (isAdmin) ...{
                'facility.manage',
                'facility.write',
                'facility.admin',
                'staff.manage',
              },
            },
            isInitialAdmin: isAdmin,
          ),
        ),
      );
      await _syncWorkerToOnboarding(worker, rawPin: pin);
      if (mounted) {
        setState(() => _submitting = false);
        widget.onLoginSuccess();
      }
    } catch (error) {
      if (mounted)
        setState(() {
          _submitting = false;
          _error = error.toString().replaceFirst('StateError: ', '');
        });
    }
  }

  Future<void> _uploadAndRestoreEncryptedTokenFile() async {
    setState(() {
      _error = null;
      _submitting = true;
    });

    try {
      // A portable clinical-store invitation is intentionally disabled until
      // the control plane can issue a recipient-device public-key entitlement
      // and verify revocation. Never accept the legacy self-contained token.
      if (!await _hasVerifiedDeviceEntitlement()) {
        throw StateError(
          'Offline device-file import is not available until this device has a verified, administrator-approved entitlement.',
        );
      }
      final bundle = await OfflineTokenFileHelper.pickAndDecryptBundle(
        recipientDeviceSecret: '',
      );
      if (bundle == null) {
        if (mounted) setState(() => _submitting = false);
        return;
      }

      final token = bundle.parsedToken;

      // 1. Restore facility in HealthCentreLocalStore
      final fac = Facility(
        id: token.facilityId,
        name: token.facilityName,
        district: token.district.isNotEmpty ? token.district : 'Nkwanta South',
        community: token.community.isNotEmpty ? token.community : 'Nkwanta',
        facilityType: token.facilityType,
        evaluationMode: false,
        licenceEvidence:
            'OFFLINE_ENROLLED — restored from encrypted token file',
        capabilities: FacilityCapabilities(
          authorisedDelivery: token.capabilities.contains('delivery'),
          nhisClaims: token.capabilities.contains('nhis'),
        ),
        createdAt: token.issuedAt,
      );
      await HealthCentreLocalStore.instance.facility.saveFacility(fac);

      // 2. Restore OnboardingService state if needed
      if (OnboardingService.instance.facility == null) {
        final tier = token.facilityType == 'CHPS_COMPOUND'
            ? FacilityTier.chpsCompound
            : FacilityTier.healthCentre;
        final onbFac = bundle.facilityJson != null
            ? OnboardingFacility.fromJson(bundle.facilityJson!)
            : OnboardingFacility(
                id: token.facilityId,
                name: token.facilityName,
                identifier: bundle.facilityCode,
                facilityCode: bundle.facilityCode,
                tier: tier,
                region: 'Oti',
                district: fac.district,
                subdistrict: fac.community,
                communityOrTown: fac.community,
                contactPhone: '',
                contactEmail: '',
                isOnboarded: true,
              );
        final isTokenAdmin = token.workerRole.toLowerCase().contains('admin') ||
            token.workerPermissions.contains('*') ||
            token.workerPermissions.contains('facility.admin');
        final staff = bundle.staffJson != null
            ? StaffMember.fromJson(bundle.staffJson!)
            : StaffMember(
                id: token.workerId,
                name: token.workerName,
                username: token.workerUsername,
                pin: '000000',
                professionalRole: token.workerRole,
                permissions: token.workerPermissions.toSet(),
                isInitialAdmin: isTokenAdmin,
              );
        await OnboardingService.instance.completeOnboarding(
          OnboardingState(
            facility: onbFac,
            initialAdmin: staff,
            enabledServices:
                ServiceCapabilityCatalog.defaultCapabilitiesFor(tier),
          ),
        );
      }

      // 3. Restore clinical/local store snapshot if included in the encrypted file
      if (bundle.storeSnapshot != null && bundle.storeSnapshot!.isNotEmpty) {
        await HealthCentreLocalStore.instance
            .importStoreSnapshot(bundle.storeSnapshot!);
      }

      // 4. Restore worker & cryptographic facility key material
      final isWorkerAdmin = token.workerRole.toLowerCase().contains('admin') ||
          token.workerPermissions.contains('*') ||
          token.workerPermissions.contains('facility.admin');
      final worker = Worker(
        id: token.workerId,
        displayName: token.workerName,
        username: token.workerUsername,
        pinHash: token.workerPinHash,
        role: token.workerRole,
        permissions: isWorkerAdmin
            ? WorkerPermission.values
            : _permissionsForRole(token.workerRole),
      );
      await HealthCentreLocalStore.instance.workers.saveWorker(worker);
      await HealthCentreLocalStore.instance.workers.setActiveWorker(worker);
      await _syncWorkerToOnboarding(worker);
      await OnboardingService.instance.enrollDevice(
        EnrolledDevice(
          id: 'dev-${token.workerId}',
          facilityId: token.facilityId,
          principalId: token.workerId,
          displayName: '${token.workerName} Workstation',
          platform: 'HealthOS Workstation',
          roleName: token.workerRole,
          deviceFingerprint:
              'FP-${token.workerUsername.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '')}',
          enrolledAt: DateTime.now(),
          lastSeenAt: DateTime.now(),
        ),
      );
      LocalStorageAdapter.setFacilityKeyMaterial(token.facilityKeyBase64);

      if (mounted) {
        setState(() {
          _verifiedBundle = bundle;
          _submitting = false;
        });
        widget.onLoginSuccess();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e
              .toString()
              .replaceFirst('StateError: ', '')
              .replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  Future<bool> _hasVerifiedDeviceEntitlement() async => false;

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: brand.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(GSSpacing.lg),
              shrinkWrap: true,
              children: [
                if (_showOfflineTokenScreen)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      key: const Key('btn_back_from_offline_token'),
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => setState(() {
                        _showOfflineTokenScreen = false;
                        _error = null;
                      }),
                    ),
                  )
                else if (widget.onBack != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      key: const Key('btn_back_to_first_launch'),
                      icon: const Icon(Icons.arrow_back),
                      onPressed: widget.onBack,
                    ),
                  ),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: brand.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _showOfflineTokenScreen
                          ? Icons.enhanced_encryption_outlined
                          : Icons.local_hospital,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                Center(
                  child: Text(
                    _showOfflineTokenScreen
                        ? 'Offline Device Access'
                        : widget.entryMode == ClinicalEntryMode.joinFacility
                            ? 'Join a Facility'
                            : widget.entryMode ==
                                    ClinicalEntryMode.setupFacility
                                ? 'Set Up a New Facility'
                                : 'HealthOS — Verified Staff Access',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: brand.text,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    _showOfflineTokenScreen
                        ? 'Restore your account and data on a new device without internet'
                        : widget.entryMode == ClinicalEntryMode.joinFacility
                            ? 'Use an invitation from your authorised facility administrator'
                            : widget.entryMode ==
                                    ClinicalEntryMode.setupFacility
                                ? 'Register a New Facility in HealthOS, then enrol this device'
                                : 'Sign in with your email, choose your facility, and set a local offline unlock PIN.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: brand.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.lg),
                  decoration: BoxDecoration(
                    color: brand.cardSolid,
                    borderRadius: BorderRadius.circular(brand.cardRadius),
                    border: Border.all(color: brand.border),
                    boxShadow: brand.shadow,
                  ),
                  child: _showOfflineTokenScreen
                      ? _buildOfflineTokenUploadView(brand, theme)
                      : (widget.hasEnrolledFacility && !_showOnlineSignIn)
                          ? _buildEnrolledPinUnlockView(brand, theme)
                          : widget.entryMode == ClinicalEntryMode.signIn
                              ? _buildOnlineSignInView(brand, theme)
                              : _buildFirstAccessView(brand, theme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFirstAccessView(GSBrandExtension brand, ThemeData theme) {
    if (_oidcSession != null) return _buildOidcEnrollmentView(brand, theme);
    return _buildOnlineSignInView(brand, theme);
  }

  Widget _buildEnrolledPinUnlockView(GSBrandExtension brand, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: brand.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(brand.buttonRadius),
              ),
              child: Icon(Icons.lock_outline, color: brand.primary, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unlock Station',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: brand.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Enrolled Station • Offline PIN access',
                    style: TextStyle(fontSize: 13, color: brand.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.lg),
        TextFormField(
          key: const Key('login_username_field'),
          controller: _usernameCtrl,
          textInputAction: TextInputAction.next,
          style: const TextStyle(fontSize: 16),
          decoration: const InputDecoration(
            labelText: 'Username *',
            hintText: 'Enter your username or email',
            prefixIcon: Icon(Icons.person_outline, size: 22),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        TextFormField(
          key: const Key('login_password_field'),
          controller: _passwordCtrl,
          obscureText: _obscurePassword,
          style: const TextStyle(fontSize: 16),
          onFieldSubmitted: (_) => _unlockEnrolledStation(),
          decoration: InputDecoration(
            labelText: 'Local offline PIN *',
            hintText: 'PIN for this enrolled station',
            prefixIcon: const Icon(Icons.lock_outline, size: 22),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 22,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline,
                    color: Color(0xFFDC2626), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Color(0xFF991B1B),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: GSSpacing.lg),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            key: const Key('btn_sign_in_submit'),
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(brand.buttonRadius)),
            ),
            onPressed: _submitting ? null : _unlockEnrolledStation,
            icon: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_open_rounded, size: 22),
            label: const Text(
              'Unlock station',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        Center(
          child: TextButton.icon(
            icon: const Icon(Icons.cloud_outlined, size: 18),
            label: const Text(
              'Sign in with Email / Online Enrollment',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
            onPressed: () => setState(() {
              _error = null;
              _showOnlineSignIn = true;
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildOnlineSignInView(GSBrandExtension brand, ThemeData theme) {
    if (_oidcSession != null) return _buildOidcEnrollmentView(brand, theme);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.hasEnrolledFacility) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back to Station Offline PIN'),
            onPressed: () => setState(() {
              _error = null;
              _showOnlineSignIn = false;
            }),
          ),
          const SizedBox(height: GSSpacing.md),
        ],
        Text(
          'Sign in to your facility',
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: brand.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Verify membership to enrol this device, or enter your local PIN if already enrolled.',
          style: TextStyle(fontSize: 13.5, color: brand.muted),
        ),
        const SizedBox(height: GSSpacing.md),
        TextField(
          controller: _firebaseEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(fontSize: 16),
          decoration: const InputDecoration(
            labelText: 'Email Address',
            labelStyle: TextStyle(fontSize: 15),
            prefixIcon: Icon(Icons.email_outlined, size: 22),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        TextField(
          controller: _firebasePasswordCtrl,
          obscureText: true,
          style: const TextStyle(fontSize: 16),
          decoration: const InputDecoration(
            labelText: 'Password',
            labelStyle: TextStyle(fontSize: 15),
            prefixIcon: Icon(Icons.lock_outlined, size: 22),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            key: const Key('btn_firebase_sign_in'),
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(brand.buttonRadius)),
            ),
            onPressed: _submitting || !_oidcService.canAuthenticate
                ? null
                : _beginOidcSignIn,
            icon: const Icon(Icons.verified_user_outlined, size: 22),
            label: const Text(
              'Sign In & Verify Membership',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: GSSpacing.sm),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(130, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(brand.buttonRadius)),
              ),
              onPressed: _submitting ? null : _registerFirebaseEmail,
              child: const Text('Create Account',
                  style:
                      TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(130, 44),
              ),
              onPressed: _submitting ? null : _resetFirebasePassword,
              child: const Text('Forgot password?',
                  style:
                      TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.md),
        TextField(
          key: const Key('staff_invitation_token_field'),
          controller: _oidcInvitationCtrl,
          style: const TextStyle(fontSize: 15),
          decoration: const InputDecoration(
            labelText: 'Facility invitation (new staff only)',
            labelStyle: TextStyle(fontSize: 14),
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            prefixIcon: Icon(Icons.mark_email_read_outlined, size: 22),
            border: OutlineInputBorder(),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child:
                Text(_error!, style: const TextStyle(color: Color(0xFFB42318))),
          ),
      ],
    );
  }

  Widget _buildOidcEnrollmentView(GSBrandExtension brand, ThemeData theme) {
    final memberships = _oidcMemberships;
    final joining = widget.entryMode == ClinicalEntryMode.joinFacility;
    final settingUp = widget.entryMode == ClinicalEntryMode.setupFacility;
    if (memberships.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_oidcSession != null) ...[
          Text(
            'Verified identity ID (send this value to your HealthOS administrator):',
            style: TextStyle(fontSize: 12, color: brand.muted),
          ),
          const SizedBox(height: 4),
          SelectableText(
            _oidcSession!.subject,
            key: const Key('oidc_subject_value'),
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              color: brand.primary,
            ),
          ),
          const SizedBox(height: GSSpacing.md),
        ],
        Text(
          settingUp
              ? 'Register your HealthOS facility'
              : joining
                  ? 'Claim your invitation'
                  : 'No facility access yet',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: brand.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          settingUp
              ? 'Your identity has been verified. Create the new facility to '
                  'continue with authorised workstation enrolment.'
              : joining
                  ? 'Enter the one-time invitation issued by your facility '
                      'administrator to join securely.'
                  : 'Your identity is verified but has no facility membership. '
                      'Paste the one-time invitation sent by your facility administrator. '
                      'You can also register a new facility here after verification.',
          style: TextStyle(fontSize: 12, color: brand.muted),
        ),
        const SizedBox(height: GSSpacing.md),
        if (joining || widget.entryMode == ClinicalEntryMode.signIn)
          TextFormField(
            key: const Key('oidc_invitation_token_field'),
            controller: _oidcInvitationCtrl,
            decoration: const InputDecoration(
              labelText: 'One-time invitation token *',
              prefixIcon: Icon(Icons.vpn_key_outlined, size: 20),
            ),
          ),
        const SizedBox(height: GSSpacing.md),
        if (joining || widget.entryMode == ClinicalEntryMode.signIn)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const Key('btn_claim_oidc_invitation'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(brand.buttonRadius)),
              ),
              onPressed: _submitting ? null : _claimOidcInvitation,
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Claim invitation'),
            ),
          ),
        const SizedBox(height: GSSpacing.sm),
        if (settingUp || widget.entryMode == ClinicalEntryMode.signIn)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('btn_create_facility'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(brand.buttonRadius)),
              ),
              onPressed: _submitting ? null : _openFacilityCreationDialog,
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Register a New Facility'),
            ),
          ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (joining) ...[
        Text('Have an invitation for another facility?',
            style: theme.textTheme.titleSmall),
        const SizedBox(height: GSSpacing.sm),
        TextFormField(
          key: const Key('oidc_invitation_token_field'),
          controller: _oidcInvitationCtrl,
          decoration: const InputDecoration(
            labelText: 'One-time invitation token',
            prefixIcon: Icon(Icons.vpn_key_outlined),
          ),
        ),
        TextButton(
          onPressed: _submitting ? null : _claimOidcInvitation,
          child: const Text('Claim another invitation'),
        ),
        const Divider(),
      ],
      if (settingUp) ...[
        Text('Already registered with a facility?',
            style: theme.textTheme.titleSmall),
        Text(
            'You can enrol this station in an existing approved facility '
            'or register a separate new facility. Facilities belonging to '
            'an existing organisation should be added in the client portal.',
            style: TextStyle(fontSize: 12, color: brand.muted)),
        OutlinedButton.icon(
          key: const Key('btn_create_facility'),
          onPressed: _submitting ? null : _openFacilityCreationDialog,
          icon: const Icon(Icons.add_business_outlined),
          label: const Text('Client Portal registration instructions'),
        ),
        const Divider(),
      ],
      if (_error != null) ...[
        Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
        const SizedBox(height: GSSpacing.sm),
      ],
      Text(
        'Complete device enrolment',
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: brand.primary,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Choose the facility for this device and a local unlock PIN. The PIN '
        'stays on this device and does not replace your approved online identity.',
        style: TextStyle(fontSize: 12, color: brand.muted),
      ),
      const SizedBox(height: GSSpacing.md),
      DropdownButtonFormField<FacilityMembership>(
        key: const Key('oidc_facility_selector'),
        initialValue: _selectedOidcMembership,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Approved facility *',
          prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
        ),
        items: memberships
            .map(
              (membership) => DropdownMenuItem(
                value: membership,
                child: Text(
                  membership.displayName,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(growable: false),
        onChanged: _submitting
            ? null
            : (membership) => setState(
                  () => _selectedOidcMembership = membership,
                ),
      ),
      const SizedBox(height: GSSpacing.md),
      TextFormField(
        key: const Key('oidc_offline_pin_field'),
        controller: _offlinePinCtrl,
        obscureText: _obscureOfflinePin,
        keyboardType: TextInputType.visiblePassword,
        decoration: InputDecoration(
          labelText: 'Local offline unlock PIN *',
          helperText: 'At least 6 characters; stored only as a local hash.',
          prefixIcon: const Icon(Icons.lock_outline, size: 20),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureOfflinePin
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
            ),
            onPressed: () => setState(
              () => _obscureOfflinePin = !_obscureOfflinePin,
            ),
          ),
        ),
      ),
      const SizedBox(height: GSSpacing.md),
      TextFormField(
        key: const Key('oidc_offline_pin_confirmation_field'),
        controller: _offlinePinConfirmationCtrl,
        obscureText: _obscureOfflinePin,
        keyboardType: TextInputType.visiblePassword,
        decoration: const InputDecoration(
          labelText: 'Confirm local offline PIN *',
          prefixIcon: Icon(Icons.lock_reset_outlined, size: 20),
        ),
      ),
      const SizedBox(height: GSSpacing.md),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          key: const Key('btn_complete_oidc_enrollment'),
          onPressed: _submitting || _selectedOidcMembership == null
              ? null
              : _completeOidcEnrollment,
          icon: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.lock_person_outlined),
          label: const Text('Enrol this station'),
        ),
      ),
      const SizedBox(height: GSSpacing.sm),
      TextButton(
        onPressed: _submitting
            ? null
            : () => setState(() {
                  _oidcSession = null;
                  _oidcMemberships = const [];
                  _selectedOidcMembership = null;
                  _error = null;
                }),
        child: const Text('Use a different approved identity'),
      ),
    ]);
  }

  Widget _buildOfflineTokenUploadView(GSBrandExtension brand, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.upload_file_outlined, color: brand.primary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Upload Encrypted Offline Token',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: brand.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Select the encrypted token file (.healthos) generated after your first access on your previous device. This restores your credentials, facility details, and local data without internet.',
          style: TextStyle(fontSize: 12.5, color: brand.muted, height: 1.4),
        ),
        const SizedBox(height: GSSpacing.md),
        InkWell(
          key: const Key('dropzone_upload_encrypted_token'),
          onTap: _submitting ? null : _uploadAndRestoreEncryptedTokenFile,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: brand.background,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: brand.border, width: 1.5),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 36,
                  color: brand.accent,
                ),
                const SizedBox(height: 10),
                Text(
                  'Select Encrypted .healthos File',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: brand.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Encrypted file upload only — raw text pasting is disabled for security',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: brand.muted),
                ),
              ],
            ),
          ),
        ),
        if (_verifiedBundle != null) ...[
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF10B981)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: Color(0xFF047857), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Verified: ${_verifiedBundle!.facilityName} (@${_verifiedBundle!.username})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: GSSpacing.sm),
          Text(
            _error!,
            style: const TextStyle(
              color: Color(0xFFDC2626),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: GSSpacing.md),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('btn_upload_encrypted_token_file'),
            onPressed: _submitting ? null : _uploadAndRestoreEncryptedTokenFile,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_upload_outlined),
            label: const Text('Upload Encrypted Token File'),
          ),
        ),
      ],
    );
  }
}

class _FacilityCreationPage extends StatefulWidget {
  const _FacilityCreationPage({
    required this.oidcService,
    required this.session,
  });

  final FacilityOidcService oidcService;
  final FacilityOidcSession session;

  @override
  State<_FacilityCreationPage> createState() => _FacilityCreationPageState();
}

class _FacilityCreationPageState extends State<_FacilityCreationPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _identifier = TextEditingController();
  final _region = TextEditingController();
  final _district = TextEditingController();
  final _subdistrict = TextEditingController();
  final _community = TextEditingController();
  var _facilityType = 'CHPS_COMPOUND';
  var _saving = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _identifier.dispose();
    _region.dispose();
    _district.dispose();
    _subdistrict.dispose();
    _community.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Color(0xFF0F766E), width: 2),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      final memberships = await widget.oidcService.selfOnboardFacility(
        session: widget.session,
        displayName: _name.text.trim(),
        facilityType: _facilityType,
        facilityIdentifier: _identifier.text.trim(),
        region: _region.text.trim(),
        district: _district.text.trim(),
        subdistrict: _subdistrict.text.trim(),
        community: _community.text.trim(),
      );

      final newFac = Facility(
        id: _identifier.text.trim().isNotEmpty
            ? _identifier.text.trim()
            : 'fac_${DateTime.now().millisecondsSinceEpoch}',
        name: _name.text.trim(),
        region: _region.text.trim(),
        district: _district.text.trim(),
        subdistrict: _subdistrict.text.trim(),
        community: _community.text.trim(),
        country: 'Ghana',
        ownership: 'Public (GHS)',
        facilityType: _facilityType,
        hefraLicenceNumber: '',
        nhiaProviderCode: _identifier.text.trim(),
        capabilities: FacilityCapabilities(
          opd: true,
          diagnostics: _facilityType != 'CHPS_COMPOUND',
          anc: true,
          pnc: true,
          cwc: true,
          immunisation: true,
          familyPlanning: true,
          authorisedDelivery: false,
          observationBeds: false,
          nhisClaims: true,
        ),
        createdAt: DateTime.now(),
      );
      await HealthCentreLocalStore.instance.facility.saveFacility(newFac);

      final raw = browserLocalGet('healthos_facilities');
      List<Map<String, dynamic>> existing = [];
      if (raw != null && raw.isNotEmpty) {
        try {
          existing = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        } catch (_) {}
      }
      final facilityJson = {
        'id': newFac.id,
        'display_name': newFac.name,
        'facility_identifier': newFac.id,
        'facility_type': newFac.facilityType,
        'region': newFac.region,
        'district': newFac.district,
        'subdistrict': newFac.subdistrict,
        'location': {
          'country': newFac.country,
          'community': newFac.community,
        },
        'state': 'active',
        'created_at': newFac.createdAt.toIso8601String(),
      };
      existing.removeWhere((f) => f['id'] == newFac.id || f['facility_identifier'] == newFac.id);
      existing.insert(0, facilityJson);
      browserLocalSet('healthos_facilities', jsonEncode(existing));

      final rawActs = browserLocalGet('healthos_activities');
      List<Map<String, dynamic>> actList = [];
      if (rawActs != null && rawActs.isNotEmpty) {
        try {
          actList = (jsonDecode(rawActs) as List).cast<Map<String, dynamic>>();
        } catch (_) {}
      }
      actList.insert(0, {
        'id': 'act_${DateTime.now().millisecondsSinceEpoch}',
        'title': 'Facility Registered',
        'description': '${newFac.name} (${newFac.facilityType}) registered in ${newFac.district}.',
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'type': 'facility',
      });
      browserLocalSet('healthos_activities', jsonEncode(actList));

      if (!mounted) return;
      Navigator.pop(context, memberships);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failure = error.toString().replaceFirst('StateError: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register a New Facility'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Free Community software. Clinical service permissions are approved separately.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    decoration: _inputDecoration('Facility name'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _identifier,
                    decoration: _inputDecoration('Facility identifier'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _facilityType,
                    decoration: _inputDecoration('Facility type'),
                    items: const [
                      DropdownMenuItem(
                          value: 'CHPS_COMPOUND', child: Text('CHPS Compound')),
                      DropdownMenuItem(
                          value: 'HEALTH_CENTRE', child: Text('Health Centre')),
                      DropdownMenuItem(value: 'CLINIC', child: Text('Clinic')),
                      DropdownMenuItem(
                          value: 'MATERNITY_HOME',
                          child: Text('Maternity Home')),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                              _facilityType = value ?? _facilityType;
                            }),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _region,
                    decoration: _inputDecoration('Region'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _district,
                    decoration: _inputDecoration('District'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _subdistrict,
                    decoration: _inputDecoration('Sub-district'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _community,
                    decoration: _inputDecoration('Community / Town'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Required' : null,
                  ),
                  if (_failure != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECDD3)),
                      ),
                      child: Text(
                        _failure!,
                        style: const TextStyle(
                            color: Color(0xFFB42318), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _saving ? null : _submit,
                    child: Text(_saving ? 'Registering…' : 'Register Facility',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      side: const BorderSide(
                          color: Color(0xFFD1D5DB), width: 1.5),
                    ),
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
