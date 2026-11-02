import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../patients/domain/patient.dart';
import '../domain/child_health.dart';
import '../domain/who_growth_reference.dart';
import '../domain/epi_management.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../../stores/domain/inventory.dart';
import '../../stores/domain/standard_commodity_catalog.dart';
import 'epi_management_screen.dart';
import '../../patients/presentation/patient_dossier_screen.dart';
import '../../patients/presentation/patient_register_screen.dart';
import '../../../shared/widgets/clinical_module_home.dart';

class ChildHealthWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final ValueChanged<Patient>? onOpenDossier;
  final Patient? initialChild;

  const ChildHealthWorkspaceScreen({
    super.key,
    required this.onNavigate,
    this.onOpenDossier,
    this.initialChild,
  });

  @override
  State<ChildHealthWorkspaceScreen> createState() =>
      _ChildHealthWorkspaceScreenState();
}

class _ChildHealthWorkspaceScreenState extends State<ChildHealthWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Patient> _children = [];
  Patient? _selectedChild;
  List<VaccineDose> _allVaccines = [];
  List<ChildHealthRecord> _cwcRecords = [];
  List<EpiAnnualTargets> _epiTargets = [];
  List<StockItem> _vaccineStockItems = [];
  List<StockBatch> _stockBatches = [];
  StockItem? _selectedVaccineStockItem;
  bool _loading = true;

  // Vaccine Form
  final Set<String> _selectedVaccineCodes = {};
  String _selectedSessionType = 'fixed';
  String? _vaccineGuardError;
  bool _savingVaccine = false;
  bool _isHistoricalCardEntry = false;

  // CWC Form
  double? _cwcWeight;
  double? _cwcHeight;
  double? _cwcMuac;
  bool? _vitaminA;
  bool? _deworming;
  bool? _llinVerified;
  final _cwcWeightCtrl = TextEditingController();
  final _cwcHeightCtrl = TextEditingController();
  final _cwcMuacCtrl = TextEditingController();
  final _cwcNoteCtrl = TextEditingController();
  final _vaccineNotGivenReasonCtrl = TextEditingController();
  final _cwcVisitDateCtrl = TextEditingController();
  final _nextCwcVisitCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.initialChild != null && widget.initialChild!.ageYears < 5) {
      _selectedChild = widget.initialChild;
    }
    _cwcVisitDateCtrl.text = HealthOSDatePickerField.formatDate(DateTime.now());
    _loadData();
  }

  @override
  void dispose() {
    _cwcWeightCtrl.dispose();
    _cwcHeightCtrl.dispose();
    _cwcMuacCtrl.dispose();
    _cwcNoteCtrl.dispose();
    _vaccineNotGivenReasonCtrl.dispose();
    _cwcVisitDateCtrl.dispose();
    _nextCwcVisitCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final s = HealthCentreLocalStore.instance;
    final patients = await s.patients.getPatients();
    final under5s = patients.where((p) => p.ageYears < 5).toList();
    final vacs = await s.childHealth.getVaccineDoses();
    final cwc = await s.childHealth.getChildRecords();
    final stockItems = await s.inventory.getStockItems();
    final stockBatches = await s.inventory.getStockBatches();
    final epiTargets = await s.childHealth.getEpiAnnualTargets();

    final epiCatalogItemIds = StandardCommodityCatalog.groups
        .where((g) => g.id == 'epi')
        .expand((g) => g.items.map((i) => i.id))
        .toSet();

    bool isVaccineItem(StockItem item) {
      if (epiCatalogItemIds.contains(item.id)) return true;
      final idLower = item.id.toLowerCase();
      final nameLower = item.name.toLowerCase();

      // Reject non-vaccine / FP commodities
      if (idLower.startsWith('fp-') ||
          nameLower.contains('condom') ||
          nameLower.contains('jadelle') ||
          nameLower.contains('implanon') ||
          nameLower.contains('depo') ||
          nameLower.contains('sayana') ||
          nameLower.contains('iud') ||
          nameLower.contains('copper') ||
          nameLower.contains('microgynon') ||
          nameLower.contains('microlut') ||
          nameLower.contains('cyclebead') ||
          nameLower.contains('postinor') ||
          nameLower.contains('contraceptive')) {
        return false;
      }

      return idLower.startsWith('vac-') ||
          idLower.startsWith('m-vita') ||
          idLower == 'm-penta' ||
          idLower == 'm-bcg' ||
          idLower == 'm-mr' ||
          nameLower.contains('vaccine') ||
          nameLower.contains('bopv') ||
          nameLower.contains('pentavalent') ||
          nameLower.contains('vitamin a') ||
          nameLower.contains('measles') ||
          nameLower.contains('polio');
    }

    if (mounted) {
      setState(() {
        _children = under5s;
        _selectedChild = under5s
            .where(
                (p) => p.id == (_selectedChild?.id ?? widget.initialChild?.id))
            .firstOrNull;
        _allVaccines = vacs;
        _cwcRecords = cwc;
        _epiTargets = epiTargets;
        _vaccineStockItems = stockItems.where(isVaccineItem).toList();
        _stockBatches = stockBatches;
        _selectedVaccineStockItem = _vaccineStockItems
                .where((item) => item.id == _selectedVaccineStockItem?.id)
                .firstOrNull ??
            _vaccineStockItems.firstOrNull;
        _loading = false;
      });
      _validateVaccineLive();
    }
  }

  EpiAnnualTargets? get _currentEpiTarget {
    final year = DateTime.now().year;
    return _epiTargets
            .where((t) => t.targetYear == year && t.isApproved)
            .firstOrNull ??
        _epiTargets.where((t) => t.targetYear == year).firstOrNull;
  }

  int get _infantsMonthlyTarget {
    final target = _currentEpiTarget;
    if (target == null) return 0;
    return target.inputs.infants011MonthlyTarget ?? 0;
  }

  int get _currentMonthDosesCount {
    final now = DateTime.now();
    final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return _allVaccines
        .where((v) => v.givenDate.startsWith(monthPrefix))
        .length;
  }

  int get _currentMonthChildrenVaccinatedCount {
    final now = DateTime.now();
    final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return _allVaccines
        .where((v) => v.givenDate.startsWith(monthPrefix))
        .map((v) => v.patientId)
        .toSet()
        .length;
  }

  double? get _currentMonthCoveragePct {
    final monthlyTarget = _infantsMonthlyTarget;
    if (monthlyTarget <= 0) return null;
    return (_currentMonthChildrenVaccinatedCount / monthlyTarget) * 100.0;
  }

  int get _currentMonthPenta1Count {
    final now = DateTime.now();
    final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return _allVaccines
        .where((v) =>
            v.vaccineCode == 'PENTA_1' && v.givenDate.startsWith(monthPrefix))
        .length;
  }

  int get _currentMonthPenta3Count {
    final now = DateTime.now();
    final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return _allVaccines
        .where((v) =>
            v.vaccineCode == 'PENTA_3' && v.givenDate.startsWith(monthPrefix))
        .length;
  }

  int get _yearPenta1Count {
    final yearPrefix = '${DateTime.now().year}-';
    return _allVaccines
        .where((v) =>
            v.vaccineCode == 'PENTA_1' && v.givenDate.startsWith(yearPrefix))
        .length;
  }

  int get _yearPenta3Count {
    final yearPrefix = '${DateTime.now().year}-';
    return _allVaccines
        .where((v) =>
            v.vaccineCode == 'PENTA_3' && v.givenDate.startsWith(yearPrefix))
        .length;
  }

  double? get _pentaDropoutRate {
    // Standard GHS/WHO Dropout Formula: ((Penta 1 - Penta 3) / Penta 1) * 100%
    final p1 = _currentMonthPenta1Count > 0
        ? _currentMonthPenta1Count
        : _yearPenta1Count;
    final p3 = _currentMonthPenta1Count > 0
        ? _currentMonthPenta3Count
        : _yearPenta3Count;
    if (p1 <= 0) return null;
    return ((p1 - p3) / p1) * 100.0;
  }

  StockItem? _resolveStockItemForVaccine(String vaccineCode) {
    final code = vaccineCode.toUpperCase();
    if (code.startsWith('BCG')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'm-bcg' || i.name.toLowerCase().contains('bcg'))
          .firstOrNull;
    }
    if (code.startsWith('OPV') ||
        code.startsWith('BOPV') ||
        code.startsWith('IPV')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'vac-opv' ||
              i.name.toLowerCase().contains('bopv') ||
              i.name.toLowerCase().contains('polio'))
          .firstOrNull;
    }
    if (code.startsWith('PENTA')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'm-penta' || i.name.toLowerCase().contains('penta'))
          .firstOrNull;
    }
    if (code.startsWith('ROTA')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'vac-rota' || i.name.toLowerCase().contains('rota'))
          .firstOrNull;
    }
    if (code.startsWith('PCV')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'vac-pcv' ||
              i.name.toLowerCase().contains('pcv') ||
              i.name.toLowerCase().contains('pneumo'))
          .firstOrNull;
    }
    if (code.startsWith('MEASLES') || code.startsWith('MR')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'vac-mr' ||
              i.name.toLowerCase().contains('mr') ||
              i.name.toLowerCase().contains('measles'))
          .firstOrNull;
    }
    if (code.startsWith('YELLOW_FEVER') || code.startsWith('YF')) {
      return _vaccineStockItems
          .where((i) =>
              i.id == 'vac-yf' ||
              i.name.toLowerCase().contains('yellow fever'))
          .firstOrNull;
    }
    return _vaccineStockItems
            .where((i) => i.name.toLowerCase().contains(code.toLowerCase()))
            .firstOrNull ??
        _selectedVaccineStockItem;
  }

  Widget _buildEpiCoverageHeader(BuildContext context, GSBrandExtension brand) {
    final target = _currentEpiTarget;
    final monthlyTarget = _infantsMonthlyTarget;
    final dosesCount = _currentMonthDosesCount;
    final childrenCount = _currentMonthChildrenVaccinatedCount;
    final coverage = _currentMonthCoveragePct;
    final now = DateTime.now();
    final monthStr = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: brand.background,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: brand.accentGlow,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.insights, size: 16, color: brand.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FACILITY EPI COVERAGE · $monthStr',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  monthlyTarget > 0
                      ? '$childrenCount children vaccinated this month ($dosesCount doses) • ${coverage!.toStringAsFixed(1)}% of monthly target ($monthlyTarget infants)'
                      : 'Annual EPI target not configured for ${now.year}. Denominator required for coverage calculation.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: brand.text,
                  ),
                ),
              ],
            ),
          ),
          if (target != null && coverage != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: coverage >= 80.0
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: coverage >= 80.0
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFD97706),
                ),
              ),
              child: Text(
                '${coverage.toStringAsFixed(0)}% COVERAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: coverage >= 80.0
                      ? const Color(0xFF166534)
                      : const Color(0xFF92400E),
                ),
              ),
            )
          else
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: () => Navigator.of(context)
                  .push(
                    MaterialPageRoute(
                      builder: (_) => EpiManagementScreen(
                        onNavigate: widget.onNavigate,
                        configurationOnly: true,
                      ),
                    ),
                  )
                  .then((_) => _loadData()),
              child: const Text('Setup Target', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }

  void _openChildDossier(Patient child) {
    if (widget.onOpenDossier != null) {
      widget.onOpenDossier!(child);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PatientDossierScreen(
            patient: child,
            onNavigate: widget.onNavigate,
            onBack: () => Navigator.of(context).pop(),
            onStartOpd: () => widget.onNavigate(HealthCentreWorkspace.opd),
            onStartCwc: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }
  }

  void _validateVaccineLive() {
    if (_selectedChild == null || _selectedVaccineCodes.isEmpty) {
      if (_vaccineGuardError != null) {
        setState(() => _vaccineGuardError = null);
      }
      return;
    }
    final priors =
        _allVaccines.where((v) => v.patientId == _selectedChild!.id).toList();
    final administrationDate = HealthOSDatePickerField.parseDate(
      _cwcVisitDateCtrl.text,
    );
    final givenDateStr =
        administrationDate?.toIso8601String().substring(0, 10) ??
            _cwcVisitDateCtrl.text.trim();

    final errors = <String>[];
    for (final code in _selectedVaccineCodes) {
      final res = VaccineScheduleGuard.validate(
        patientDob: _selectedChild!.dateOfBirth,
        vaccineCode: code,
        givenDate: givenDateStr,
        priorDoses: priors,
      );
      if (!res.eligible) {
        errors.addAll(res.reasons);
      }
    }

    setState(() {
      _vaccineGuardError = errors.isEmpty ? null : errors.join(' ');
    });
  }

  Future<void> _recordNonVaccinationReason() async {
    final reason = _vaccineNotGivenReasonCtrl.text.trim();
    if (reason.isEmpty) {
      _showSaveError(
        'Please enter the reason why the due vaccination was not administered.',
      );
      return;
    }
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError(
        'Select an active authorised worker before recording non-vaccination reason.',
      );
      return;
    }
    final visitDate =
        HealthOSDatePickerField.parseDate(_cwcVisitDateCtrl.text) ??
            DateTime.now();

    final record = ChildHealthRecord(
      id: 'cwc-deferral-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedChild!.id,
      visitDate: visitDate,
      workerId: worker.id,
      weightKg: _cwcWeight ?? 0.0,
      heightCm: _cwcHeight,
      muacCm: _cwcMuac,
      growthStatus: 'DEFERRED_VACCINATION',
      developmentalNotes: 'Due vaccination not administered: $reason',
      nextVisitDate: HealthOSDatePickerField.parseDate(_nextCwcVisitCtrl.text)
          ?.toIso8601String()
          .substring(0, 10),
    );

    await HealthCentreLocalStore.instance.childHealth.recordChildVisit(record);
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Non-vaccination reason recorded for ${_selectedChild!.fullName}.',
        ),
        backgroundColor: Colors.teal.shade800,
      ),
    );
    if (_selectedChild != null && widget.onOpenDossier != null) {
      _openChildDossier(_selectedChild!);
    }
  }

  Future<void> _recordVaccine() async {
    if (_selectedChild == null ||
        _selectedVaccineCodes.isEmpty ||
        HealthOSDatePickerField.parseDate(_cwcVisitDateCtrl.text) == null) {
      _showSaveError(
        'Select a child, at least one due vaccine, and administration date.',
      );
      return;
    }
    _validateVaccineLive();

    if (_vaccineGuardError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('BLOCKED: $_vaccineGuardError'),
          backgroundColor: Colors.red.shade800,
        ),
      );
      return;
    }

    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError(
        'Select an active authorised worker before recording a vaccine administration.',
      );
      return;
    }
    final administrationDate = HealthOSDatePickerField.parseDate(
      _cwcVisitDateCtrl.text,
    )!;

    // Validate that stock is available for ALL selected vaccines before dispensing
    final resolvedStockMap = <String, (StockItem, StockBatch)>{};
    if (!_isHistoricalCardEntry) {
      for (final code in _selectedVaccineCodes) {
        final item = _resolveStockItemForVaccine(code);
        if (item == null) {
          _showSaveError(
            'No programme stock item configured for ${VaccineType.fromCode(code).label}. Reconcile stock or switch to Historical Card Entry.',
          );
          return;
        }
        final batches = InventoryEngine.activeFefoBatches(
          _stockBatches,
          item.id,
          administrationDate,
        );
        if (batches.isEmpty) {
          _showSaveError(
            'No in-date stock available for ${item.name} (${VaccineType.fromCode(code).label}). Reconcile stock first or switch to Historical Card Entry.',
          );
          return;
        }
        resolvedStockMap[code] = (item, batches.first);
      }
    }

    setState(() => _savingVaccine = true);

    try {
      final savedCodes = <String>[];

      for (final code in _selectedVaccineCodes.toList()) {
        final administrationId =
            'vd-${DateTime.now().microsecondsSinceEpoch}-${code.toLowerCase()}';

        final stockPair = resolvedStockMap[code];
        final allocatedBatch = stockPair?.$2;
        final stockItem = stockPair?.$1;

        if (!_isHistoricalCardEntry && stockItem != null) {
          await HealthCentreLocalStore.instance.inventory.dispenseStock(
            itemId: stockItem.id,
            quantity: 1,
            workerId: worker.id,
            patientId: _selectedChild!.id,
            encounterId: administrationId,
            idempotencyKey: 'vaccine-administration-$administrationId',
          );
        }

        final dose = VaccineDose(
          id: administrationId,
          patientId: _selectedChild!.id,
          vaccineCode: code,
          doseNumber: VaccineType.fromCode(code).doseNumber,
          batchId: _isHistoricalCardEntry ? 'card-history' : allocatedBatch!.id,
          batchNumber: _isHistoricalCardEntry
              ? 'CARD-RECORD'
              : allocatedBatch!.batchNumber,
          givenDate: administrationDate.toIso8601String().substring(0, 10),
          workerId: worker.id,
          eligibilityPassed: true,
          sessionType: _selectedSessionType,
        );
        await HealthCentreLocalStore.instance.childHealth
            .recordVaccineDose(dose);
        savedCodes.add(VaccineType.fromCode(code).label);
      }

      _selectedVaccineCodes.clear();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isHistoricalCardEntry
                ? '${savedCodes.length} historical vaccine dose(s) recorded from card: ${savedCodes.join(", ")}'
                : '${savedCodes.length} vaccine dose(s) administered & saved safely: ${savedCodes.join(", ")}',
          ),
          backgroundColor: Colors.green.shade800,
        ),
      );
      if (_selectedChild != null && widget.onOpenDossier != null) {
        _openChildDossier(_selectedChild!);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _vaccineGuardError = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _savingVaccine = false);
      }
    }
  }

  Future<void> _recordCwc() async {
    final visitDate = HealthOSDatePickerField.parseDate(_cwcVisitDateCtrl.text);
    final assessment = _currentGrowthAssessment();
    if (_selectedChild == null ||
        _cwcWeight == null ||
        _cwcHeight == null ||
        visitDate == null ||
        assessment == null ||
        !assessment.isCalculated ||
        _vitaminA == null ||
        _deworming == null ||
        _llinVerified == null ||
        (_hasDueVaccines &&
            _selectedVaccineCodes.isEmpty &&
            _vaccineNotGivenReasonCtrl.text.trim().isEmpty)) {
      _showSaveError(
        assessment?.reason ??
            'Record the visit date, growth observations and, when a due vaccine is not administered, the reason for not giving it.',
      );
      return;
    }
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError(
        'Select an active authorised worker before saving a CWC visit.',
      );
      return;
    }

    final visitNotes = <String>[
      if (_cwcNoteCtrl.text.trim().isNotEmpty) _cwcNoteCtrl.text.trim(),
      if (_hasDueVaccines && _selectedVaccineCodes.isEmpty)
        'Due vaccination not administered: ${_vaccineNotGivenReasonCtrl.text.trim()}',
    ];

    final record = ChildHealthRecord.fromAssessment(
      id: 'cwc-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedChild!.id,
      visitDate: visitDate,
      workerId: worker.id,
      weightKg: _cwcWeight!,
      heightCm: _cwcHeight!,
      muacCm: _cwcMuac,
      assessment: assessment,
      vitaminAGiven: _vitaminA!,
      dewormingGiven: _deworming!,
      llinVerified: _llinVerified!,
      developmentalNotes: visitNotes.isEmpty ? null : visitNotes.join('\n'),
      nextVisitDate: HealthOSDatePickerField.parseDate(_nextCwcVisitCtrl.text)
          ?.toIso8601String()
          .substring(0, 10),
    );

    await HealthCentreLocalStore.instance.childHealth.recordChildVisit(record);
    if (_selectedVaccineCodes.isNotEmpty) {
      // Both entries use the same visit date. The vaccine workflow retains its
      // stock, FEFO and schedule guards before it writes any dose.
      await _recordVaccine();
      return;
    }
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CWC Growth record saved successfully!')),
    );
    if (_selectedChild != null && widget.onOpenDossier != null) {
      _openChildDossier(_selectedChild!);
    }
  }

  void _showSaveError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  WhoGrowthAssessment? _currentGrowthAssessment() {
    final child = _selectedChild;
    final visitDate = HealthOSDatePickerField.parseDate(_cwcVisitDateCtrl.text);
    final dob = child == null ? null : DateTime.tryParse(child.dateOfBirth);
    if (child == null ||
        visitDate == null ||
        dob == null ||
        _cwcWeight == null ||
        _cwcHeight == null) {
      return null;
    }
    return WhoGrowthCalculator.assess(
      sex: child.sex,
      dateOfBirth: dob,
      visitDate: visitDate,
      weightKg: _cwcWeight!,
      lengthOrHeightCm: _cwcHeight!,
    );
  }

  Future<void> _openChildRegistration(BuildContext context) async {
    final newPatient = await showModalBottomSheet<Patient>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => PatientRegisterScreen(
        onNavigate: widget.onNavigate,
        onCancel: () => Navigator.of(ctx).pop(),
        onRegistered: (p) => Navigator.of(ctx).pop(p),
      ),
    );
    if (newPatient != null && mounted) {
      await _loadData();
      if (newPatient.ageYears >= 5) {
        _showSaveError(
          'Only children under five can be opened in Child Health and EPI.',
        );
        return;
      }
      setState(() {
        _selectedChild = newPatient;
        _selectedVaccineCodes.clear();
      });
      _validateVaccineLive();
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    if (_selectedChild == null) {
      final facName = HealthCentreLocalStore.instance.currentFacility?.name ??
          'Health Centre';
      final p1 = _currentMonthPenta1Count > 0
          ? _currentMonthPenta1Count
          : _yearPenta1Count;
      final p3 = _currentMonthPenta1Count > 0
          ? _currentMonthPenta3Count
          : _yearPenta3Count;
      final p1Label = _currentMonthPenta1Count > 0 ? 'Month' : 'YTD';

      final metrics = [
        ClinicalModuleMetric(
          label: 'Registered Under-5s',
          value: '${_children.length}',
          subtitle: 'Active children in catchment',
          icon: Icons.child_care,
          color: Colors.blue.shade700,
        ),
        ClinicalModuleMetric(
          label: 'Monthly Target',
          value: '$_infantsMonthlyTarget',
          subtitle: 'Target infants 0-11 months',
          icon: Icons.track_changes,
          color: Colors.teal.shade700,
        ),
        ClinicalModuleMetric(
          label: 'Children Vaccinated',
          value: '$_currentMonthChildrenVaccinatedCount',
          subtitle: '$_currentMonthDosesCount doses given this month',
          icon: Icons.vaccines,
          color: Colors.green.shade700,
        ),
        ClinicalModuleMetric(
          label: 'Monthly Coverage',
          value: _currentMonthCoveragePct != null
              ? '${_currentMonthCoveragePct!.toStringAsFixed(1)}%'
              : 'N/A',
          subtitle: 'Progress towards target',
          icon: Icons.insights,
          color: (_currentMonthCoveragePct ?? 0) >= 80
              ? Colors.green.shade700
              : Colors.amber.shade800,
        ),
        ClinicalModuleMetric(
          label: 'PENTA Dropout Rate',
          value: _pentaDropoutRate != null
              ? '${_pentaDropoutRate!.toStringAsFixed(1)}%'
              : '0.0%',
          subtitle: 'Target: < 10% ($p1Label P1: $p1, P3: $p3)',
          icon: Icons.trending_down,
          color: (_pentaDropoutRate ?? 0) <= 10.0 && (_pentaDropoutRate ?? 0) >= 0
              ? Colors.green.shade700
              : Colors.amber.shade800,
        ),
      ];

      return ResponsiveScaffold(
        title: 'Child Health & EPI Vaccines',
        activeWorkspace: HealthCentreWorkspace.childHealth,
        onWorkspaceSelected: widget.onNavigate,
        actions: [
          IconButton(
            tooltip: 'Vaccination sessions and monthly report',
            icon: const Icon(Icons.event_note),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    EpiManagementScreen(onNavigate: widget.onNavigate),
              ),
            ),
          ),
        ],
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ClinicalModuleHome(
                moduleKey: 'child_health',
                title: 'Child Health & EPI Vaccines',
                subtitle: '$facName • Child Welfare & Immunisation Clinic',
                moduleIcon: Icons.child_care,
                metrics: metrics,
                customTopBanner: _buildEpiCoverageHeader(context, brand),
                searchLabel: 'Search Child Under 5 for Immunisation & CWC',
                searchHint:
                    'Search by child name, folder number, mother/guardian, phone...',
                patientFilter: (p) => p.ageYears < 5,
                onSelectPatient: (c) {
                  setState(() {
                    _selectedChild = c;
                    _selectedVaccineCodes.clear();
                  });
                  _validateVaccineLive();
                },
                supportingActions: [
                  FilledButton.icon(
                    onPressed: () => _openChildRegistration(context),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Register New Child'),
                  ),
                ],
              ),
      );
    }

    return ResponsiveScaffold(
      title: 'Child Health: ${_selectedChild!.fullName}',
      activeWorkspace: HealthCentreWorkspace.childHealth,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () => setState(() => _selectedChild = null),
      actions: [
        IconButton(
          tooltip: 'Open Child Dossier',
          icon: const Icon(Icons.badge_outlined),
          onPressed: () => _openChildDossier(_selectedChild!),
        ),
        IconButton(
          tooltip: 'Vaccination sessions and monthly report',
          icon: const Icon(Icons.event_note),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  EpiManagementScreen(onNavigate: widget.onNavigate),
            ),
          ),
        ),
      ],
      body: Column(
        children: [
          Container(
            color: brand.cardSolid,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: brand.accent.withValues(alpha: 0.15),
                  child: Icon(
                    _selectedChild!.sex == 'Female' ? Icons.girl : Icons.boy,
                    color: brand.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedChild!.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _childSummary(_selectedChild!),
                        style: TextStyle(fontSize: 12, color: brand.muted),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _selectedChild = null),
                  icon: const Icon(Icons.swap_horiz, size: 16),
                  label: const Text(
                    'Change Child',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: brand.accent,
            unselectedLabelColor: brand.muted,
            indicatorColor: brand.accent,
            tabs: const [
              Tab(text: 'CWC Growth & Nutrition'),
              Tab(text: 'EPI Immunisation & Guards'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCwcTab(context),
                _buildEpiTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEpiTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final childVaccines =
        _allVaccines.where((v) => v.patientId == _selectedChild?.id).toList();
    final administrationDate = HealthOSDatePickerField.parseDate(
      _cwcVisitDateCtrl.text,
    );

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        _buildEpiCoverageHeader(context, brand),
        const SizedBox(height: GSSpacing.md),
        if (_vaccineGuardError != null) ...[
          GuardBanner(
            title: 'Vaccine Schedule Interval Guard Blocked',
            message: _vaccineGuardError!,
            severity: GuardBannerSeverity.critical,
          ),
          const SizedBox(height: GSSpacing.md),
        ],

        // Vaccine Administration Card
        _sectionHeader(context, '1. RECORD IMMUNISATION SESSION DOSE'),
        const SizedBox(height: GSSpacing.sm),
        Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildVaccineSelector(context, childVaccines),
              const SizedBox(height: GSSpacing.md),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Record from Child Health Card (Historical / External)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Enter past vaccines already given on yellow booklet/card without deducting current facility fridge stock.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isHistoricalCardEntry,
                  activeThumbColor: brand.primary,
                  onChanged: (val) {
                    setState(() {
                      _isHistoricalCardEntry = val;
                      _selectedVaccineCodes.clear();
                    });
                    _validateVaccineLive();
                  },
                ),
              ),
              const SizedBox(height: GSSpacing.sm),
              Text(
                'Vaccination uses the CWC visit date: ${_cwcVisitDateCtrl.text}',
                style: TextStyle(fontSize: 13, color: brand.muted),
              ),
              const SizedBox(height: GSSpacing.md),
              if (!_isHistoricalCardEntry) ...[
                DropdownButtonFormField<StockItem>(
                  isExpanded: true,
                  initialValue: _selectedVaccineStockItem,
                  decoration: const InputDecoration(
                    labelText: 'Programme stock item actually used *',
                    prefixIcon: Icon(Icons.inventory_2_outlined, size: 20),
                  ),
                  items: _vaccineStockItems
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text('${item.name} (${item.unit})'),
                        ),
                      )
                      .toList(),
                  onChanged: (item) =>
                      setState(() => _selectedVaccineStockItem = item),
                ),
                const SizedBox(height: GSSpacing.sm),
                Text(
                  _selectedVaccineStockItem == null
                      ? 'No programme item selected.'
                      : 'Default lot on save: ${InventoryEngine.activeFefoBatches(_stockBatches, _selectedVaccineStockItem!.id, administrationDate).firstOrNull?.batchNumber ?? "None"} · expires ${InventoryEngine.activeFefoBatches(_stockBatches, _selectedVaccineStockItem!.id, administrationDate).firstOrNull?.expiryDate ?? "N/A"}.',
                  style: TextStyle(fontSize: 12, color: brand.muted),
                ),
                if (_selectedVaccineCodes.isNotEmpty) ...[
                  const SizedBox(height: GSSpacing.md),
                  Text(
                    'PROGRAMME STOCK ALLOCATION (${_selectedVaccineCodes.length} VACCINE${_selectedVaccineCodes.length > 1 ? "S" : ""})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: brand.muted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  for (final code in _selectedVaccineCodes) ...[
                    Builder(
                      builder: (ctx) {
                        final item = _resolveStockItemForVaccine(code);
                        final batch = item == null
                            ? null
                            : InventoryEngine.activeFefoBatches(
                                _stockBatches,
                                item.id,
                                administrationDate,
                              ).firstOrNull;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: brand.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: batch != null
                                  ? brand.border
                                  : Colors.red.shade300,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                batch != null
                                    ? Icons.vaccines_outlined
                                    : Icons.warning_amber_rounded,
                                size: 20,
                                color: batch != null
                                    ? Colors.teal.shade700
                                    : Colors.red.shade700,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      VaccineType.fromCode(code).label,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item != null
                                          ? item.name
                                          : 'No stock item mapped',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: brand.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      batch != null
                                          ? 'Lot: ${batch.batchNumber} · Exp: ${batch.expiryDate} · ${batch.quantityRemaining} ${item?.unit ?? "vials"} available (FEFO)'
                                          : 'No active in-date lot in clinic fridge. Stock reconciliation required.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: batch != null
                                            ? brand.muted
                                            : Colors.red.shade700,
                                        fontWeight: batch != null
                                            ? FontWeight.normal
                                            : FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(brand.cardRadius),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.history_edu,
                          color: Colors.amber.shade900, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Historical Entry: Doses will be recorded into the child\'s permanent immunization ledger without deducting current clinic fridge inventory.',
                          style: TextStyle(
                              fontSize: 12, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.lg),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(brand.buttonRadius),
                  ),
                ),
                onPressed: (_savingVaccine || _selectedVaccineCodes.isEmpty)
                    ? null
                    : _recordVaccine,
                icon: _savingVaccine
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.vaccines, size: 22),
                label: Text(
                  _savingVaccine
                      ? 'Validating & Saving...'
                      : _selectedVaccineCodes.isEmpty
                          ? 'Select Due Vaccines to Administer'
                          : 'Administer & Save ${_selectedVaccineCodes.length} Vaccine Dose${_selectedVaccineCodes.length > 1 ? "s" : ""}',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              if (_selectedVaccineCodes.isEmpty && _hasDueVaccines) ...[
                const SizedBox(height: GSSpacing.md),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.md),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(brand.cardRadius),
                    border: Border.all(color: Colors.amber.shade400),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.assignment_late_outlined,
                              size: 20, color: Colors.amber.shade900),
                          const SizedBox(width: 8),
                          Text(
                            'WEIGHING VISIT ONLY / DEFERRAL REASON',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: Colors.amber.shade900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: GSSpacing.xs),
                      Text(
                        'One or more scheduled vaccines are due for this child, but none are selected for administration today. Record reason below before saving growth visit or deferral.',
                        style: TextStyle(fontSize: 12, color: brand.text),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      HealthOSNoteField(
                        label:
                            'Reason due vaccination was not administered *',
                        controller: _vaccineNotGivenReasonCtrl,
                        helperText:
                            'A growth visit is being recorded while one or more vaccines are due. Record the reason before saving.',
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          backgroundColor: Colors.amber.shade800,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _recordNonVaccinationReason,
                        icon:
                            const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text(
                          'Record Non-Vaccination Reason / Deferral',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<VaccineType> _scheduledVaccines(List<VaccineDose> doses) {
    final child = _selectedChild;
    if (child == null) return const [];
    final dob = DateTime.tryParse(child.dateOfBirth);
    if (dob == null) return const [];
    if (_isHistoricalCardEntry) {
      return VaccineType.values;
    }
    final today = DateTime.now();
    return VaccineType.values
        .where(
          (v) => !today.isBefore(dob.add(Duration(days: v.minAgeDays))),
        )
        .toList();
  }

  bool get _hasDueVaccines {
    final child = _selectedChild;
    if (child == null) return false;
    final doses = _allVaccines.where((dose) => dose.patientId == child.id);
    final administered = doses.map((dose) => dose.vaccineCode).toSet();
    return _scheduledVaccines(doses.toList())
        .any((vaccine) => !administered.contains(vaccine.code));
  }

  Widget _buildVaccineSelector(BuildContext context, List<VaccineDose> doses) {
    final choices = _scheduledVaccines(doses);
    final administeredMap = {for (final dose in doses) dose.vaccineCode: dose};
    final dueChoices =
        choices.where((c) => !administeredMap.containsKey(c.code)).toList();
    final administeredCount =
        choices.where((c) => administeredMap.containsKey(c.code)).length;

    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedSessionType,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Vaccination Session Type *',
            prefixIcon: Icon(Icons.campaign_outlined, size: 20),
          ),
          items: const [
            DropdownMenuItem(
              value: 'fixed',
              child: Text('Fixed (Static Facility Session)'),
            ),
            DropdownMenuItem(
              value: 'outreach',
              child: Text('Outreach (Community Session)'),
            ),
            DropdownMenuItem(
              value: 'school',
              child: Text('School Vaccination Session'),
            ),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedSessionType = val);
          },
        ),
        const SizedBox(height: GSSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'VACCINES DUE FOR THIS VISIT (${dueChoices.length}${administeredCount > 0 ? " DUE • $administeredCount ADMINISTERED" : ""})',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: brand.text,
                ),
              ),
            ),
            if (dueChoices.isNotEmpty) ...[
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedVaccineCodes.addAll(dueChoices.map((c) => c.code));
                  });
                  _validateVaccineLive();
                },
                icon: const Icon(Icons.select_all, size: 16),
                label: const Text('Select All', style: TextStyle(fontSize: 12)),
              ),
              if (_selectedVaccineCodes.isNotEmpty)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedVaccineCodes.clear();
                    });
                    _validateVaccineLive();
                  },
                  child: const Text('Clear', style: TextStyle(fontSize: 12)),
                ),
            ],
          ],
        ),
        const SizedBox(height: GSSpacing.xs),
        if (choices.isEmpty)
          Container(
            padding: const EdgeInsets.all(GSSpacing.md),
            decoration: BoxDecoration(
              color: brand.background,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: brand.muted, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No scheduled vaccines found for this child.',
                    style: TextStyle(fontSize: 13, color: brand.text),
                  ),
                ),
              ],
            ),
          )
        else ...[
          for (final choice in choices) ...[
            _buildVaccineChoiceTile(
              brand: brand,
              choice: choice,
              isAlreadyAdministered: administeredMap.containsKey(choice.code),
              administeredDose: administeredMap[choice.code],
              isSelected: _selectedVaccineCodes.contains(choice.code),
              onTap: administeredMap.containsKey(choice.code)
                  ? null
                  : () {
                      setState(() {
                        if (_selectedVaccineCodes.contains(choice.code)) {
                          _selectedVaccineCodes.remove(choice.code);
                        } else {
                          _selectedVaccineCodes.add(choice.code);
                        }
                      });
                      _validateVaccineLive();
                    },
            ),
            const SizedBox(height: GSSpacing.sm),
          ],
          if (dueChoices.isEmpty)
            Container(
              padding: const EdgeInsets.all(GSSpacing.md),
              decoration: BoxDecoration(
                color: brand.background,
                borderRadius: BorderRadius.circular(brand.cardRadius),
                border: Border.all(color: brand.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFF16A34A),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'All scheduled vaccines for this child\'s current age milestone are up to date.',
                      style: TextStyle(fontSize: 13, color: brand.text),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildVaccineChoiceTile({
    required GSBrandExtension brand,
    required VaccineType choice,
    required bool isAlreadyAdministered,
    VaccineDose? administeredDose,
    required bool isSelected,
    required VoidCallback? onTap,
  }) {
    const successColor = Color(0xFF16A34A);
    const dueColor = Color(0xFFD97706);

    if (isAlreadyAdministered) {
      final date = administeredDose?.givenDate ?? 'Recorded';
      final batch = (administeredDose?.batchNumber.isNotEmpty ?? false)
          ? ' • Lot: ${administeredDose!.batchNumber}'
          : '';
      return Container(
        decoration: BoxDecoration(
          color: brand.background.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: brand.border.withValues(alpha: 0.6)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle,
              color: successColor,
              size: 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    choice.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: brand.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'ADMINISTERED: Given $date$batch • Antigen: ${choice.code} • Dose #${choice.doseNumber}',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: successColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: successColor.withValues(alpha: 0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check, size: 12, color: successColor),
                  SizedBox(width: 4),
                  Text(
                    'ADMINISTERED',
                    style: TextStyle(
                      color: successColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color:
          isSelected ? brand.primary.withValues(alpha: 0.08) : brand.cardSolid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(brand.cardRadius),
        side: BorderSide(
          color: isSelected ? brand.primary : brand.border,
          width: isSelected ? 2.0 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.check_circle : Icons.circle_outlined,
                color: isSelected ? brand.primary : brand.muted,
                size: 24,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      choice.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: isSelected ? brand.primary : brand.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Antigen: ${choice.code} • Dose #${choice.doseNumber} • Target: ${choice.minAgeDays ~/ 7} weeks',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: brand.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'SELECTED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: dueColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: dueColor.withValues(alpha: 0.3)),
                  ),
                  child: const Text(
                    'DUE NOW',
                    style: TextStyle(
                      color: dueColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _childSummary(Patient child) {
    final doses = _allVaccines.where((d) => d.patientId == child.id).toList();
    final visits = _cwcRecords.where((r) => r.patientId == child.id).toList();
    visits.sort((a, b) => b.visitDate.compareTo(a.visitDate));
    final nextCwc = visits.firstOrNull?.nextVisitDate;
    final dob = DateTime.tryParse(child.dateOfBirth);
    final given = doses.map((d) => d.vaccineCode).toSet();
    final missingVaccines =
        VaccineType.values.where((v) => !given.contains(v.code)).toList();
    final nextVaccine =
        dob == null || missingVaccines.isEmpty ? null : missingVaccines.first;
    return 'Folder: ${child.folderNumber} • ${child.formattedAge}\n'
        '${doses.length} vaccines • ${visits.length} CWC visits'
        '${nextVaccine == null ? '' : '\nNext vaccine: ${nextVaccine.label}'}'
        '${nextCwc == null ? '' : '\nNext CWC: ${_displayStoredDate(nextCwc)}'}';
  }

  String _displayStoredDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    return parsed == null ? raw : HealthOSDatePickerField.formatDate(parsed);
  }

  Widget _buildCwcTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final assessment = _currentGrowthAssessment();
    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        _sectionHeader(context, 'RECORD CWC GROWTH & NUTRITION VISIT'),
        const SizedBox(height: GSSpacing.sm),
        Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HealthOSDatePickerField(
                controller: _cwcVisitDateCtrl,
                label: 'CWC visit date',
                isRequired: true,
                lastDate: DateTime.now(),
                onDateSelected: (_) => setState(() {}),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: 'Weight',
                controller: _cwcWeightCtrl,
                unit: 'kg',
                icon: Icons.monitor_weight_outlined,
                isRequired: true,
                onChanged: (value) => setState(() => _cwcWeight = value),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: 'Length / height',
                controller: _cwcHeightCtrl,
                unit: 'cm',
                helperText:
                    'Record length below 2 years; standing height from 2–5 years.',
                isRequired: true,
                onChanged: (value) => setState(() => _cwcHeight = value),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: 'MUAC',
                controller: _cwcMuacCtrl,
                unit: 'cm',
                icon: Icons.straighten_outlined,
                onChanged: (value) => setState(() => _cwcMuac = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _buildGrowthAssessmentCard(context, assessment),
              const SizedBox(height: GSSpacing.md),
              HealthOSYesNoField(
                label: 'Vitamin A supplementation',
                yesLabel: 'Given',
                noLabel: 'Not given',
                value: _vitaminA,
                onChanged: (value) => setState(() => _vitaminA = value),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSYesNoField(
                label: 'Deworming medication',
                yesLabel: 'Given',
                noLabel: 'Not given',
                value: _deworming,
                onChanged: (value) => setState(() => _deworming = value),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSYesNoField(
                label: 'Child sleeps under household ITN / LLIN',
                yesLabel: 'Verified',
                noLabel: 'Not verified',
                value: _llinVerified,
                onChanged: (value) => setState(() => _llinVerified = value),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNoteField(
                label: 'CWC note',
                controller: _cwcNoteCtrl,
                helperText:
                    'Record counselling, observed concern or follow-up action.',
              ),
              if (_hasDueVaccines && _selectedVaccineCodes.isEmpty) ...[
                const SizedBox(height: GSSpacing.md),
                HealthOSNoteField(
                  label: 'Reason due vaccination was not administered *',
                  controller: _vaccineNotGivenReasonCtrl,
                  helperText:
                      'A growth visit is being recorded while one or more vaccines are due. Record the reason before saving.',
                ),
              ],
              const SizedBox(height: GSSpacing.sm),
              HealthOSDatePickerField(
                controller: _nextCwcVisitCtrl,
                label: 'Next CWC visit date',
              ),
              const SizedBox(height: GSSpacing.lg),
              ElevatedButton.icon(
                onPressed: _recordCwc,
                icon: const Icon(Icons.check),
                label: const Text('Save CWC Growth Record'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGrowthAssessmentCard(
    BuildContext context,
    WhoGrowthAssessment? assessment,
  ) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    if (assessment == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(GSSpacing.md),
        decoration: BoxDecoration(
          color: brand.highlight.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: brand.border),
        ),
        child: const Text(
          'WHO growth screen: enter the visit date, weight and length/height to calculate the result.',
        ),
      );
    }
    final color = switch (assessment.status) {
      WhoGrowthStatus.normal => const Color(0xFF166534),
      WhoGrowthStatus.moderate => const Color(0xFF92400E),
      WhoGrowthStatus.severe => const Color(0xFFB91C1C),
      WhoGrowthStatus.needsReview => const Color(0xFF475569),
    };
    final background = switch (assessment.status) {
      WhoGrowthStatus.normal => const Color(0xFFF0FDF4),
      WhoGrowthStatus.moderate => const Color(0xFFFFFBEB),
      WhoGrowthStatus.severe => const Color(0xFFFEF2F2),
      WhoGrowthStatus.needsReview => const Color(0xFFF8FAFC),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            assessment.status == WhoGrowthStatus.severe
                ? Icons.warning_amber_rounded
                : Icons.monitor_heart_outlined,
            color: color,
          ),
          const SizedBox(width: GSSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assessment.status.label,
                  style: TextStyle(fontWeight: FontWeight.w800, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  assessment.isCalculated
                      ? '${assessment.reference!.code} • z-score ${assessment.zScore!.toStringAsFixed(2)}'
                      : assessment.reason!,
                  style: TextStyle(fontSize: 12, color: brand.muted),
                ),
                if (assessment.isCalculated)
                  Text(
                    'Calculated from the selected child sex, date of birth and recorded measurement. Confirm clinically before action.',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: brand.muted,
        letterSpacing: 0.6,
      ),
    );
  }
}
