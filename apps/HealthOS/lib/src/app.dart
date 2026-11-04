import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';
import 'package:health_centre_app/src/modules/client_portal/browser.dart'
    show browserLocalGet, browserLocalSet;
import 'package:health_centre_app/src/modules/client_portal/main.dart'
    deferred as online_portal;

import 'theme/theme_controller.dart';
import 'core/data/health_centre_local_store.dart';
import 'core/domain/facility.dart' as local;
import 'core/domain/worker.dart' as local;
import 'core/security/facility_oidc_service.dart';
import 'core/security/clinical_licence_access.dart';
import 'features/auth/presentation/licence_recovery_screen.dart';
import 'features/auth/presentation/local_facility_setup_page.dart';
import 'features/auth/presentation/local_admin_login_page.dart';
import 'features/auth/presentation/local_admin_home.dart';
import 'features/auth/presentation/local_access_settings_page.dart';
import 'shared/widgets/responsive_scaffold.dart';
import 'shared/widgets/update_banner.dart';

import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/dashboard/presentation/services_hub_screen.dart';
import 'features/dashboard/presentation/paid_service_preview_screen.dart';
import 'features/community/home_visits_home_screen.dart';
import 'features/patients/domain/patient.dart';
import 'features/patients/presentation/patient_list_screen.dart';
import 'features/patients/presentation/patient_dossier_screen.dart';
import 'features/patients/presentation/patient_register_screen.dart';
import 'features/opd/domain/encounter.dart';
import 'features/opd/presentation/opd_encounter_screen.dart';
import 'features/diagnostics/presentation/diagnostics_workspace_screen.dart';
import 'features/maternal/presentation/maternal_workspace_screen.dart';
import 'features/child_health/presentation/child_health_workspace_screen.dart';
import 'features/family_planning/presentation/fp_workspace_screen.dart';
import 'features/health_promotion/presentation/health_promotion_workspace_screen.dart';
import 'features/screening/presentation/screening_workspace_screen.dart';
import 'features/stores/presentation/stores_workspace_screen.dart';
import 'features/finance/presentation/finance_workspace_screen.dart';
import 'features/referrals/presentation/referrals_workspace_screen.dart';
import 'features/appointments/presentation/appointments_screen.dart';
import 'features/nhis/presentation/nhis_workspace_screen.dart';
import 'features/registers_reports/presentation/standard_registers_screen.dart';
import 'features/registers_reports/presentation/reports_workspace_screen.dart';
import 'features/registers_reports/presentation/dhims2_opd_reports_screen.dart';
import 'features/exchange/presentation/exchange_screen.dart';

enum FirstLaunchChoice {
  firstLaunchHome,
  signIn,
  joinFacility,
  setupNewFacility,
}

class HealthOsEmrApp extends StatefulWidget {
  final bool? forceOnboarding;
  const HealthOsEmrApp({super.key, this.forceOnboarding});

  @override
  State<HealthOsEmrApp> createState() => _HealthCentreAppState();
}

/// Temporary Dart-library compatibility while the inherited test suite and
/// package imports are migrated. The deployable product name is HealthOS EMR.
@Deprecated('Use HealthOsEmrApp.')
class HealthCentreApp extends HealthOsEmrApp {
  const HealthCentreApp({super.key, super.forceOnboarding});
}

class _HealthCentreAppState extends State<HealthOsEmrApp> {
  bool _loading = true;
  bool _inAdministration = false;
  FirstLaunchChoice _firstLaunchChoice = FirstLaunchChoice.firstLaunchHome;
  bool _hasLocalEnrollment = false;
  bool _showOnlinePortal = false;
  bool _showLocalSetup = false;
  bool _showJoinInformation = false;
  local.Worker? _activeWorker;
  local.Facility? _facility;

  HealthCentreWorkspace _activeWorkspace = HealthCentreWorkspace.dashboard;
  Patient? _selectedPatient;
  Encounter? _activeEncounter;
  bool _registeringPatient = false;

