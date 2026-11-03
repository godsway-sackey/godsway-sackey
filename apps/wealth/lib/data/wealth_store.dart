import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'models.dart';
import '../services/calculator_service.dart';

class WealthStore extends ChangeNotifier {
  WealthStore({
    bool initiallyUnlocked = false,
    String? enrolledCompany,
    GsStorageBackend? storageBackend,
    WealthMode? fixedMode,
    String storageNamespace = 'gs_wealth',
    String keyNamespace = 'wealth',
    this.appId = 'gs-wealth',
  })  : _enrolledCompany = enrolledCompany,
        _fixedMode = fixedMode,
        _keyNamespace = keyNamespace,
        _storage = storageBackend ?? createDefaultStorageBackend(storageNamespace) {
    if (fixedMode != null) _activeMode = fixedMode;
    _loadAuthFromStorage();
    _loadSettingsFromStorage();
    _isUnlocked = initiallyUnlocked;
    _recalculate();
    // Live apps start with no fabricated goals or saved scenarios.
    // The legacy dual-mode preview keeps its original test fixtures.
    if (_fixedMode == null) _seedDefaultGoals();
  }

  final GsStorageBackend _storage;
  final WealthMode? _fixedMode;
  final String _keyNamespace;
  final String appId;
  bool get isModeLocked => _fixedMode != null;
  String _key(String suffix) => '${_keyNamespace}_$suffix';

  static const _uuid = Uuid();

  // Mode
  WealthMode _activeMode = WealthMode.susu;
  WealthMode get activeMode => _activeMode;

  // Global settings (Default 13.0% illustrative annual return)
  double _annualReturnRate = 0.13;
  double get annualReturnRate => _annualReturnRate;

  // Susu Inputs
  SusuGoal _susuGoal = SusuGoal.expandBusiness;
  int _susuYears = 10;
  SusuFrequency _susuFrequency = SusuFrequency.daily;
  int _susuDropPesewas = 2000; // GH₵ 20.00 default

  SusuGoal get susuGoal => _susuGoal;
  int get susuYears => _susuYears;
  SusuFrequency get susuFrequency => _susuFrequency;
  int get susuDropPesewas => _susuDropPesewas;

  // Pension Inputs
  int _pensionAge = 35;
  int _pensionBasicSalaryPesewas = 300000; // GH₵ 3,000.00 default
  int _pensionTier3Pesewas = 49500; // GH₵ 495.00 default (16.5% max)

  int get pensionAge => _pensionAge;
  int get pensionBasicSalaryPesewas => _pensionBasicSalaryPesewas;
  int get pensionTier3Pesewas => _pensionTier3Pesewas;

  // Calculation Results
  late SusuCalculationResult _susuResult;
  late PensionCalculationResult _pensionResult;

  SusuCalculationResult get susuResult => _susuResult;
  PensionCalculationResult get pensionResult => _pensionResult;

  // Saved scenarios are kept in session memory. Do not store salary or
  // financial plan inputs in the backend's non-sensitive localStorage API.
  bool _hasSavedPensionPlan = false;
  bool _hasSavedSusuPlan = false;
  bool get hasSavedPlan => _activeMode == WealthMode.pension
      ? _hasSavedPensionPlan : _hasSavedSusuPlan;

  /// Commit a complete, validated pension scenario in one calculation.
  /// No partial typing updates the published dashboard metrics.
  void savePensionPlan({
    required int age,
    required int basicSalaryPesewas,
    required int tier3Pesewas,
  }) {
    if (age < 18 || age >= WealthCalculatorService.standardRetirementAge) {
      throw ArgumentError.value(age, 'age', 'Must be 18–59');
    }
    if (basicSalaryPesewas <= 0 || basicSalaryPesewas > 50000000) {
      throw ArgumentError.value(basicSalaryPesewas, 'basicSalaryPesewas');
    }
    if (tier3Pesewas < 0 || tier3Pesewas > 50000000) {
      throw ArgumentError.value(tier3Pesewas, 'tier3Pesewas');
    }
    _pensionAge = age;
    _pensionBasicSalaryPesewas = basicSalaryPesewas;
    // Never silently cap the investment itself to the tax-relief allowance.
    // The calculator separately limits only the tax-deductible portion.
    _pensionTier3Pesewas = tier3Pesewas;
    _hasSavedPensionPlan = true;
    _recalculate();
    notifyListeners();
  }

