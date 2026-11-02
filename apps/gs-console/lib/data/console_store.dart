import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import '../browser.dart';
import '../services/owner_api.dart';
import '../theme/profile_theme.dart';
import 'models.dart';

class ConsoleStore extends ChangeNotifier {
  ConsoleStore({
    OwnerApi? api,
    this.initiallyAuthenticated = false,
    this.seedDemoData = true,
  }) : api = api ?? OwnerApi() {
    if (seedDemoData) {
      _seedInitialPortfolioData();
    }
  }

  final OwnerApi api;
  final bool initiallyAuthenticated;
  final bool seedDemoData;

  ProfileThemeMode _themeMode = ProfileThemeMode.studioMinimal;
  ProfileThemeMode get themeMode => _themeMode;
  ProfilePalette get palette => ProfilePalette.of(_themeMode);

  bool loading = true;
  bool authenticated = false;
  bool isOfflineWorkspace = true;
  String? error;

  /// Global portfolio app filter ('all', 'healthos', 'emr', 'store', 'church', 'qualicode', 'extract', 'wealth')
  String selectedAppFilter = 'all';
  String query = '';
  String crmStageFilter = 'all';
  String requestFilter = 'all';

  List<Map<String, dynamic>> licences = [];
  List<Map<String, dynamic>> renewals = [];
  List<Map<String, dynamic>> serviceRequests = [];
  List<Map<String, dynamic>> moduleCatalogue = [];
  List<Map<String, dynamic>> activationCodes = [];
  final Map<String, List<CrmInteraction>> clientInteractions = {};

  String? moduleCatalogueError;
  String? serviceRequestError;

  void setThemeMode(ProfileThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    browserSessionSet('gs_console_theme', mode.name);
    notifyListeners();
  }