  @override
  void initState() {
    super.initState();
    ThemeController.init();
    FacilityAdminWorkspace.globalOnSeedTrainingData = () async {
      await HealthCentreLocalStore.instance.seedEvaluationData();
      await HealthCentreLocalStore.instance.reload();
      if (mounted) setState(() {});
    };
    FacilityAdminWorkspace.globalOnClearTrainingData = () async {
      await HealthCentreLocalStore.instance.clearTrainingData();
      await HealthCentreLocalStore.instance.reload();
      if (mounted) setState(() {});
    };
    FacilityAdminWorkspace.globalGetTrainingDataCounts = () {
      return HealthCentreLocalStore.instance.getEvaluationCounts();
    };
    _initialize();
  }

  Future<void> _initialize() async {
    final startupTimer = Stopwatch()..start();
    // Do not parse every patient/clinical/reporting table before displaying
    // onboarding or the local PIN screen. Account routing needs only identity.
    await HealthCentreLocalStore.instance.initForLaunch();
    final identityMs = startupTimer.elapsedMilliseconds;
    await OnboardingService.instance.init();
    final onboardingMs = startupTimer.elapsedMilliseconds - identityMs;
    var facility = await HealthCentreLocalStore.instance.facility.getFacility();
    if (facility != null) {
      final currentFacility = facility;
      final raw = browserLocalGet('healthos_facilities');
      List<Map<String, dynamic>> existing = [];
      if (raw != null && raw.isNotEmpty) {
        try {
          existing = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        } catch (_) {}
      }
      final facilityJson = {
        'id': currentFacility.id,
        'display_name': currentFacility.name,
        'facility_identifier': currentFacility.id,
        'facility_type': currentFacility.facilityType,
        'region': currentFacility.region,
        'district': currentFacility.district,
        'subdistrict': currentFacility.subdistrict,
        'location': {
          'country': currentFacility.country,
          'community': currentFacility.community,
        },
        'state': 'active',
        'created_at': currentFacility.createdAt.toIso8601String(),
      };
      existing.removeWhere((f) => f['id'] == currentFacility.id || f['facility_identifier'] == currentFacility.id);
      existing.insert(0, facilityJson);
      browserLocalSet('healthos_facilities', jsonEncode(existing));
    }
    // A cached web portal facility listing is not authority to provision a
    // clinical store. Only an authenticated local administrator can do that.
    await ClinicalLicenceAccess.instance.loadForFacility(facility?.id);
    final licenceMs =
        startupTimer.elapsedMilliseconds - identityMs - onboardingMs;
    // The persisted worker list is durable account data, but the active
    // worker is a process session. Never reopen a clinical station with a
    // previous session still trusted after the application is restarted.
    final persistedWorker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (persistedWorker != null) {
      await HealthCentreLocalStore.instance.workers.setActiveWorker(null);
    }
    // Keep the compatibility onboarding cache from retaining a second active
    // session. It contains facility/staff metadata, never a cloud password,
    // and must follow the same process-boundary rule as the clinical store.
    if (OnboardingService.instance.activeWorker != null) {
      await OnboardingService.instance.logout();
    }
    if (ClinicalLicenceAccess.instance.mode != ClinicalLicenceMode.readOnly) {
      facility = await _reconcileFacilityConfiguration(facility);
    }

    // A pre-existing local facility and stored worker account should reopen
    // on the simple, offline PIN screen. Merely loading an account does not
    // authenticate it or grant a fresh active session.
    // Local administrator accounts may exist before any facility is added.
    final hasLocalEnrollment =
        (await HealthCentreLocalStore.instance.workers.getWorkers()).isNotEmpty;
    if (!mounted) return;
    setState(() {
      _facility = facility;
      _hasLocalEnrollment = hasLocalEnrollment;
      _showOnlinePortal = false;
      _showLocalSetup = false;
      _showJoinInformation = false;
      _activeWorker = null;
      // Facilities are provisioned in Client Portal, never in the EMR.
      // An invited user or enrolled station goes directly to the same
      // authenticated sign-in surface. Preserve the explicit test-only
      // onboarding override for legacy test harnesses.
      _firstLaunchChoice = widget.forceOnboarding == true
          ? FirstLaunchChoice.setupNewFacility
          : FirstLaunchChoice.firstLaunchHome;
      _loading = false;
    });
    // Timing-only diagnostics in debug builds. Never print accounts, facility
    // names, PINs, patient records, licences or tokens to the console.
    assert(() {
      debugPrint('HealthOS first screen: ${startupTimer.elapsedMilliseconds}ms '
          '(identity ${identityMs}ms, onboarding ${onboardingMs}ms, '
          'licence ${licenceMs}ms)');
      return true;
    }());
  }