  /// Commit a single SmartSusu scenario after the whole simple form validates.
  void saveSusuPlan({
    required SusuFrequency frequency,
    required int dropPesewas,
    required int years,
  }) {
    if (years < 1 || years > 50) {
      throw ArgumentError.value(years, 'years');
    }
    if (dropPesewas < 100 || dropPesewas > 10000000) {
      throw ArgumentError.value(dropPesewas, 'dropPesewas');
    }
    _susuFrequency = frequency;
    _susuDropPesewas = dropPesewas;
    _susuYears = years;
    _hasSavedSusuPlan = true;
    _recalculate();
    notifyListeners();
  }

  // Saved Goals
  final List<SavedWealthGoal> _savedGoals = [];
  List<SavedWealthGoal> get savedGoals => List.unmodifiable(_savedGoals);

  // Inquiries / Lead generation logs (stored on device)
  final List<Map<String, dynamic>> _inquiries = [];
  List<Map<String, dynamic>> get inquiries => List.unmodifiable(_inquiries);

  void _recalculate() {
    _susuResult = WealthCalculatorService.calculateSusu(
      goal: _susuGoal,
      years: _susuYears,
      frequency: _susuFrequency,
      dropPesewas: _susuDropPesewas,
      annualRate: _annualReturnRate,
    );

    _pensionResult = WealthCalculatorService.calculatePension(
      currentAge: _pensionAge,
      basicSalaryPesewas: _pensionBasicSalaryPesewas,
      tier3ContributionPesewas: _pensionTier3Pesewas,
      annualRate: _annualReturnRate,
    );
  }

  void _seedDefaultGoals() {
    if (_fixedMode == null || _fixedMode == WealthMode.susu) {
    _savedGoals.add(SavedWealthGoal(
      id: _uuid.v4(),
      title: 'Kaneshie Shop Extension',
      mode: WealthMode.susu,
      targetAmountPesewas: 15000000, // GH₵ 150,000
      monthlyDepositPesewas: 60000, // GH₵ 600
      years: 10,
      createdAt: DateTime.now().subtract(const Duration(days: 14)),
    ));
    }
    if (_fixedMode == null || _fixedMode == WealthMode.pension) {
    _savedGoals.add(SavedWealthGoal(
      id: _uuid.v4(),
      title: 'Retirement Nest Egg (Age 60)',
      mode: WealthMode.pension,
      targetAmountPesewas: 135000000, // GH₵ 1,350,000
      monthlyDepositPesewas: 49500, // GH₵ 495
      years: 25,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ));
    }
  }

  // Enrollment / Scheme Provider
  String? _enrolledCompany;
  String? get enrolledCompany => _enrolledCompany;
  bool get isEnrolled =>
      _enrolledCompany != null &&
      _enrolledCompany!.isNotEmpty &&
      _enrolledCompany != 'None';

  void setEnrolledCompany(String? company) {
    if (company == null || company.trim().isEmpty || company == 'None') {
      _enrolledCompany = null;
    } else {
      _enrolledCompany = company.trim();
    }
    notifyListeners();
  }

  // Device Security & PIN Authentication
  bool _hasAdminPin = false;
  bool _isUnlocked = false;
  String _adminName = 'Administrator';
  String _adminPinHash = '';
  String _adminPinSalt = '';

  bool get hasAdminPin => _hasAdminPin;
  bool get isUnlocked => _isUnlocked;
  String get adminName => _adminName;