  void setSelectedAppFilter(String appId) {
    selectedAppFilter = appId;
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setCrmStageFilter(String stage) {
    crmStageFilter = stage;
    notifyListeners();
  }

  void setRequestFilter(String filter) {
    requestFilter = filter;
    notifyListeners();
  }

  void dismissError() {
    error = null;
    notifyListeners();
  }

  Future<void> init() async {
    final savedTheme = browserSessionGet('gs_console_theme');
    if (savedTheme != null) {
      for (final m in ProfileThemeMode.values) {
        if (m.name == savedTheme) {
          _themeMode = m;
          break;
        }
      }
    }

    try {
      authenticated = initiallyAuthenticated || await api.restoreOrExchange();
    } catch (e) {
      error = e.toString();
      authenticated = false;
      api.signOut();
    }

    if (authenticated) {
      try {
        await refreshFromApi();
        isOfflineWorkspace = false;
        error = null;
      } on OwnerException catch (e) {
        if (e.status == 401) {
          api.signOut();
          authenticated = false;
          error = 'Session expired. Please sign in again.';
        } else if (e.status == 403) {
          error =
              'Authenticated, but this identity does not have Platform Owner access. '
              'Check that this account is registered in platform-owner authorities.';
        } else {
          // If local loopback API is not running, remain in On-The-Go CRM Workspace mode cleanly
          isOfflineWorkspace = true;
          if (!seedDemoData) {
            error = 'Signed in, but Owner Console data could not load: $e';
          }
        }
      } catch (e) {
        isOfflineWorkspace = true;
        if (!seedDemoData) {
          error = 'Signed in, but Owner Console data could not load: $e';
        }
      }
    }

    loading = false;
    notifyListeners();
  }

  void enterOfflineWorkspace() {
    authenticated = true;
    isOfflineWorkspace = true;
    error = null;
    if (licences.isEmpty) {
      _seedInitialPortfolioData();
    }
    notifyListeners();
  }

  Future<void> signInEmail(String email, String password) async {
    try {
      await api.signInEmail(email, password);
      await refreshFromApi();
      authenticated = true;
      isOfflineWorkspace = false;
      error = null;
      notifyListeners();
    } catch (e) {
      api.signOut();
      error =
          'GS Console access denied: verify your credentials and ensure your account is explicitly approved as platform owner. $e';
      notifyListeners();
    }
  }

  Future<void> requestPasswordReset(String email) async {
    try {
      await api.requestPasswordReset(email);
      error = 'If your email exists, password-reset instructions have been sent.';
      notifyListeners();
    } catch (e) {
      error = 'Password reset unavailable: $e';
      notifyListeners();
    }
  }

  void signOut() {
    api.signOut();
    authenticated = false;
    notifyListeners();
  }

  Future<void> refreshFromApi() async {
    final remoteLicences = _items(await api.request('/owner/licences'));
    if (remoteLicences.isNotEmpty) {
      licences = remoteLicences.map((l) {
        return {
          'app_id': l['app_id'] ?? 'healthos',
          ...l,
        };
      }).toList();
    }
    try {
      final remoteMods = _items(await api.request('/owner/modules'));
      if (remoteMods.isNotEmpty) {
        moduleCatalogue = remoteMods;
      }
      moduleCatalogueError = null;
    } catch (e) {
      moduleCatalogueError = e.toString();
    }
    final remoteRenewals = _items(await api.request('/owner/licence-renewals'));
    if (remoteRenewals.isNotEmpty) {
      renewals = remoteRenewals;
    }
    try {
      final remoteReqs = _items(await api.request('/owner/service-requests'));
      if (remoteReqs.isNotEmpty) {
        serviceRequests = remoteReqs;
      }
      serviceRequestError = null;
    } catch (e) {
      serviceRequestError = e.toString();
    }
    notifyListeners();
  }

  List<Map<String, dynamic>> _items(Map<String, dynamic> body) =>
      (body['items'] as List? ?? [])
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();

  // ---------------------------------------------------------------------------
  // FILTERED VIEWS FOR UNIVERSAL APP MANAGEMENT & CRM
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> get filteredLicences {
    return licences.where((l) {
      final appId = (l['app_id']?.toString() ?? 'healthos').toLowerCase();
      if (selectedAppFilter != 'all' && appId != selectedAppFilter) {
        return false;
      }
      if (crmStageFilter != 'all') {
        final stage = (l['crm_stage']?.toString() ?? '').toLowerCase();
        final status = (l['status']?.toString() ?? '').toLowerCase();
        if (crmStageFilter == 'leads') {
          if (stage != 'lead' && stage != 'trial' && status != 'lead' && status != 'trial') {
            return false;
          }
        } else if (crmStageFilter == 'active_paid') {
          if (stage != 'active_paid' && status != 'active' && stage != 'active') {
            return false;
          }
        } else if (stage != crmStageFilter && status != crmStageFilter) {
          return false;
        }
      }
      if (query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final hay = '${l['display_name']} ${l['organisation_id']} ${l['facility_id']} '
                '${l['contact_person'] ?? ''} ${l['contact_phone'] ?? ''} '
                '${l['region'] ?? ''} ${l['district'] ?? ''} ${l['app_id'] ?? ''}'
            .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  List<Map<String, dynamic>> get filteredServiceRequests {
    return serviceRequests.where((r) {
      final appId = (r['app_id']?.toString() ?? 'healthos').toLowerCase();
      if (selectedAppFilter != 'all' && appId != selectedAppFilter) {
        return false;
      }
      if (requestFilter == 'all') return true;
      if (requestFilter == 'module') return r['module_id'] != null;
      if (requestFilter == 'custom') {
        return r['service_type'] == 'customisation' && r['module_id'] == null;
      }
      if (requestFilter == 'commercial') {
        return r['service_type'] == 'license_purchase' || appId == 'healthos';
      }
      return r['status'] == requestFilter;
    }).toList();
  }

  List<Map<String, dynamic>> get filteredRenewals {
    return renewals.where((r) {
      final appId = (r['app_id']?.toString() ?? 'healthos').toLowerCase();
      if (selectedAppFilter != 'all' && appId != selectedAppFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  List<Map<String, dynamic>> get filteredActivationCodes {
    return activationCodes.where((c) {
      final appId = (c['app_id']?.toString() ?? 'healthos').toLowerCase();
      if (selectedAppFilter != 'all' && appId != selectedAppFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  int get totalContractValuePesewas {
    var sum = 0;
    for (final l in filteredLicences) {
      if (l['status'] == 'active' || l['crm_stage'] == 'active_paid') {
        sum += (l['deal_value_pesewas'] as int?) ?? 0;
      }
    }
    return sum;
  }

  int get pipelineValuePesewas {
    var sum = 0;
    for (final l in filteredLicences) {
      if (l['crm_stage'] == 'lead' || l['crm_stage'] == 'trial' || l['status'] == 'trial') {
        sum += (l['deal_value_pesewas'] as int?) ?? 0;
      }
    }
    return sum;
  }

  // ---------------------------------------------------------------------------
  // CRM & UNIVERSAL LICENSING ACTIONS
  // ---------------------------------------------------------------------------

  /// Adds a new CRM Client / Facility / Organization for any app in the portfolio.
  void addCrmClient({
    required String displayName,
    required String organisationName,
    required String appId,
    required String editionPlan,
    required String contactPerson,
    required String contactPhone,
    required String contactEmail,
    required String region,
    required String district,
    required String crmStage,
    required int dealValuePesewas,
    String notes = '',
    String? customFacilityId,
  }) {
    final prefix = appId.toUpperCase().substring(0, min(3, appId.length));
    final randomNum = 1000 + Random().nextInt(9000);
    final facilityId = (customFacilityId != null && customFacilityId.trim().isNotEmpty)
        ? customFacilityId.trim()
        : '$prefix-FAC-$randomNum';
    final nowIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final isPaidActive = crmStage == 'active_paid';
    final isTrial = crmStage == 'trial';

    final appDef = PortfolioAppDef.byId(appId);
    final defaultModules = <String>[];
    if (appId == 'healthos') {
      defaultModules.add('healthos_core_free');
    }

    final newClient = <String, dynamic>{
      'facility_id': facilityId,
      'organisation_id': organisationName.isEmpty ? displayName : organisationName,
      'display_name': displayName,
      'app_id': appId,
      'app_name': appDef.name,
      'contact_person': contactPerson,
      'contact_phone': contactPhone,
      'contact_email': contactEmail,
      'region': region,
      'district': district,
      'subdistrict': district,
      'crm_stage': crmStage,
      'status': isPaidActive ? 'active' : (isTrial ? 'trial' : 'pending_approval'),
      'onboarding_state': isPaidActive ? 'active' : 'review',
      'deal_value_pesewas': dealValuePesewas,
      'payment_verified': isPaidActive ? 1 : 0,
      'registered_at': nowIso,
      'expires_at': DateTime.now()
          .toUtc()
          .add(Duration(days: isTrial ? 30 : 365))
          .toIso8601String()
          .substring(0, 10),
      'owner_notes': notes,
      'entitlements': {
        'plan': editionPlan,
        'premium_modules': defaultModules,
      },
    };

    licences.insert(0, newClient);
    clientInteractions[facilityId] = [
      CrmInteraction(
        id: 'int_${DateTime.now().millisecondsSinceEpoch}',
        timestamp: nowIso,
        channel: 'CRM Onboarding',
        summary: 'Created ${appDef.name} client profile ($editionPlan) — ${formatGhsPesewas(dealValuePesewas)}.',
      ),
    ];
    notifyListeners();
  }

  /// Logs a CRM call, WhatsApp chat, demo, or follow-up note on the go.
  void addCrmInteraction({
    required String facilityId,
    required String channel,
    required String summary,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String().substring(0, 16).replaceAll('T', ' ');
    final list = clientInteractions.putIfAbsent(facilityId, () => []);
    list.insert(
      0,
      CrmInteraction(
        id: 'int_${DateTime.now().millisecondsSinceEpoch}',
        timestamp: nowIso,
        channel: channel,
        summary: summary,
      ),
    );
    notifyListeners();
  }

  /// Updates a client's CRM stage, edition plan, or notes.
  void updateClientCrmDetails({
    required String facilityId,
    required String crmStage,
    required String planEdition,
    required int dealValuePesewas,
    required String contactPerson,
    required String contactPhone,
    required String ownerNotes,
    required String expiresAt,
  }) {
    final idx = licences.indexWhere((l) => l['facility_id'] == facilityId);
    if (idx == -1) return;
    final current = Map<String, dynamic>.from(licences[idx]);
    final entitlements = Map<String, dynamic>.from(
      (current['entitlements'] as Map?) ?? {},
    );
    entitlements['plan'] = planEdition;

    current['crm_stage'] = crmStage;
    if (crmStage == 'active_paid' || crmStage == 'community') {
      current['status'] = 'active';
      current['onboarding_state'] = 'active';
    } else if (crmStage == 'suspended') {
      current['status'] = 'suspended';
      current['onboarding_state'] = 'suspended';
    } else if (crmStage == 'trial') {
      current['status'] = 'trial';
    }
    current['deal_value_pesewas'] = dealValuePesewas;
    current['contact_person'] = contactPerson;
    current['contact_phone'] = contactPhone;
    current['owner_notes'] = ownerNotes;
    current['expires_at'] = expiresAt;
    current['entitlements'] = entitlements;

    licences[idx] = current;
    addCrmInteraction(
      facilityId: facilityId,
      channel: 'License / CRM Update',
      summary: 'Updated plan to "$planEdition" ($crmStage), expiry $expiresAt.',
    );
    notifyListeners();
  }

  /// Approves Community or Commercial Edition access for a client/facility.
  Future<void> approveClientAccess(
    Map<String, dynamic> facility, {
    String? editionOverride,
  }) async {
    final id = facility['facility_id']?.toString() ?? '';
    final appId = facility['app_id']?.toString() ?? 'healthos';
    if (!isOfflineWorkspace && id.isNotEmpty) {
      await api.request('/owner/facilities/$id/community-approval', method: 'POST');
      await refreshFromApi();
      return;
    }

    final idx = licences.indexWhere((l) => l['facility_id'] == id);
    if (idx != -1) {
      final updated = Map<String, dynamic>.from(licences[idx]);
      final ent = Map<String, dynamic>.from((updated['entitlements'] as Map?) ?? {});
      final isCommercialApp = appId == 'healthos';
      ent['plan'] = editionOverride ??
          (isCommercialApp
              ? 'Primary Care Bundle (Core + OPD, Maternal, Child, Community)'
              : 'community');
      if (isCommercialApp) {
        final mods = List<String>.from((ent['premium_modules'] as List?) ?? []);
        if (!mods.contains('healthos_core_free')) {
          mods.add('healthos_core_free');
        }
        ent['premium_modules'] = mods;
      }
      updated['status'] = 'active';
      updated['onboarding_state'] = 'active';
      updated['crm_stage'] = isCommercialApp ? 'active_paid' : 'community';
      updated['entitlements'] = ent;
      licences[idx] = updated;
      addCrmInteraction(
        facilityId: id,
        channel: 'License Action',
        summary: 'Approved signed ${ent['plan']} license access.',
      );
      notifyListeners();
    }
  }

  /// Updates active premium/commercial modules for any client and app.
  Future<void> updateClientModules(
    Map<String, dynamic> facility,
    List<String> selectedModules,
  ) async {
    final id = facility['facility_id']?.toString() ?? '';
    if (!isOfflineWorkspace && id.isNotEmpty) {
      await api.request(
        '/owner/facilities/$id/premium-modules',
        method: 'POST',
        body: {'premium_modules': selectedModules},
      );
      await refreshFromApi();
      return;
    }

    final idx = licences.indexWhere((l) => l['facility_id'] == id);
    if (idx != -1) {
      final updated = Map<String, dynamic>.from(licences[idx]);
      final ent = Map<String, dynamic>.from((updated['entitlements'] as Map?) ?? {});
      ent['premium_modules'] = selectedModules;
      updated['entitlements'] = ent;
      licences[idx] = updated;
      addCrmInteraction(
        facilityId: id,
        channel: 'Module Entitlement',
        summary: 'Signed module entitlements: ${selectedModules.isEmpty ? "None" : selectedModules.join(", ")}.',
      );
      notifyListeners();
    }
  }

  /// Generates a 16-digit one-time activation code for a client & module/app.
  Future<Map<String, dynamic>> issueActivationCode({
    required String facilityId,
    required String moduleId,
  }) async {
    if (!isOfflineWorkspace) {
      final response = await api.request(
        '/owner/facilities/$facilityId/activation-codes',
        method: 'POST',
        body: {'module_id': moduleId},
      );
      return response;
    }

    final client = licences.firstWhere(
      (l) => l['facility_id'] == facilityId,
      orElse: () => {'display_name': facilityId, 'app_id': 'healthos'},
    );
    final appId = client['app_id']?.toString() ?? 'healthos';
    final appDef = PortfolioAppDef.byId(appId);
    final modDef = appDef.modules.firstWhere(
      (m) => m.id == moduleId,
      orElse: () => AppModuleDef(
        id: moduleId,
        appId: appId,
        title: moduleId,
        description: 'Universal module entitlement',
      ),
    );

    final rng = Random.secure();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String group(int len) =>
        List.generate(len, (_) => chars[rng.nextInt(chars.length)]).join();
    final prefix = appId.toUpperCase().substring(0, min(2, appId.length));
    final code = '$prefix${group(2)}-${group(4)}-${group(4)}-${group(4)}';
    final now = DateTime.now().toUtc();
    final expires = now.add(const Duration(days: 14)).toIso8601String().substring(0, 10);

    final record = <String, dynamic>{
      'id': 'code_${now.millisecondsSinceEpoch}',
      'facility_id': facilityId,
      'facility_name': client['display_name'] ?? facilityId,
      'app_id': appId,
      'app_name': appDef.name,
      'module_id': moduleId,
      'module_title': modDef.title,
      'activation_code': code,
      'issued_at': now.toIso8601String().substring(0, 10),
      'expires_at': expires,
      'redeemed_at': null,
      'revoked_at': null,
    };

    activationCodes.insert(0, record);
    addCrmInteraction(
      facilityId: facilityId,
      channel: 'Activation Code',
      summary: 'Issued one-time activation code for ${modDef.title} (expires $expires).',
    );
    notifyListeners();
    return record;
  }

  /// Revokes an unredeemed activation code.
  Future<void> revokeActivationCode(String facilityId, String codeId) async {
    if (!isOfflineWorkspace) {
      await api.request(
        '/owner/facilities/$facilityId/activation-codes/$codeId',
        method: 'PATCH',
      );
      return;
    }
    final idx = activationCodes.indexWhere((c) => c['id'] == codeId);
    if (idx != -1) {
      final updated = Map<String, dynamic>.from(activationCodes[idx]);
      updated['revoked_at'] = DateTime.now().toUtc().toIso8601String().substring(0, 10);
      activationCodes[idx] = updated;
      notifyListeners();
    }
  }

  /// Exports a signed JSON license file for offline installation.
  Future<void> exportSignedLicense(Map<String, dynamic> licence) async {
    final facilityId = licence['facility_id']?.toString() ?? 'facility';
    final appId = licence['app_id']?.toString() ?? 'healthos';
    if (!isOfflineWorkspace) {
      final result = await api.request(
        '/owner/licences/$facilityId/export',
        method: 'POST',
        body: {
          'status': licence['status'],
          'expires_at': licence['expires_at'],
        },
      );
      downloadJson(
        '$appId-licence-$facilityId.json',
        const JsonEncoder.withIndent('  ').convert({
          'signed_licence': result['signed_licence'],
          'claims': result['claims'],
        }),
      );
      return;
    }

    final issuedAt = DateTime.now().toUtc().toIso8601String();
    final claims = {
      'issuer': 'godsway-sackey.org',
      'app_id': appId,
      'facility_id': facilityId,
      'organisation_id': licence['organisation_id'],
      'display_name': licence['display_name'],
      'status': licence['status'],
      'plan': (licence['entitlements'] as Map?)?['plan'] ?? 'commercial',
      'premium_modules': (licence['entitlements'] as Map?)?['premium_modules'] ?? [],
      'issued_at': issuedAt,
      'expires_at': licence['expires_at'],
    };
    final encodedClaims = base64Url.encode(utf8.encode(jsonEncode(claims)));
    downloadJson(
      '$appId-licence-$facilityId.json',
      const JsonEncoder.withIndent('  ').convert({
        'signed_licence': 'gs.v1.$encodedClaims.sig_${facilityId.toLowerCase()}',
        'claims': claims,
      }),
    );
    addCrmInteraction(
      facilityId: facilityId,
      channel: 'License Export',
      summary: 'Exported signed $appId license bundle ($appId-licence-$facilityId.json).',
    );
  }

  /// Verifies payment reference for a renewal request.
  void verifyRenewalPayment(String renewalId, String paymentRef) {
    final idx = renewals.indexWhere((r) => r['id'] == renewalId);
    if (idx == -1) return;
    final updated = Map<String, dynamic>.from(renewals[idx]);
    updated['payment_verified'] = 1;
    updated['payment_reference'] = paymentRef;
    updated['payment_verified_at'] = DateTime.now().toUtc().toIso8601String();
    renewals[idx] = updated;
    notifyListeners();
  }

  /// Reviews and approves/declines a license renewal.
  Future<void> reviewRenewal(
    Map<String, dynamic> renewal,
    String status, {
    String? expiryDate,
  }) async {
    final id = renewal['id']?.toString() ?? '';
    if (!isOfflineWorkspace && id.isNotEmpty) {
      await api.request(
        '/owner/licence-renewals/$id',
        method: 'PATCH',
        body: {
          'status': status,
          if (status == 'approved' && expiryDate != null)
            'expires_at': '${expiryDate}T23:59:59Z',
        },
      );
      await refreshFromApi();
      return;
    }

    final idx = renewals.indexWhere((r) => r['id'] == id);
    if (idx != -1) {
      final updated = Map<String, dynamic>.from(renewals[idx]);
      updated['status'] = status;
      if (expiryDate != null) {
        updated['expires_at'] = expiryDate;
      }
      renewals[idx] = updated;

      if (status == 'approved') {
        final facId = renewal['facility_id']?.toString() ?? '';
        final licIdx = licences.indexWhere((l) => l['facility_id'] == facId);
        if (licIdx != -1) {
          final lic = Map<String, dynamic>.from(licences[licIdx]);
          lic['status'] = 'active';
          lic['crm_stage'] = 'active_paid';
          if (expiryDate != null) lic['expires_at'] = expiryDate;
          licences[licIdx] = lic;
        }
      }
      notifyListeners();
    }
  }

  /// Reviews and updates a service or module activation request.
  Future<void> updateServiceRequest({
    required String requestId,
    required String status,
    required String ownerNotes,
    required String ownerResponse,
  }) async {
    if (!isOfflineWorkspace) {
      await api.request(
        '/owner/service-requests/$requestId',
        method: 'PATCH',
        body: {
          'status': status,
          'owner_notes': ownerNotes,
          'owner_response': ownerResponse,
        },
      );
      await refreshFromApi();
      return;
    }

    final idx = serviceRequests.indexWhere((r) => r['id'] == requestId);
    if (idx != -1) {
      final updated = Map<String, dynamic>.from(serviceRequests[idx]);
      updated['status'] = status;
      updated['owner_notes'] = ownerNotes;
      updated['owner_response'] = ownerResponse;
      serviceRequests[idx] = updated;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // SEED REALISTIC HEALTHOS (FOR SALE) & UNIVERSAL PORTFOLIO CRM DATA
  // ---------------------------------------------------------------------------

  void _seedInitialPortfolioData() {
    moduleCatalogue = [
      for (final app in PortfolioAppDef.catalog)
        for (final mod in app.modules) mod.toMap(),
    ];

    licences = [
      {
        'facility_id': 'HOS-ACC-1042',
        'organisation_id': 'St. Raphael Specialist Hospital',
        'display_name': 'St. Raphael Specialist Hospital — East Legon',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'contact_person': 'Dr. Kwame Mensah (Medical Director)',
        'contact_phone': '+233 24 481 9021',
        'contact_email': 'admin@straphaelhospital.org.gh',
        'region': 'Greater Accra',
        'district': 'Ayawaso West',
        'subdistrict': 'East Legon',
        'crm_stage': 'active_paid',
        'status': 'active',
        'onboarding_state': 'active',
        'deal_value_pesewas': 960000, // GH₵ 9,600.00
        'payment_verified': 1,
        'payment_reference': 'MOMO-GH-20261018-9941',
        'registered_at': '2026-09-15',
        'expires_at': '2027-09-15',
        'owner_notes': 'Comprehensive Hospital Suite with OPD, Maternal, Child, HIV, TB, NHIS & Advanced Analytics (Standard Registers & Reports included free).',
        'entitlements': {
          'plan': 'Comprehensive Hospital Suite (All 8 Clinical Groups)',
          'premium_modules': [
            'healthos_core_free',
            'healthos_opd',
            'healthos_maternal',
            'healthos_child',
            'healthos_community',
            'healthos_hiv',
            'healthos_tb',
            'healthos_nhis',
            'healthos_analytics',
          ],
        },
      },
      {
        'facility_id': 'HOS-KUM-2019',
        'organisation_id': 'Bethel Maternity & Polyclinic',
        'display_name': 'Bethel Polyclinic — Kumasi',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'contact_person': 'Sister Grace Osei (Facility Administrator)',
        'contact_phone': '+233 20 733 4182',
        'contact_email': 'grace.osei@bethelclinic.gh',
        'region': 'Ashanti',
        'district': 'Kumasi Metro',
        'subdistrict': 'Bantama',
        'crm_stage': 'trial',
        'status': 'trial',
        'onboarding_state': 'review',
        'deal_value_pesewas': 660000, // GH₵ 6,600.00 quoted
        'payment_verified': 0,
        'registered_at': '2026-10-20',
        'expires_at': '2026-11-20',
        'owner_notes': 'Evaluating HealthOS Clinic Standard + NHIS Claims & Lab module. Invoice sent; awaiting MoMo confirmation.',
        'entitlements': {
          'plan': '30-Day Evaluation Trial',
          'premium_modules': [
            'healthos_core_license',
            'nhis_claims_gdrg',
          ],
        },
      },
      {
        'facility_id': 'HOS-TAK-3088',
        'organisation_id': 'Western Coastal Medical Centre',
        'display_name': 'Coastal Medical Centre — Takoradi',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'contact_person': 'Mr. Ebo Quansah (Operations Lead)',
        'contact_phone': '+233 55 912 0034',
        'contact_email': 'ops@coastalmedical.com.gh',
        'region': 'Western',
        'district': 'Sekondi-Takoradi',
        'subdistrict': 'Airport Ridge',
        'crm_stage': 'lead',
        'status': 'pending_approval',
        'onboarding_state': 'review',
        'deal_value_pesewas': 820000, // GH₵ 8,200.00
        'payment_verified': 0,
        'registered_at': '2026-10-29',
        'expires_at': '2026-11-29',
        'owner_notes': 'Requested commercial quote for HealthOS + Lab Diagnostics + Cloud Backup.',
        'entitlements': {
          'plan': 'Clinic Standard (Commercial)',
          'premium_modules': <String>[],
        },
      },
      {
        'facility_id': 'EMR-ER-4102',
        'organisation_id': 'Ghana Health Service — Birim South',
        'display_name': 'Achiase Health Centre',
        'app_id': 'emr',
        'app_name': 'EMR',
        'contact_person': 'PA-C Samuel Boateng',
        'contact_phone': '+233 24 310 5589',
        'contact_email': 'achiase.hc@ghs.gov.gh',
        'region': 'Eastern',
        'district': 'Birim South',
        'subdistrict': 'Achiase',
        'crm_stage': 'active_paid',
        'status': 'active',
        'onboarding_state': 'active',
        'deal_value_pesewas': 215000, // GH₵ 2,150.00 add-on modules
        'payment_verified': 1,
        'registered_at': '2026-08-10',
        'expires_at': '2027-08-10',
        'owner_notes': 'Using free Community EMR core with paid NHIS Claim Pack and District Cloud Backup.',
        'entitlements': {
          'plan': 'community',
          'premium_modules': ['emr_opd_core', 'emr_nhis_export', 'emr_district_sync'],
        },
      },
      {
        'facility_id': 'STR-ACC-5011',
        'organisation_id': 'Makola Wholesale Provisions Ltd',
        'display_name': 'Makola Mega Store & Mart',
        'app_id': 'store',
        'app_name': 'Store',
        'contact_person': 'Madam Abena Serwaa',
        'contact_phone': '+233 24 600 7712',
        'contact_email': 'abena@makolamart.gh',
        'region': 'Greater Accra',
        'district': 'Accra Metro',
        'subdistrict': 'Central Business District',
        'crm_stage': 'active_paid',
        'status': 'active',
        'onboarding_state': 'active',
        'deal_value_pesewas': 200000, // GH₵ 2,000.00
        'payment_verified': 1,
        'registered_at': '2026-09-01',
        'expires_at': '2027-09-01',
        'owner_notes': 'Merchant Pro with Multi-Cashier Sync across 3 shop counters.',
        'entitlements': {
          'plan': 'Merchant Pro',
          'premium_modules': ['store_pos_core', 'store_multi_branch', 'store_supplier_analytics'],
        },
      },
      {
        'facility_id': 'CHU-VOL-6024',
        'organisation_id': 'Evangelical Presbyterian Parish Ho',
        'display_name': 'EP Church Ho-Bankoe Parish',
        'app_id': 'church',
        'app_name': 'Church',
        'contact_person': 'Rev. Courage Dogbe / Elder Kafui',
        'contact_phone': '+233 20 814 3390',
        'contact_email': 'office@epchurchbankoe.org',
        'region': 'Volta',
        'district': 'Ho Municipal',
        'subdistrict': 'Bankoe',
        'crm_stage': 'active_paid',
        'status': 'active',
        'onboarding_state': 'active',
        'deal_value_pesewas': 165000, // GH₵ 1,650.00
        'payment_verified': 1,
        'registered_at': '2026-07-12',
        'expires_at': '2027-07-12',
        'owner_notes': 'Parish Plus with Visitor SMS follow-up and encrypted elder cashbook backup.',
        'entitlements': {
          'plan': 'Parish Plus',
          'premium_modules': ['church_core', 'church_sms_followup', 'church_encrypted_backup'],
        },
      },
      {
        'facility_id': 'QLC-UG-7004',
        'organisation_id': 'School of Public Health Research Unit',
        'display_name': 'UG Public Health Qualitative Lab',
        'app_id': 'qualicode',
        'app_name': 'QualiCode',
        'contact_person': 'Dr. Efua Mensima',
        'contact_phone': '+233 50 229 8411',
        'contact_email': 'emensima@ug.edu.gh',
        'region': 'Greater Accra',
        'district': 'Ayawaso West',
        'subdistrict': 'Legon',
        'crm_stage': 'active_paid',
        'status': 'active',
        'onboarding_state': 'active',
        'deal_value_pesewas': 150000, // GH₵ 1,500.00
        'payment_verified': 1,
        'registered_at': '2026-10-01',
        'expires_at': '2027-10-01',
        'owner_notes': 'Licensed Research Lab Pro for 6 graduate coders.',
        'entitlements': {
          'plan': 'Research Lab Pro',
          'premium_modules': ['qualicode_intercoder'],
        },
      },
      {
        'facility_id': 'MYH-ACC-8015',
        'organisation_id': 'Maternal & Family Wellness Network',
        'display_name': 'myHealth — Accra Maternal Companion Cohort',
        'app_id': 'myhealth',
        'app_name': 'myHealth',
        'contact_person': 'Midwife Ama Boateng',
        'contact_phone': '+233 24 619 3304',
        'contact_email': 'ama.boateng@myhealth.gh',
        'region': 'Greater Accra',
        'district': 'La Dade-Kotopon',
        'subdistrict': 'Labone',
        'crm_stage': 'active_paid',
        'status': 'active',
        'onboarding_state': 'active',
        'deal_value_pesewas': 60000, // GH₵ 600.00
        'payment_verified': 1,
        'registered_at': '2026-10-12',
        'expires_at': '2027-10-12',
        'owner_notes': 'Clinic Patient Companion cohort with QR encounter sync to HealthOS.',
        'entitlements': {
          'plan': 'Clinic Patient Companion',
          'premium_modules': ['myhealth_core_vault', 'myhealth_clinic_sync'],
        },
      },
    ];

    clientInteractions['HOS-ACC-1042'] = [
      const CrmInteraction(
        id: 'int_1',
        timestamp: '2026-10-24 14:30',
        channel: 'Onsite Demo',
        summary: 'Completed LAN Hub & NHIS G-DRG claims training for 12 clinicians.',
      ),
      const CrmInteraction(
        id: 'int_2',
        timestamp: '2026-09-15 10:15',
        channel: 'License Issued',
        summary: 'Verified GH₵ 9,600.00 annual payment and issued signed Hospital Pro entitlement.',
      ),
    ];

    clientInteractions['HOS-KUM-2019'] = [
      const CrmInteraction(
        id: 'int_3',
        timestamp: '2026-10-28 09:20',
        channel: 'WhatsApp',
        summary: 'Sent pro-forma invoice for HealthOS Clinic Standard + NHIS & Lab modules.',
      ),
    ];

    activationCodes = [
      {
        'id': 'code_seed_1',
        'facility_id': 'HOS-ACC-1042',
        'facility_name': 'St. Raphael Specialist Hospital — East Legon',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'module_id': 'nhis_claims_gdrg',
        'module_title': 'NHIS Claims & G-DRG Bundler',
        'activation_code': 'HO8K-92M4-PL7Q-33WX',
        'issued_at': '2026-09-16',
        'expires_at': '2026-09-30',
        'redeemed_at': '2026-09-16',
        'revoked_at': null,
      },
      {
        'id': 'code_seed_2',
        'facility_id': 'HOS-KUM-2019',
        'facility_name': 'Bethel Polyclinic — Kumasi',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'module_id': 'healthos_core_license',
        'module_title': 'HealthOS Full Commercial Core License',
        'activation_code': 'HO4N-77B2-KC9T-51ZR',
        'issued_at': '2026-10-28',
        'expires_at': '2026-11-11',
        'redeemed_at': null,
        'revoked_at': null,
      },
      {
        'id': 'code_seed_3',
        'facility_id': 'STR-ACC-5011',
        'facility_name': 'Makola Mega Store & Mart',
        'app_id': 'store',
        'app_name': 'Store',
        'module_id': 'store_multi_branch',
        'module_title': 'Multi-Cashier & Branch Sync',
        'activation_code': 'ST2P-64D9-WR5H-88YJ',
        'issued_at': '2026-09-02',
        'expires_at': '2026-09-16',
        'redeemed_at': '2026-09-03',
        'revoked_at': null,
      },
    ];

    renewals = [
      {
        'id': 'ren_101',
        'facility_id': 'HOS-KUM-2019',
        'display_name': 'Bethel Polyclinic — Kumasi',
        'organisation_name': 'Bethel Maternity & Polyclinic',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'amount_pesewas': 660000,
        'requested_at': '2026-10-29T10:00:00Z',
        'status': 'requested',
        'payment_verified': 1,
        'payment_reference': 'BNK-GCB-20261030-4418',
        'payment_verified_at': '2026-10-30T14:20:00Z',
      },
      {
        'id': 'ren_102',
        'facility_id': 'EMR-ER-4102',
        'display_name': 'Achiase Health Centre',
        'organisation_name': 'Ghana Health Service — Birim South',
        'app_id': 'emr',
        'app_name': 'EMR',
        'amount_pesewas': 120000,
        'requested_at': '2026-10-30T08:15:00Z',
        'status': 'requested',
        'payment_verified': 0,
        'payment_reference': null,
        'payment_verified_at': null,
      },
    ];

    serviceRequests = [
      {
        'id': 'req_201',
        'facility_id': 'HOS-KUM-2019',
        'facility_name': 'Bethel Polyclinic — Kumasi',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'service_type': 'license_purchase',
        'module_id': 'lab_diagnostics_suite',
        'title': 'Convert 30-Day Trial to Full Commercial HealthOS + Lab Suite',
        'details': 'We have completed our 10-day evaluation and paid via GCB Bank transfer. Please activate full Clinic Standard + NHIS + Laboratory Suite.',
        'status': 'new',
        'requested_at': '2026-10-30',
        'owner_notes': 'GCB Bank slip received; ready to issue 16-digit activation code.',
        'owner_response': '',
      },
      {
        'id': 'req_202',
        'facility_id': 'HOS-TAK-3088',
        'facility_name': 'Coastal Medical Centre — Takoradi',
        'app_id': 'healthos',
        'app_name': 'HealthOS',
        'service_type': 'customisation',
        'module_id': null,
        'title': 'Onsite LAN Hub Setup & Staff Onboarding (15 Workstations)',
        'details': 'Requesting 3-day onsite deployment and custom maritime occupational health register setup in Takoradi.',
        'status': 'quoted',
        'requested_at': '2026-10-29',
        'owner_notes': 'Quoted GH₵ 8,200.00 including annual license + 3-day onsite setup.',
        'owner_response': 'Pro-forma quotation sent to Mr. Ebo Quansah. Ready to schedule onsite visit upon confirmation.',
      },
      {
        'id': 'req_203',
        'facility_id': 'STR-ACC-5011',
        'facility_name': 'Makola Mega Store & Mart',
        'app_id': 'store',
        'app_name': 'Store',
        'service_type': 'module_activation',
        'module_id': 'store_supplier_analytics',
        'title': 'Add 2 Additional Cashier Tablets to Branch Sync',
        'details': 'Expanding wholesale annex counter; need activation code for 2 new Android tablets.',
        'status': 'in_progress',
        'requested_at': '2026-10-27',
        'owner_notes': 'Issued multi-branch sync code.',
        'owner_response': 'Your activation code has been generated and shared.',
      },
    ];
  }
}