  /// The onboarding profile is the authoritative facility classification. This
  /// reconciles older local/demo records without touching clinical records.
  Future<local.Facility?> _reconcileFacilityConfiguration(
    local.Facility? facility,
  ) async {
    final configured = OnboardingService.instance.facility;
    if (configured?.isOnboarded != true) return facility;
    final configuredFacility = configured!;

    final expectedType = configuredFacility.tier.code;
    // Do not grant delivery capability implicitly to CHPS or any facility.
    // Preserve an existing approved setting; new facilities default to no delivery.
    final expectedDelivery = facility?.capabilities.authorisedDelivery ?? false;
    final baseFacility = facility ??
        local.Facility(
          id: configuredFacility.id,
          name: configuredFacility.name,
          district: configuredFacility.district,
          community: configuredFacility.communityOrTown,
          capabilities: const local.FacilityCapabilities(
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
    final updated = baseFacility.copyWith(
      id: configuredFacility.id,
      name: configuredFacility.name,
      region: configuredFacility.region,
      district: configuredFacility.district,
      subdistrict: configuredFacility.subdistrict,
      community: configuredFacility.communityOrTown,
      ownership: configuredFacility.ownership,
      facilityType: expectedType,
      hefraLicenceNumber: OnboardingService.instance.hefraConfig.licenceNumber,
      nhiaProviderCode: OnboardingService.instance.nhisConfig.hiCode,
      capabilities: baseFacility.capabilities.copyWith(
        authorisedDelivery: expectedDelivery,
        nhisClaims: OnboardingService.instance.nhisConfig.isAccredited,
      ),
    );

    if (facility == null ||
        updated.toJson().toString() != facility.toJson().toString()) {
      await HealthCentreLocalStore.instance.facility.saveFacility(updated);
    }
    return updated;
  }

  Future<void> _signOut() async {
    await HealthCentreLocalStore.instance.workers.setActiveWorker(null);
    await OnboardingService.instance.logout();
    FacilityOidcService.shared.clearSession();
    if (mounted) {
      setState(() {
        _activeWorker = null;
        _inAdministration = false;
        _showOnlinePortal = false;
        _showLocalSetup = false;
        _showJoinInformation = false;
        _firstLaunchChoice = FirstLaunchChoice.signIn;
      });
    }
  }

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  void _navigateTo(HealthCentreWorkspace ws) {
    // The same profile/access Settings route is used from Clinical and Admin.
    // This does not unlock any additional clinical module.
    if (ws == HealthCentreWorkspace.settings) {
      final worker = _activeWorker;
      if (worker == null) return;
      _navigatorKey.currentState?.push<void>(MaterialPageRoute(
        builder: (_) => HealthOsLocalAccessSettingsPage(
          administrator: worker,
          onSignOut: _signOut,
        ),
      ));
      return;
    }
    if (ClinicalLicenceAccess.instance.mode == ClinicalLicenceMode.readOnly) {
      setState(() {});
      return; // Restrict clinical modules, not profile/access settings.
    }
    if (_activeWorker?.canAccessClinical != true) return;
    if (_navigatorKey.currentState?.canPop() ?? false) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    setState(() {
      _activeWorkspace = ws;
      if (ws != HealthCentreWorkspace.patients) {
        _registeringPatient = false;
      }
      if (ws != HealthCentreWorkspace.opd) {
        _activeEncounter = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.notifier,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'HealthOS EMR',
          debugShowCheckedModeBanner: false,
          theme: ThemeController.instance.themeData,
          builder: (context, child) {
            final banner =
                UpdateBanner(child: child ?? const SizedBox.shrink());
            return _activeWorker == null
                ? banner
                : LogoutActionScope(
                    onLogout: _signOut,
                    child: banner,
                  );
          },
          home: _loading
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : (_activeWorker == null
                  ? _buildFirstLaunchFlow()
                  : _inAdministration
                      ? _buildLocalAdministration()
                      : ClinicalLicenceAccess.instance.enforcementEnabled
                      ? (ClinicalLicenceAccess.instance.mode ==
                              ClinicalLicenceMode.readOnly
                          ? LicenceRecoveryScreen(
                              facility: _facility,
                              onActivated: () {
                                if (mounted) setState(() {});
                              },
                              onLogout: _signOut,
                            )
                          : _buildActiveWorkspace())
                      : _buildActiveWorkspace()),
        );
      },
    );
  }

  Future<void> _handleOpenClinical([Map<String, dynamic>? facilityMap]) async {
    local.Facility? fac = _facility ??
        await HealthCentreLocalStore.instance.facility.getFacility();

    if (fac == null && facilityMap != null) {
      final name = facilityMap['display_name']?.toString() ??
          facilityMap['name']?.toString() ??
          'HealthOS Facility';
      final id = facilityMap['id']?.toString() ??
          facilityMap['facility_identifier']?.toString() ??
          'fac_${DateTime.now().millisecondsSinceEpoch}';
      final type =
          facilityMap['facility_type']?.toString() ?? 'CHPS_COMPOUND';
      final region = facilityMap['region']?.toString() ?? '';
      final district = facilityMap['district']?.toString() ?? '';
      final subdistrict = facilityMap['subdistrict']?.toString() ?? '';
      final loc = facilityMap['location'] is Map
          ? (facilityMap['location'] as Map)
          : {};
      final community = loc['community']?.toString() ??
          facilityMap['community']?.toString() ??
          '';
      final country = loc['country']?.toString() ??
          facilityMap['country']?.toString() ??
          'Ghana';

      fac = local.Facility(
        id: id,
        name: name,
        region: region,
        district: district,
        subdistrict: subdistrict,
        community: community,
        country: country,
        ownership: 'Public (GHS)',
        facilityType: type,
        hefraLicenceNumber: '',
        nhiaProviderCode: id,
        capabilities: local.FacilityCapabilities(
          opd: true,
          diagnostics: type != 'CHPS_COMPOUND',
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
      await HealthCentreLocalStore.instance.facility.saveFacility(fac);
    }

    if (fac == null) {
      final raw = browserLocalGet('healthos_facilities');
      if (raw != null && raw.isNotEmpty) {
        try {
          final list = jsonDecode(raw) as List;
          if (list.isNotEmpty && list.first is Map) {
            final fMap = Map<String, dynamic>.from(list.first as Map);
            return await _handleOpenClinical(fMap);
          }
        } catch (_) {}
      }
    }

    if (fac == null) {
      // No registered facility available yet; stay on portal home.
      return;
    }

    // Portal metadata alone is never proof of clinical worker identity.
    // Require a verified local PIN session before opening a patient workspace.
    final worker = await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null || _activeWorker?.id != worker.id) {
      return;
    }

    // A verified local session is required before rehydrating clinical data.
    await HealthCentreLocalStore.instance.init();
    await ClinicalLicenceAccess.instance.loadForFacility(fac.id);

    if (mounted) {
      setState(() {
        _facility = fac;
        _activeWorker = worker;
        _inAdministration = false;
        _activeWorkspace = HealthCentreWorkspace.dashboard;
        _firstLaunchChoice = FirstLaunchChoice.firstLaunchHome;
      });
    }
  }

  Future<void> _handleSaveFacilityFromPortal(Map<String, dynamic> facilityMap) async {
    final name = facilityMap['display_name']?.toString() ??
        facilityMap['name']?.toString() ??
        'HealthOS Facility';
    final id = facilityMap['id']?.toString() ??
        facilityMap['facility_identifier']?.toString() ??
        'fac_${DateTime.now().millisecondsSinceEpoch}';
    final type =
        facilityMap['facility_type']?.toString() ?? 'CHPS_COMPOUND';
    final region = facilityMap['region']?.toString() ?? '';
    final district = facilityMap['district']?.toString() ?? '';
    final subdistrict = facilityMap['subdistrict']?.toString() ?? '';
    final loc = facilityMap['location'] is Map
        ? (facilityMap['location'] as Map)
        : {};
    final community = loc['community']?.toString() ??
        facilityMap['community']?.toString() ??
        '';
    final country = loc['country']?.toString() ??
        facilityMap['country']?.toString() ??
        'Ghana';

    final fac = local.Facility(
      id: id,
      name: name,
      region: region,
      district: district,
      subdistrict: subdistrict,
      community: community,
      country: country,
      ownership: 'Public (GHS)',
      facilityType: type,
      hefraLicenceNumber: '',
      nhiaProviderCode: id,
      capabilities: local.FacilityCapabilities(
        opd: true,
        diagnostics: type != 'CHPS_COMPOUND',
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
    await HealthCentreLocalStore.instance.facility.saveFacility(fac);
    _facility = fac;

    final raw = browserLocalGet('healthos_facilities');
    List<Map<String, dynamic>> existing = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        existing = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      } catch (_) {}
    }
    existing.removeWhere((f) => f['id'] == id || f['facility_identifier'] == id);
    existing.insert(0, facilityMap);
    browserLocalSet('healthos_facilities', jsonEncode(existing));
    if (mounted) setState(() {});
  }

  Future<void> _onAuthenticatedLocalWorker(local.Worker worker) async {
    final store = HealthCentreLocalStore.instance;
    final persisted = await store.workers.getActiveWorker();
    if (!mounted || !worker.active ||
        persisted == null || persisted.id != worker.id) {
      throw StateError('Verified local worker session is missing.');
    }
    // Load the full clinical store only *after* a real worker PIN check.
    // Dashboard and clinical pages must never render incomplete collections.
    final hydrationTimer = Stopwatch()..start();
    await store.init();
    final hydratedWorker = await store.workers.getActiveWorker();
    if (!mounted || hydratedWorker == null || !hydratedWorker.active ||
        hydratedWorker.id != worker.id) {
      throw StateError('Verified local worker session was not restored.');
    }
    assert(() {
      debugPrint('HealthOS clinical store after unlock: '
          '${hydrationTimer.elapsedMilliseconds}ms');
      return true;
    }());
    final facility = await store.facility.getFacility();
    if (facility != null) {
      await ClinicalLicenceAccess.instance.loadForFacility(facility.id);
    }
    if (!mounted) return;
    setState(() {
      _facility = facility;
      _activeWorker = hydratedWorker;
      _hasLocalEnrollment = true;
      _showLocalSetup = false;
      _showOnlinePortal = false;
      _activeWorkspace = HealthCentreWorkspace.dashboard;
      // One HealthOS session and one user identity. Once a facility exists,
      // administrators with clinical scope enter the EMR and may open the
      // Administration module without another sign-in.
      _inAdministration = hydratedWorker.canAccessAdministration &&
          (facility == null || !hydratedWorker.canAccessClinical);
    });
  }


  Future<void> _onLocalSetupCompleted(String username, String pin) async {
    // The newly persisted admin must authenticate with its own PBKDF2 hash
    // before entering administration. Setup never creates a facility.
    final verified = await HealthCentreLocalStore.instance.workers.authenticate(
      username, pin);
    if (verified == null || verified.role != 'HealthOS Administrator') {
      throw StateError('Administrator was not verified; sign in again.');
    }
    await _onAuthenticatedLocalWorker(verified);
  }

  Widget _buildLocalAdministration() {
    final worker = _activeWorker;
    if (worker == null || !worker.canAccessAdministration) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }
    return HealthOsLocalAdminHome(
      key: const Key('healthos_local_admin_home'),
      administrator: worker,
      primaryFacility: _facility,
      onPrimaryFacilityAdded: (facility) async {
        await ClinicalLicenceAccess.instance.loadForFacility(facility.id);
        if (mounted) setState(() => _facility = facility);
      },
      onOpenClinical: () {
        if (_facility == null || !worker.canAccessClinical) return;
        setState(() {
          _activeWorkspace = HealthCentreWorkspace.dashboard;
          _inAdministration = false;
        });
      },
      onSignOut: _signOut,
    );
  }

  Widget _buildJoinFacilityInformation() => Scaffold(
    appBar: AppBar(
      title: const Text('Import staff access'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Back to device access',
        onPressed: () => setState(() => _showJoinInformation = false),
      ),
    ),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.file_download_outlined, size: 54,
            color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 20),
          Text('Import staff access',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          const Text(
            'A new device must first verify an encrypted, '
            'administrator-issued staff access file. '
            'After enrollment you will unlock using your local PIN.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          const Text(
            'Secure signed-file enrollment is not yet enabled in this '
            'preview. It cannot be replaced with an unsigned .json file, '
            'a shared PIN, or a browser session token.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          const FilledButton.icon(
            key: Key('healthos_import_access_pending'),
            onPressed: null,
            icon: Icon(Icons.lock_outline),
            label: Text('Import encrypted access file'),
          ),
        ],
      ),
    ))),
  );

  Future<void> _openOnlinePortal() async {
    // Load the large, optional online account UI only when explicitly chosen.
    // Ordinary offline setup, facility administration and PIN login must not
    // wait for online authentication widgets or their dependencies.
    try {
      await online_portal.loadLibrary();
      if (mounted) {
        setState(() {
          _showOnlinePortal = true;
          _showJoinInformation = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Online account access is unavailable on this device.'),
        ),
      );
    }
  }

  Widget _buildFirstLaunchFlow() {
    if (_activeWorker == null && _showJoinInformation) {
      return _buildJoinFacilityInformation();
    }
    if (_activeWorker == null && _showLocalSetup) {
      return LocalFacilitySetupPage(
        key: const Key('healthos_local_facility_setup'),
        onCompleted: _onLocalSetupCompleted,
        onBack: () => setState(() => _showLocalSetup = false),
      );
    }
    if (_activeWorker == null && !_hasLocalEnrollment && !_showOnlinePortal) {
      return FirstLaunchScreen(
        key: const Key('healthos_first_launch'),
        onSetupNewFacility: () => setState(() => _showLocalSetup = true),
        onJoinFacility: () => setState(() => _showJoinInformation = true),
      );
    }
    // Returning local users must not loop back to the cloud portal.
    // This is an authentication *route*, not a bypass: LoginScreen validates
    // the persisted worker's hashed local PIN before activating the session.
    if (_activeWorker == null && _hasLocalEnrollment && !_showOnlinePortal) {
      return LocalAdminLoginPage(
        key: const Key('healthos_enrolled_station_login'),
        onAuthenticated: _onAuthenticatedLocalWorker,
        onImportAccessFile: () => setState(
          () => _showJoinInformation = true),
      );
    }
    // Account registration and verified online recovery remain accessible.
    return online_portal.ClientPortalApp(
      key: ValueKey(_firstLaunchChoice),
      initiallyAuthenticated: _activeWorker != null,
      onReturningUserPin: () => setState(() {
        _inAdministration = false;
        // On an unregistered device there is no local PIN to unlock.
        // Keep the remote enrollment view rather than loop or fake access.
        if (_hasLocalEnrollment) _showOnlinePortal = false;
      }),
      onOpenClinicalWorkspace: () =>
          setState(() => _inAdministration = false),
      onVerifiedClinicalEntry: (idToken, uid, expiresAt) async {
        await FacilityOidcService.shared.acceptVerifiedFirebaseSession(
            idToken: idToken, uid: uid, expiresAt: expiresAt);
        await _handleOpenClinical();
        if (mounted) setState(() => _inAdministration = false);
      },
      onOpenClinical: (facilityMap) async {
        await _handleOpenClinical(facilityMap);
        if (mounted) setState(() => _inAdministration = false);
      },
      onFacilityRegistered: (facilityMap) async =>
          _handleSaveFacilityFromPortal(facilityMap),
      onSignOut: () {
        _signOut();
        if (mounted) setState(() => _inAdministration = false);
      },
    );
  }

  static const _previewPaidGates = bool.fromEnvironment(
    'HEALTHOS_PREVIEW_PAID_GATES', defaultValue: false);

  String? _paidModuleFor(HealthCentreWorkspace workspace) => switch (workspace) {
    HealthCentreWorkspace.healthPromotion => 'health_promotion',
    HealthCentreWorkspace.hts => 'hts',
    HealthCentreWorkspace.screening => 'tb_screening',
    HealthCentreWorkspace.nhis => 'nhis_billing',
    HealthCentreWorkspace.reports => 'standard_registers',
    HealthCentreWorkspace.monthlyReports ||
    HealthCentreWorkspace.dhims2Reports => 'standard_reports',
    _ => null,
  };

  Widget _buildActiveWorkspace() {
    if (_activeWorker?.canAccessClinical != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('HealthOS')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('This account has no assigned clinical access. '
                'Contact your facility administrator.'),
          ),
        ),
      );
    }
    final workspace = _buildWorkspaceContent();
    if (_activeWorker?.canAccessAdministration == true &&
        _activeWorker?.canAccessClinical == true) {
      return AdministrationActionScope(
        onOpenAdministration: () => setState(() => _inAdministration = true),
        child: workspace,
      );
    }
    return workspace;
  }

  Widget _buildWorkspaceContent() {
    final paidModule = _paidModuleFor(_activeWorkspace);
    if (paidModule != null &&
        (ClinicalLicenceAccess.instance.enforcementEnabled || _previewPaidGates)) {
      final verified = ClinicalLicenceAccess.instance.verifiedLicence;
      if (verified?.canUsePremiumModuleAt(paidModule, DateTime.now()) != true) {
        final label = switch (paidModule) {
          'nhis_billing' => 'NHIS Claims & Billing',
          'standard_registers' => 'Standard Registers',
          'standard_reports' => 'Standard Reports',
          'health_promotion' => 'Health Promotion',
          'hts' => 'Standalone HIV Testing Services',
          'tb_screening' => 'Standalone TB Services',
          _ => 'Optional service',
        };
        return PaidServicePreviewScreen(title: label,
          moduleId: paidModule, onNavigate: _navigateTo);
      }
    }
    switch (_activeWorkspace) {
      case HealthCentreWorkspace.dashboard:
        return DashboardScreen(onNavigate: _navigateTo, onLogout: _signOut);

      case HealthCentreWorkspace.patients:
        if (_registeringPatient) {
          return PatientRegisterScreen(
            onNavigate: _navigateTo,
            onRegistered: (p) {
              setState(() {
                _selectedPatient = p;
                _registeringPatient = false;
              });
            },
            onCancel: () => setState(() => _registeringPatient = false),
          );
        }
        if (_selectedPatient != null) {
          return PatientDossierScreen(
            patient: _selectedPatient!,
            onNavigate: _navigateTo,
            onBack: () => setState(() => _selectedPatient = null),
            onStartOpd: () => setState(() {
              _activeEncounter = null;
              _activeWorkspace = HealthCentreWorkspace.opd;
            }),
            onOpenEncounter: (enc) => setState(() {
              _activeEncounter = enc;
              _activeWorkspace = HealthCentreWorkspace.opd;
            }),
            onStartAnc: () => setState(
                () => _activeWorkspace = HealthCentreWorkspace.maternal),
            onStartCwc: () => setState(
                () => _activeWorkspace = HealthCentreWorkspace.childHealth),
            onStartFp: () => setState(
                () => _activeWorkspace = HealthCentreWorkspace.familyPlanning),
            onStartTb: () => setState(
                () => _activeWorkspace = HealthCentreWorkspace.screening),
            onStartHiv: () =>
                setState(() => _activeWorkspace = HealthCentreWorkspace.hts),
            onStartLab: () => setState(
                () => _activeWorkspace = HealthCentreWorkspace.diagnostics),
          );
        }
        return PatientListScreen(
          onNavigate: _navigateTo,
          onSelectPatient: (p) => setState(() => _selectedPatient = p),
          onRegisterNew: () => setState(() => _registeringPatient = true),
        );

      case HealthCentreWorkspace.opd:
        return OpdEncounterScreen(
          onNavigate: _navigateTo,
          initialPatient: _selectedPatient,
          initialEncounter: _activeEncounter,
          onSaved: () => setState(() {
            _activeEncounter = null;
            _activeWorkspace = HealthCentreWorkspace.dashboard;
          }),
          onCancel: () => setState(() {
            _activeEncounter = null;
            _activeWorkspace = HealthCentreWorkspace.dashboard;
          }),
        );

      case HealthCentreWorkspace.diagnostics:
        return DiagnosticsWorkspaceScreen(
          onBack: () => _navigateTo(HealthCentreWorkspace.services),
          onNavigate: _navigateTo,
        );

      case HealthCentreWorkspace.maternal:
        return MaternalWorkspaceScreen(
          onNavigate: _navigateTo,
          initialPatient: _selectedPatient,
        );

      case HealthCentreWorkspace.childHealth:
        return ChildHealthWorkspaceScreen(
          onNavigate: _navigateTo,
          initialChild: _selectedPatient,
          onOpenDossier: (child) => setState(() {
            _selectedPatient = child;
            _activeWorkspace = HealthCentreWorkspace.patients;
          }),
        );

      case HealthCentreWorkspace.familyPlanning:
        return FpWorkspaceScreen(
          onNavigate: _navigateTo,
          initialPatient: _selectedPatient,
        );

      case HealthCentreWorkspace.homeVisits:
        return HomeVisitsHomeScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.healthPromotion:
        return HealthPromotionWorkspaceScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.screening:
        return ScreeningWorkspaceScreen(
          onNavigate: _navigateTo,
          initialPatient: _selectedPatient,
        );

      case HealthCentreWorkspace.hts:
        final currentFac = HealthCentreLocalStore.instance.currentFacility;
        final onbFac = OnboardingService.instance.facility;
        final facId = currentFac?.id ?? onbFac?.id ?? 'fac-hc-01';
        final facName = currentFac?.name ?? onbFac?.name ?? 'Health Facility';
        HtsPatientIdentity? htsPatient;
        if (_selectedPatient != null) {
          final p = _selectedPatient!;
          DateTime? parsedDob;
          try {
            parsedDob = DateTime.parse(p.dateOfBirth);
          } catch (_) {}
          htsPatient = HtsPatientIdentity(
            id: p.id,
            fullName: p.fullName,
            folderNumber: p.folderNumber,
            dateOfBirth: parsedDob,
            ageYears: p.ageYears > 0 ? p.ageYears : null,
            sex: p.sex,
            phone: p.phone,
            address: p.community,
            nhisNumber: p.nhisNumber,
            ghanaCard: p.ghanaCard,
            mpiId: p.mpiId,
          );
        }
        return HtsWorkspaceScreen(
          facilityId: facId,
          facilityName: facName,
          isHealthCentre: true,
          canInitiateArt: true,
          currentWorkerName:
              _activeWorker?.displayName ?? 'Emmanuel Boateng, PA',
          initialPatient: htsPatient,
          onBack: () => _navigateTo(HealthCentreWorkspace.services),
          onNavigate: _navigateTo,
        );

      case HealthCentreWorkspace.stores:
        return StoresWorkspaceScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.finance:
        return FinanceWorkspaceScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.nhis:
        return NhisWorkspaceScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.reports:
        return StandardRegistersScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.monthlyReports:
        return ReportsWorkspaceScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.dhims2Reports:
        return Dhims2OpdReportsScreen(
          onNavigate: _navigateTo,
          initialTab: Dhims2OpdReportsScreen.requestedTab,
        );

      case HealthCentreWorkspace.services:
        return ServicesHubScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.exchange:
        return ExchangeScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.referrals:
        return ReferralsWorkspaceScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.appointments:
        return AppointmentsScreen(onNavigate: _navigateTo);

      case HealthCentreWorkspace.settings:
        // Defensive fallback for saved navigation state; normal Settings
        // navigation opens a route and preserves the current clinical screen.
        return HealthOsLocalAccessSettingsPage(
          administrator: _activeWorker!,
          onSignOut: _signOut,
        );

      case HealthCentreWorkspace.more:
        return ServicesHubScreen(onNavigate: _navigateTo);
    }
  }
}
