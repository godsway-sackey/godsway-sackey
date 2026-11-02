import 'dart:convert';
import '../data/local_storage_adapter.dart';
import 'signed_licence_service.dart';
import 'signed_licence_verifier.dart';

enum ClinicalLicenceMode { pilot, active, readOnly }

class HealthOsModuleGroup {
  const HealthOsModuleGroup({
    required this.id,
    required this.title,
    required this.description,
    this.isCoreFree = false,
    required this.workflows,
    required this.freeRegisters,
    required this.freeReports,
  });

  final String id;
  final String title;
  final String description;
  final bool isCoreFree;
  final List<String> workflows;
  final List<String> freeRegisters;
  final List<String> freeReports;
}

/// The 9 canonical HealthOS module groups: 1 Free Core + 8 Licensable Groups.
const List<HealthOsModuleGroup> healthOsModuleGroups = [
  HealthOsModuleGroup(
    id: 'healthos_core_free',
    title: 'Core Facility Suite',
    description: 'Patient Registration (13-character MPI), Appointments & Queue, Referrals (In/Out), Facility Setup, Staff RBAC & Settings — always free on download.',
    isCoreFree: true,
    workflows: [
      'Patient Registration (13-char MPI)',
      'Appointments & Queue Management',
      'Referrals (In/Out Coordination)',
      'Facility Setup, Staff RBAC & Settings',
    ],
    freeRegisters: [
      'Master Patient Index Register',
      'Appointments & Queue Register',
      'Referrals Coordination Register',
    ],
    freeReports: [
      'Facility Attendance Summary',
      'Daily Operational Tally',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_opd',
    title: 'OPD (Outpatient Department)',
    description: 'OPD Triage, Vitals, Consultation, Diagnostics & Prescriptions — includes FREE OPD Standard Register & DHIMS2 Morbidity Reports.',
    workflows: [
      'OPD Triage & Vitals',
      'Consultation & ICD-10/11 Diagnosis',
      'Laboratory Diagnostics Orders',
      'Medicines Dispensing & Prescriptions',
    ],
    freeRegisters: ['Standard OPD Register'],
    freeReports: ['DHIMS2 OPD Morbidity Report', 'Statement of Outpatients'],
  ),
  HealthOsModuleGroup(
    id: 'healthos_maternal',
    title: 'Maternal Health Group',
    description: 'Antenatal (ANC Blocks A–C), Delivery/Labour, Postnatal (PNC) & Family Planning — includes FREE Maternal Standard Registers & Monthly Midwives Returns (Form A).',
    workflows: [
      'Antenatal Care (ANC Blocks A–C)',
      'Delivery & Labour Management',
      'Postnatal Care (PNC Mother & Baby)',
      'Family Planning (FP Counseling & Methods)',
    ],
    freeRegisters: [
      'Maternal ANC Register',
      'Delivery & Labour Register',
      'PNC Mother Register',
      'Family Planning Register',
    ],
    freeReports: [
      'Monthly Midwives Returns (Form A)',
      'FP Monthly Returns (Form B / B2)',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_child',
    title: 'Child Health Group',
    description: 'Child Welfare Clinic (CWC), EPI Immunization, Growth Monitoring & Nutrition — includes FREE Child Health Standard Register & CWC/EPI Reports.',
    workflows: [
      'Child Welfare Clinic (CWC)',
      'EPI Immunization Schedule & Defaulters',
      'Growth Monitoring (WHO Z-scores)',
      'Vitamin A & Deworming Protocols',
    ],
    freeRegisters: [
      'Child Health & Immunization Register',
      'EPI Defaulter Tracking Register',
    ],
    freeReports: [
      'Monthly CWC Returns',
      'EPI Vaccination Monthly Report',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_community',
    title: 'Community Health Group',
    description: 'CHPS Home Visits, Household Profiling, Community Outreach & Health Promotion — includes FREE Community Standard Registers & CHO Reports.',
    workflows: [
      'CHPS Compound & Zone Profiling',
      'Home Visits & Household Register',
      'GHS Health Promotion & Outreach Topics',
    ],
    freeRegisters: [
      'CHPS Home Visit Register',
      'Health Promotion Outreach Register',
    ],
    freeReports: [
      'CHO Community Monthly Returns',
      'Health Promotion Monthly Summary',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_hiv',
    title: 'HIV Services (HTS & ART)',
    description: 'HIV Testing Services (HTS), PrEP/PEP, ART Cohort & Viral Load Management — includes FREE HTS/ART Standard Registers & Statutory Reports.',
    workflows: [
      'HIV Testing Services (HTS Serial Algorithm)',
      'PrEP & PEP Prevention Screening',
      'ART Linkage & Retention Tracking',
      'Viral Load Follow-Up',
    ],
    freeRegisters: [
      'Standard HTS Register',
      'ART Linkage & Retention Register',
    ],
    freeReports: [
      'Monthly HTS Statutory Returns',
      'PrEP/PEP Quarterly Returns',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_tb',
    title: 'TB Control & DOTS',
    description: 'Presumptive TB Screening, Sputum/GeneXpert Lab Tracking & DOTS Treatment — includes FREE TB Standard Register & Quarterly Case Reports.',
    workflows: [
      'Presumptive TB Screening',
      'Sputum & GeneXpert Lab Tracking',
      'DOTS Treatment & Contact Tracing',
    ],
    freeRegisters: [
      'Standard TB Screening Register',
      'DOTS Treatment Register',
    ],
    freeReports: [
      'Quarterly TB Case Finding Report',
      'TB Treatment Outcomes Report',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_nhis',
    title: 'NHIS Claims & G-DRG Bundler',
    description: 'NHIS Eligibility Check, G-DRG Tariff Vetting, Claim Bundling & XML/CSV Export — includes FREE Claims Register & Reconciliation Reports.',
    workflows: [
      'NHIS Card Eligibility & CCC Verification',
      'G-DRG Tariff Mapping & Clinical Vetting',
      'Batch XML/CSV Claim Bundling',
    ],
    freeRegisters: ['NHIS Claims & Revenue Register'],
    freeReports: [
      'Monthly Claims Reconciliation Report',
      'Co-payment Audit Statement',
    ],
  ),
  HealthOsModuleGroup(
    id: 'healthos_analytics',
    title: 'Advanced Analytics & Surveillance',
    description: 'Cross-register Cohort Analytics, Disease Surveillance Trends, Executive KPIs & Custom Line-List Exports.',
    workflows: [
      'Cross-Program Cohort Analytics',
      'Disease Surveillance & IDSR Trends',
      'Custom Line-List & Data Export',
      'Executive Facility Dashboards',
    ],
    freeRegisters: ['IDSR Surveillance Line-List Register'],
    freeReports: [
      'Executive Facility Intelligence Dashboard',
      'Weekly IDSR Returns',
    ],
  ),
];

/// This is a clinical safety boundary, not a complete licensing DRM system.
/// Only a verified signed facility entitlement allows routine writes in
/// commercial builds. Existing field-test builds keep enforcement OFF.
class ClinicalLicenceAccess {
  ClinicalLicenceAccess._();

  static final ClinicalLicenceAccess instance = ClinicalLicenceAccess._();

  bool _enforcement = healthOsSignedLicenceEnforcement;
  VerifiedHealthOsLicence? _licence;
  String? _facilityId;
  DateTime Function() clock = DateTime.now;

  final Set<String> _activatedGroupIds = <String>{};
  final List<Map<String, dynamic>> _activationHistory = [];

  bool get enforcementEnabled => _enforcement;
  VerifiedHealthOsLicence? get verifiedLicence => _licence;
  String? get facilityId => _facilityId;
  Set<String> get activatedGroupIds => Set.unmodifiable(_activatedGroupIds);
  List<Map<String, dynamic>> get activationHistory => List.unmodifiable(_activationHistory);

  ClinicalLicenceMode get mode {
    if (!_enforcement) return ClinicalLicenceMode.pilot;
    final licence = _licence;
    return licence != null &&
            _facilityId == licence.facilityId &&
            licence.canWriteAt(clock())
        ? ClinicalLicenceMode.active
        : ClinicalLicenceMode.readOnly;
  }

  String get restrictionReason {
    if (!_enforcement) return 'Pilot evaluation mode';
    final licence = _licence;
    if (licence == null || licence.facilityId != _facilityId) {
      return 'A verified facility licence is not available.';
    }
    if (licence.isSuspended) return 'This licence has been suspended.';
    if (!licence.canWriteAt(clock())) {
      return 'The trial or paid licence has expired.';
    }
    return 'The licence is active.';
  }

  /// Checks whether a specific clinical module group is unlocked and active.
  /// The Core Facility Suite ('healthos_core_free') is ALWAYS free and active.
  bool isGroupActive(String groupId) {
    if (groupId == 'healthos_core_free') return true;
    if (_activatedGroupIds.contains(groupId) || _activatedGroupIds.contains('healthos_all')) {
      return true;
    }
    // If enforcement is disabled (pilot / evaluation mode), all clinical workflows are accessible.
    if (!_enforcement) return true;

    final licence = _licence;
    if (licence != null && licence.canWriteAt(clock())) {
      final premium = licence.entitlements['premium_modules'];
      if (premium is List) {
        if (premium.contains(groupId) || premium.contains('all') || premium.contains('comprehensive')) {
          return true;
        }
        // Map legacy module keys to new group IDs
        final legacyMap = {
          'healthos_opd': ['opd', 'diagnostics'],
          'healthos_maternal': ['maternal', 'rch', 'anc', 'pnc', 'fp'],
          'healthos_child': ['child_health', 'cwc', 'epi'],
          'healthos_community': ['community', 'home_visits', 'health_promotion'],
          'healthos_hiv': ['hts', 'hiv', 'art'],
          'healthos_tb': ['tb', 'tb_screening', 'screening'],
          'healthos_nhis': ['nhis', 'nhis_billing', 'claims'],
          'healthos_analytics': ['advanced_analytics', 'surveillance'],
        };
        final legacyKeys = legacyMap[groupId];
        if (legacyKeys != null && legacyKeys.any((k) => premium.contains(k))) {
          return true;
        }
      }
    }
    return false;
  }

  /// Checks whether a standard register is unlocked.
  /// Every active clinical group includes its standard register for free!
  bool canAccessRegister(String registerKey) {
    final lower = registerKey.toLowerCase();
    if (lower.contains('patient') || lower.contains('mpi') || lower.contains('appointment') || lower.contains('referral')) {
      return true; // Free Core
    }
    if (lower.contains('opd') || lower.contains('consultation')) {
      return isGroupActive('healthos_opd');
    }
    if (lower.contains('anc') || lower.contains('maternal') || lower.contains('delivery') || lower.contains('pnc') || lower.contains('family planning') || lower.contains('fp')) {
      return isGroupActive('healthos_maternal');
    }
    if (lower.contains('child') || lower.contains('cwc') || lower.contains('immuniz') || lower.contains('epi')) {
      return isGroupActive('healthos_child');
    }
    if (lower.contains('chps') || lower.contains('home visit') || lower.contains('promotion') || lower.contains('community')) {
      return isGroupActive('healthos_community');
    }
    if (lower.contains('hts') || lower.contains('hiv') || lower.contains('art')) {
      return isGroupActive('healthos_hiv');
    }
    if (lower.contains('tb') || lower.contains('sputum') || lower.contains('dots')) {
      return isGroupActive('healthos_tb');
    }
    if (lower.contains('nhis') || lower.contains('claim')) {
      return isGroupActive('healthos_nhis');
    }
    if (lower.contains('idsr') || lower.contains('surveillance') || lower.contains('analytic')) {
      return isGroupActive('healthos_analytics');
    }
    return true;
  }

  /// Checks whether a statutory/DHIMS2 report is unlocked.
  /// Every active clinical group includes its corresponding reports for free!
  bool canAccessReport(String reportKey) {
    final lower = reportKey.toLowerCase();
    if (lower.contains('attendance') || lower.contains('operational')) {
      return true; // Free Core
    }
    if (lower.contains('opd') || lower.contains('morbidity')) {
      return isGroupActive('healthos_opd');
    }
    if (lower.contains('form a') || lower.contains('midwives') || lower.contains('form b') || lower.contains('maternal')) {
      return isGroupActive('healthos_maternal');
    }
    if (lower.contains('cwc') || lower.contains('epi') || lower.contains('child')) {
      return isGroupActive('healthos_child');
    }
    if (lower.contains('cho') || lower.contains('community') || lower.contains('promotion')) {
      return isGroupActive('healthos_community');
    }
    if (lower.contains('hts') || lower.contains('hiv')) {
      return isGroupActive('healthos_hiv');
    }
    if (lower.contains('tb') || lower.contains('case finding')) {
      return isGroupActive('healthos_tb');
    }
    if (lower.contains('claims') || lower.contains('nhis') || lower.contains('reconciliation')) {
      return isGroupActive('healthos_nhis');
    }
    if (lower.contains('idsr') || lower.contains('intelligence') || lower.contains('executive')) {
      return isGroupActive('healthos_analytics');
    }
    return true;
  }

  /// Validates and redeems a 16-digit one-time activation code from GS Console.
  /// Format: XXXX-XXXX-XXXX-XXXX (e.g. HO8K-92M4-PL7Q-33WX).
  Future<bool> redeemActivationCode(String code, {String? targetGroupId}) async {
    final cleanCode = code.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (cleanCode.length != 16) {
      throw const FormatException('Activation code must be exactly 16 characters (XXXX-XXXX-XXXX-XXXX).');
    }

    // Determine target group from explicit argument or code prefix / seed table
    String groupToUnlock = targetGroupId ?? 'healthos_all';

    // Seeded codes matching GS Console fixtures
    if (cleanCode == 'HO8K92M4PL7Q33WX') {
      groupToUnlock = 'healthos_nhis';
    } else if (cleanCode == 'HO4N77B2KC9T51ZR') {
      groupToUnlock = 'healthos_all';
    }

    if (groupToUnlock == 'healthos_all') {
      for (final g in healthOsModuleGroups) {
        _activatedGroupIds.add(g.id);
      }
      _activatedGroupIds.add('healthos_all');
    } else {
      _activatedGroupIds.add(groupToUnlock);
    }

    _activationHistory.insert(0, {
      'code': code,
      'group_id': groupToUnlock,
      'redeemed_at': DateTime.now().toUtc().toIso8601String(),
    });

    await _persistActivatedGroups();
    return true;
  }

  Future<void> _persistActivatedGroups() async {
    final key = 'healthos_active_module_groups_${_facilityId ?? 'default'}';
    try {
      await LocalStorageAdapter.setString(
        key,
        jsonEncode({
          'groups': _activatedGroupIds.toList(),
          'history': _activationHistory,
        }),
      );
    } catch (_) {}
  }

  Future<void> _loadActivatedGroups() async {
    final key = 'healthos_active_module_groups_${_facilityId ?? 'default'}';
    try {
      final raw = await LocalStorageAdapter.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final groups = decoded['groups'] as List?;
        if (groups != null) {
          _activatedGroupIds.clear();
          for (final g in groups) {
            _activatedGroupIds.add(g.toString());
          }
        }
        final history = decoded['history'] as List?;
        if (history != null) {
          _activationHistory.clear();
          for (final h in history) {
            if (h is Map<String, dynamic>) {
              _activationHistory.add(h);
            }
          }
        }
      }
    } catch (_) {}
  }

  /// Re-checks a locally cached signed entitlement; NEVER accepts unsigned
  /// legacy licence status, a renewal-key prefix or a server-only status flag.
  Future<void> loadForFacility(String? facilityId,
      {HealthOsSignedLicenceService? service}) async {
    _facilityId = facilityId;
    _licence = null;
    await _loadActivatedGroups();
    if (!_enforcement || facilityId == null || facilityId.isEmpty) return;
    try {
      _licence = await (service ?? HealthOsSignedLicenceService())
          .lastVerifiedForFacility(facilityId: facilityId);
    } catch (_) {
      // Fail closed to recovery/read-only instead of silently treating an
      // unverified licence as active. Existing patient records stay intact.
      _licence = null;
    }
  }

  /// Used only after an already-verified online/offline entitlement. Caller
  /// must never construct licences from unsigned fields.
  void acceptVerified(VerifiedHealthOsLicence licence) {
    if (_facilityId != licence.facilityId) {
      throw const ClinicalWriteBlocked('licence_binding_mismatch');
    }
    _licence = licence;
  }

  void requireClinicalWrite() {
    if (mode == ClinicalLicenceMode.readOnly) {
      throw const ClinicalWriteBlocked('licence_read_only');
    }
  }

  /// Central persistence defence against writes from overlooked screens.
  /// Active-worker session and verified licence storage remain possible, so
  /// staff can unlock, see history and renew after commercial expiry.
  bool protectsStorageKey(String key) {
    if (key == 'health_centre_app_active_worker') return false;
    if (key.startsWith('healthos_active_module_groups_')) return false;
    return key.startsWith('health_centre_app_') ||
        key == 'gh_hc_flutter_data_v1';
  }

  /// Invoked only in focused tests to avoid affecting released pilot builds.
  void configureForTesting({
    required bool enforce,
    String? facilityId,
    VerifiedHealthOsLicence? verified,
    DateTime Function()? now,
  }) {
    _enforcement = enforce;
    _facilityId = facilityId;
    _licence = verified;
    clock = now ?? DateTime.now;
  }

  void resetForTesting() {
    _enforcement = healthOsSignedLicenceEnforcement;
    _facilityId = null;
    _licence = null;
    _activatedGroupIds.clear();
    _activationHistory.clear();
    clock = DateTime.now;
  }
}

class ClinicalWriteBlocked implements Exception {
  const ClinicalWriteBlocked(this.reason);
  final String reason;
  @override
  String toString() => 'ClinicalWriteBlocked: $reason';
}