  void _loadAuthFromStorage() {
    final raw = _storage.readLocalStorage(_key('admin_auth'));
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _adminName = (data['name'] as String?)?.trim() ?? 'Administrator';
        _adminPinHash = (data['pinHash'] as String?) ?? '';
        _adminPinSalt = (data['pinSalt'] as String?) ?? '';
        if (_adminPinHash.isNotEmpty && _adminPinSalt.isNotEmpty) {
          _hasAdminPin = true;
        }
      } catch (_) {}
    }
  }

  void setupAdminPin(String pin, {String name = 'Administrator'}) {
    final cleanPin = pin.trim();
    final salt = GsPinHasher.generateSalt();
    _adminPinSalt = salt;
    _adminPinHash = GsPinHasher.hashPin(cleanPin, salt);
    _adminName = name.trim().isEmpty ? 'Administrator' : name.trim();
    _hasAdminPin = true;
    _isUnlocked = true;
    _storage.writeLocalStorage(_key('admin_auth'), jsonEncode({
      'name': _adminName,
      'pinHash': _adminPinHash,
      'pinSalt': _adminPinSalt,
    }));
    notifyListeners();
  }

  bool unlockWithPin(String pin) {
    if (!_hasAdminPin) return false;
    final clean = pin.trim();
    final hash = GsPinHasher.hashPin(clean, _adminPinSalt);
    if (hash == _adminPinHash) {
      _isUnlocked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lock() {
    if (_hasAdminPin) {
      _isUnlocked = false;
      notifyListeners();
    }
  }

  void setActiveMode(WealthMode mode) {
    if (_fixedMode != null && mode != _fixedMode) return;
    if (_activeMode == mode) return;
    _activeMode = mode;
    notifyListeners();
  }

  void _loadSettingsFromStorage() {
    final rawRate = _storage.readLocalStorage(_key('annual_return_rate'));
    if (rawRate != null && rawRate.isNotEmpty) {
      final parsed = double.tryParse(rawRate);
      if (parsed != null && parsed >= 0.01 && parsed <= 0.50) {
        _annualReturnRate = parsed;
      }
    }
    final rawYears = _storage.readLocalStorage(_key('susu_years'));
    if (rawYears != null && rawYears.isNotEmpty) {
      final parsed = int.tryParse(rawYears);
      if (parsed != null && parsed >= 1 && parsed <= 50) {
        _susuYears = parsed;
      }
    }
  }

  void setAnnualReturnRate(double rate) {
    _annualReturnRate = rate.clamp(0.01, 0.50);
    _storage.writeLocalStorage(
        _key('annual_return_rate'), _annualReturnRate.toString());
    _recalculate();
    notifyListeners();
  }

  void setSusuGoal(SusuGoal goal) {
    _susuGoal = goal;
    _recalculate();
    notifyListeners();
  }

  void setSusuYears(int years) {
    _susuYears = years.clamp(1, 50);
    _storage.writeLocalStorage(_key('susu_years'), _susuYears.toString());
    _recalculate();
    notifyListeners();
  }

  void setSusuFrequency(SusuFrequency freq) {
    _susuFrequency = freq;
    // Set typical defaults
    if (freq == SusuFrequency.daily) {
      _susuDropPesewas = 2000; // GH₵ 20
    } else if (freq == SusuFrequency.weekly) {
      _susuDropPesewas = 10000; // GH₵ 100
    } else {
      _susuDropPesewas = 50000; // GH₵ 500
    }
    _recalculate();
    notifyListeners();
  }

  void setSusuDropPesewas(int pesewas) {
    _susuDropPesewas = pesewas.clamp(100, 10000000);
    _recalculate();
    notifyListeners();
  }

  void setPensionAge(int age) {
    _pensionAge = age.clamp(18, 59);
    _recalculate();
    notifyListeners();
  }

  void setPensionBasicSalary(int pesewas) {
    _pensionBasicSalaryPesewas = pesewas.clamp(0, 50000000);
    // Keep tier 3 within bounds if previously maxed
    final maxTaxFree = (_pensionBasicSalaryPesewas * 0.165).round();
    if (_pensionTier3Pesewas > maxTaxFree && maxTaxFree > 0) {
      _pensionTier3Pesewas = maxTaxFree;
    }
    _recalculate();
    notifyListeners();
  }

  void setPensionTier3(int pesewas) {
    _pensionTier3Pesewas = pesewas.clamp(0, 50000000);
    _recalculate();
    notifyListeners();
  }

  void setPensionTier3Percentage(double percent) {
    final amount = (_pensionBasicSalaryPesewas * percent).round();
    _pensionTier3Pesewas = amount;
    _recalculate();
    notifyListeners();
  }

  void saveCurrentGoal(String customTitle) {
    if (_fixedMode != null && !hasSavedPlan) {
      throw StateError('Save a complete plan before creating a goal');
    }
    final title = customTitle.trim().isNotEmpty
        ? customTitle.trim()
        : (_activeMode == WealthMode.susu ? _susuGoal.label : 'Tier 3 Retirement Plan');

    final goal = SavedWealthGoal(
      id: _uuid.v4(),
      title: title,
      mode: _activeMode,
      targetAmountPesewas: _activeMode == WealthMode.susu
          ? _susuResult.futureValuePesewas
          : _pensionResult.futureValuePesewas,
      monthlyDepositPesewas: _activeMode == WealthMode.susu
          ? _susuResult.monthlyEquivalentPesewas
          : _pensionResult.tier3ContributionPesewas,
      years: _activeMode == WealthMode.susu ? _susuYears : _pensionResult.yearsToRetirement,
      createdAt: DateTime.now(),
    );

    _savedGoals.insert(0, goal);
    notifyListeners();
  }

  void deleteGoal(String id) {
    _savedGoals.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  void submitInquiry({
    required String fullName,
    required String phone,
    required String occupationOrEmployer,
  }) {
    final record = {
      'id': _uuid.v4(),
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'occupationOrEmployer': occupationOrEmployer.trim(),
      'mode': _activeMode.name,
      'projectedValue': _activeMode == WealthMode.susu
          ? _susuResult.futureValuePesewas
          : _pensionResult.futureValuePesewas,
      'timestamp': DateTime.now().toIso8601String(),
    };
    _inquiries.insert(0, record);
    notifyListeners();
  }

  Future<Map<String, dynamic>> submitSupportRequest({
    required String fullName,
    required String phone,
    required bool consentGiven,
    String? apiOrigin,
    http.Client? client,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();
    if (cleanName.length < 2) {
      throw Exception('Full Name must be at least 2 characters.');
    }
    final digits = cleanPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.length < 9) {
      throw Exception('Please enter a valid Phone / WhatsApp number.');
    }
    if (!consentGiven) {
      throw Exception(
          'Explicit consent is required before submitting your request.');
    }

    final origin = apiOrigin ??
        const String.fromEnvironment(
          'GS_API_ORIGIN',
          defaultValue: 'https://gs-api.godsway-sackey.workers.dev',
        );

    final idempotencyKey = _uuid.v4();
    final uri = Uri.parse('$origin/v1/wealth/support');

    final payload = {
      'fullName': cleanName,
      'phone': cleanPhone,
      'consentGiven': true,
      'idempotencyKey': idempotencyKey,
      'tierInterest': _activeMode == WealthMode.susu
          ? 'SmartSusu Support'
          : 'Pension Tax Support',
      'notes': 'Submitted via Seek Support form',
      'isGhanaResident': true,
    };

    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Idempotency-Key': idempotencyKey,
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final record = {
          'id': idempotencyKey,
          'fullName': cleanName,
          'phone': cleanPhone,
          'referralRef':
              data['referralRef'] ?? data['reference'] ?? 'GS-WLT-RECEIVED',
          'status': data['status'] ?? 'received',
          'timestamp':
              data['storedAt'] ?? DateTime.now().toUtc().toIso8601String(),
          'mode': _activeMode.name,
        };
        _inquiries.insert(0, record);
        notifyListeners();
        return record;
      } else {
        String msg =
            'Failed to submit support request (HTTP ${response.statusCode}).';
        try {
          final errData = jsonDecode(response.body);
          if (errData['error']?['message'] != null) {
            msg = errData['error']['message'].toString();
          }
        } catch (_) {}
        throw Exception(msg);
      }
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }

  void resetAll() {
    _activeMode = _fixedMode ?? WealthMode.susu;
    _annualReturnRate = 0.13;
    _storage.writeLocalStorage(_key('annual_return_rate'), '0.13');
    _storage.writeLocalStorage(_key('susu_years'), '10');
    _susuGoal = SusuGoal.expandBusiness;
    _susuYears = 10;
    _susuFrequency = SusuFrequency.daily;
    _susuDropPesewas = 2000;
    _pensionAge = 35;
    _pensionBasicSalaryPesewas = 300000;
    _pensionTier3Pesewas = 49500;
    _savedGoals.clear();
    if (_fixedMode == null) _seedDefaultGoals();
    _hasSavedPensionPlan = false;
    _hasSavedSusuPlan = false;
    _inquiries.clear();
    _recalculate();
    notifyListeners();
  }
}

