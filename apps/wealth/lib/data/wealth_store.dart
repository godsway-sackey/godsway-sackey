import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:uuid/uuid.dart';
import 'models.dart';
import '../services/calculator_service.dart';

class WealthStore extends ChangeNotifier {
  WealthStore({
    bool initiallyUnlocked = false,
    String? enrolledCompany = 'Axis Pension Trust',
    GsStorageBackend? storageBackend,
  })  : _enrolledCompany = enrolledCompany,
        _storage = storageBackend ?? createDefaultStorageBackend('gs_wealth') {
    _loadAuthFromStorage();
    _isUnlocked = initiallyUnlocked;
    _recalculate();
    _seedDefaultGoals();
  }

  final GsStorageBackend _storage;

  static const _uuid = Uuid();

  // Mode
  WealthMode _activeMode = WealthMode.susu;
  WealthMode get activeMode => _activeMode;

  // Global settings
  double _annualReturnRate = 0.15;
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
    _savedGoals.add(SavedWealthGoal(
      id: _uuid.v4(),
      title: 'Kaneshie Shop Extension',
      mode: WealthMode.susu,
      targetAmountPesewas: 15000000, // GH₵ 150,000
      monthlyDepositPesewas: 60000, // GH₵ 600
      years: 10,
      createdAt: DateTime.now().subtract(const Duration(days: 14)),
    ));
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
    final raw = _storage.readLocalStorage('wealth_admin_auth');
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
    _storage.writeLocalStorage('wealth_admin_auth', jsonEncode({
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
    if (_activeMode == mode) return;
    _activeMode = mode;
    notifyListeners();
  }

  void setAnnualReturnRate(double rate) {
    _annualReturnRate = rate.clamp(0.01, 0.40);
    _recalculate();
    notifyListeners();
  }

  void setSusuGoal(SusuGoal goal) {
    _susuGoal = goal;
    _recalculate();
    notifyListeners();
  }

  void setSusuYears(int years) {
    _susuYears = years.clamp(1, 40);
    _recalculate();
    notifyListeners();
  }

  void setSusuFrequency(SusuFrequency freq) {
    _susuFrequency = freq;
    // Set typical defaults
    if (freq == SusuFrequency.daily) {
      _susuDropPesewas = 2000; // GH₵ 20
    } else {
      _susuDropPesewas = 10000; // GH₵ 100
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

  void resetAll() {
    _activeMode = WealthMode.susu;
    _annualReturnRate = 0.15;
    _susuGoal = SusuGoal.expandBusiness;
    _susuYears = 10;
    _susuFrequency = SusuFrequency.daily;
    _susuDropPesewas = 2000;
    _pensionAge = 35;
    _pensionBasicSalaryPesewas = 300000;
    _pensionTier3Pesewas = 49500;
    _savedGoals.clear();
    _seedDefaultGoals();
    _inquiries.clear();
    _recalculate();
    notifyListeners();
  }
}

