import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/security/clinical_licence_access.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../../../shared/utils/file_download_helper.dart';
import '../domain/finance.dart';
import '../../opd/presentation/opd_receipt_dialog.dart';
import '../../opd/domain/encounter.dart';
import '../../patients/domain/patient.dart';

class FinanceWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const FinanceWorkspaceScreen({super.key, required this.onNavigate});

  @override
  State<FinanceWorkspaceScreen> createState() => _FinanceWorkspaceScreenState();
}

class _FinanceWorkspaceScreenState extends State<FinanceWorkspaceScreen> {
  static const _previewPaidGates = bool.fromEnvironment(
    'HEALTHOS_PREVIEW_PAID_GATES', defaultValue: false);
  bool get _canAdvancedFinance {
    if (!ClinicalLicenceAccess.instance.enforcementEnabled &&
        !_previewPaidGates) return true;
    return ClinicalLicenceAccess.instance.verifiedLicence
      ?.canUsePremiumModuleAt('advanced_finance', DateTime.now()) == true;
  }

  List<FinanceTransaction> _transactions = [];
  bool _loading = true;
  String _filter = 'ALL'; // 'ALL', 'INCOME', 'EXPENDITURE'
  String _searchQuery = '';
  FinancePeriodFilter _periodFilter = FinancePeriodFilter(
    period: FinancePeriod.allTime,
    referenceDate: DateTime.now(),
  );

  List<FinanceTransaction> get _periodTransactions {
    return _transactions.where((t) => _periodFilter.matches(t.date)).toList();
  }

  FinanceSummary get _effectiveSummary {
    return FinanceSummary.calculate(_periodTransactions);
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final s = HealthCentreLocalStore.instance;
    final list = await s.finance.getTransactions();
    if (mounted) {
      setState(() {
        _transactions = list;
        _loading = false;
      });
    }
  }

  Future<void> _pickReferenceDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _periodFilter.referenceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Select Date for ${_periodFilter.period.label} Period',
    );
    if (picked != null) {
      setState(() {
        _periodFilter = _periodFilter.copyWith(referenceDate: picked);
      });
    }
  }

  Future<void> _pickCustomDateRange() async {
    final initialRange = DateTimeRange(
      start: _periodFilter.startDate,
      end: _periodFilter.endDate,
    );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: initialRange,
      helpText: 'Select Custom Financial Date Range',
      confirmText: 'Apply',
    );
    if (picked != null) {
      setState(() {
        _periodFilter = _periodFilter.copyWith(
          period: FinancePeriod.custom,
          customStartDate: picked.start,
          customEndDate: picked.end,
        );
      });
    }
  }

  Future<void> _pickCustomStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _periodFilter.startDate,
      firstDate: DateTime(2020),
      lastDate: _periodFilter.endDate,
      helpText: 'Select Start Date',
    );
    if (picked != null) {
      setState(() {
        _periodFilter = _periodFilter.copyWith(
          period: FinancePeriod.custom,
          customStartDate: picked,
        );
      });
    }
  }

  Future<void> _pickCustomEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _periodFilter.endDate,
      firstDate: _periodFilter.startDate,
      lastDate: DateTime(2035),
      helpText: 'Select End Date',
    );
    if (picked != null) {
      setState(() {
        _periodFilter = _periodFilter.copyWith(
          period: FinancePeriod.custom,
          customEndDate: picked,
        );
      });
    }
  }

  Future<void> _downloadPeriodCsv() async {
    if (!_canAdvancedFinance) return;
    final store = HealthCentreLocalStore.instance;
    final fac = store.currentFacility;
    final facilityName = fac?.name ??
        (fac?.isChps == true ? 'CHPS Compound' : 'Health Centre Level B1');
    final transactions = _periodTransactions;
    final summary = _effectiveSummary;
    final csv = FinanceLedger.toPeriodStatementCsv(
      facilityName: facilityName,
      periodFilter: _periodFilter,
      summary: summary,
      transactions: transactions,
    );
    final dateStr = DateTime.now().toIso8601String().substring(0, 10);
    final periodCode = _periodFilter.period.code.toLowerCase();
    final fileName = 'financial_statement_${periodCode}_$dateStr.csv';
    await FileDownloadHelper.downloadFile(
      filename: fileName,
      content: csv,
      mimeType: 'text/csv',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Downloaded ${_periodFilter.label} financial report ($fileName).',
          ),
        ),
      );
    }
  }

  void _openFinancialReportDialog(GSBrandExtension brand) {
    if (!_canAdvancedFinance) return;
    final store = HealthCentreLocalStore.instance;
    final fac = store.currentFacility;
    final facilityName = fac?.name ??
        (fac?.isChps == true
            ? 'CHPS Compound'
            : 'Nkwanta Health Centre Level B1');
    final summary = _effectiveSummary;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.assessment_outlined, color: brand.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Financial Cash Flow Report',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.sm),
                    decoration: BoxDecoration(
                      color: brand.cardSolid,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          facilityName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Reporting Period: ${_periodFilter.label}',
                          style: TextStyle(
                            fontSize: 13,
                            color: brand.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Date Range: ${FinancePeriodFilter.formatDmy(_periodFilter.startDate)} – ${FinancePeriodFilter.formatDmy(_periodFilter.endDate)}',
                          style: TextStyle(fontSize: 12, color: brand.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: GSSpacing.md),

                  // Executive Summary Tiles
                  Row(
                    children: [
                      Expanded(
                        child: _summaryTile(
                          'Total Inflow',
                          'GHS ${summary.totalIncomeGhs.toStringAsFixed(2)}',
                          const Color(0xFF166534),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _summaryTile(
                          'Total Outflow',
                          'GHS ${summary.totalExpenditureGhs.toStringAsFixed(2)}',
                          const Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _summaryTile(
                          'Net Cash Flow',
                          'GHS ${summary.netBalanceGhs.toStringAsFixed(2)}',
                          summary.netBalanceGhs >= 0
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFFB91C1C),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.md),

                  // Inflows Breakdown
                  const Text(
                    'REVENUE / INFLOW BREAKDOWN',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 6),
                  ...FinanceCategory.values
                      .where((c) => c.type == FinanceType.income)
                      .map((c) {
                    final amount = summary.incomeByCategory[c] ?? 0.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              c.label,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            'GHS ${amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: amount > 0
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: amount > 0
                                  ? const Color(0xFF166534)
                                  : brand.muted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(),

                  // Outflows Breakdown
                  const Text(
                    'EXPENDITURE / DISBURSEMENT BREAKDOWN',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 6),
                  ...FinanceCategory.values
                      .where((c) => c.type == FinanceType.expenditure)
                      .map((c) {
                    final amount = summary.expenditureByCategory[c] ?? 0.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              c.label,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            'GHS ${amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: amount > 0
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: amount > 0
                                  ? const Color(0xFFDC2626)
                                  : brand.muted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Net Operating Balance:',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        'GHS ${summary.netBalanceGhs.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: summary.netBalanceGhs >= 0
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFFB91C1C),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _downloadPeriodCsv();
              },
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Download CSV Report'),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }

  Future<void> _openRecordDialog(FinanceType type) async {
    final isIncome = type == FinanceType.income;
    final amountCtrl = TextEditingController();
    final payerPayeeCtrl = TextEditingController();
    final descriptionCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    PaymentMethod selectedMethod = PaymentMethod.cash;

    FinanceCategory selectedCategory = isIncome
        ? FinanceCategory.igfUserFees
        : FinanceCategory.consumablesProcurement;

    final availableCategories =
        FinanceCategory.values.where((c) => c.type == type).toList();

    final result = await showDialog<FinanceTransaction>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isIncome
                    ? 'Record Income / Revenue'
                    : 'Record Expenditure / Payment',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<FinanceCategory>(
                        initialValue: selectedCategory,
                        decoration:
                            const InputDecoration(labelText: 'Category *'),
                        items: availableCategories
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Amount (GHS) *',
                          prefixText: 'GHS ',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      DropdownButtonFormField<PaymentMethod>(
                        initialValue: selectedMethod,
                        decoration:
                            const InputDecoration(labelText: 'Payment Method'),
                        items: PaymentMethod.values
                            .map((p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p.label),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedMethod = val);
                          }
                        },
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: payerPayeeCtrl,
                        decoration: InputDecoration(
                          labelText: isIncome
                              ? 'Payer / Source *'
                              : 'Payee / Recipient *',
                          hintText: isIncome
                              ? 'e.g. NHIA, OPD Walk-in, Rotary Club'
                              : 'e.g. Regional Medical Store, Fuel Station',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: refCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Reference / Receipt No.',
                          hintText: 'Batch ID, MoMo Txn, Cheque No.',
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      TextField(
                        controller: descriptionCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'Description / Purpose *',
                          hintText: isIncome
                              ? 'e.g. September NHIS batch reimbursement'
                              : 'e.g. Fuel for emergency referral of ruptured ectopic',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final amount =
                        double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                    final payerPayee = payerPayeeCtrl.text.trim();
                    final desc = descriptionCtrl.text.trim();
                    if (amount <= 0 || payerPayee.isEmpty || desc.isEmpty)
                      return;

                    final tx = FinanceTransaction(
                      id: 'ft-${DateTime.now().millisecondsSinceEpoch}',
                      date: selectedDate,
                      type: type,
                      category: selectedCategory,
                      amountGhs: amount,
                      paymentMethod: selectedMethod,
                      referenceNumber: refCtrl.text.trim().isEmpty
                          ? null
                          : refCtrl.text.trim(),
                      payerOrPayee: payerPayee,
                      description: desc,
                      recordedBy: HealthCentreLocalStore
                              .instance.activeWorker?.displayName ??
                          'Facility In-Charge',
                      recordedAt: DateTime.now(),
                    );
                    Navigator.of(dialogCtx).pop(tx);
                  },
                  child:
                      Text(isIncome ? 'Record Income' : 'Record Disbursement'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      await HealthCentreLocalStore.instance.finance.recordTransaction(result);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${isIncome ? "Income" : "Disbursement"} of GHS ${result.amountGhs.toStringAsFixed(2)} recorded.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openReceiptForTransaction(FinanceTransaction tx) async {
    final store = HealthCentreLocalStore.instance;
    Patient? patient;
    if (tx.patientId != null) {
      patient = await store.patients.getPatientById(tx.patientId!);
    }
    Encounter? encounter;
    if (tx.encounterId != null) {
      encounter = await store.encounters.getEncounterById(tx.encounterId!);
    }
    final fac = store.currentFacility;
    final facilityName = fac?.name ??
        (fac?.isChps == true ? 'CHPS Compound' : 'Health Centre Level B1');

    if (!mounted) return;

    if (patient != null &&
        encounter != null &&
        encounter.prescribedMedicines.isNotEmpty) {
      OpdReceiptDialog.show(
        context,
        patient: patient,
        medicines: encounter.prescribedMedicines,
        facilityName: facilityName,
        dispenserName: tx.collectedBy ?? tx.recordedBy,
      );
    } else {
      final dummyPatient = patient ??
          Patient(
            id: tx.patientId ?? 'WALK-IN',
            folderNumber: tx.referenceNumber ?? 'WALK-IN',
            fullName:
                tx.payerOrPayee.isNotEmpty ? tx.payerOrPayee : 'Walk-in Client',
            sex: 'Unknown',
            dateOfBirth: '1990-01-01',
            education: 'None',
            occupation: 'Unknown',
            sponsorType: 'NONE',
            createdAt: tx.date,
            createdBy: tx.recordedBy,
          );
      OpdReceiptDialog.show(
        context,
        patient: dummyPatient,
        medicines: [
          PrescribedMedicine(
            medicineName:
                tx.description.isNotEmpty ? tx.description : tx.category.label,
            dosage: 'Standard',
            durationDays: 1,
            quantity: 1,
            copaymentAmount: tx.amountGhs,
            unitPrice: tx.amountGhs,
            isDispensed: true,
            dispensedAt: tx.date,
          ),
        ],
        facilityName: facilityName,
        dispenserName: tx.collectedBy ?? tx.recordedBy,
      );
    }
  }

  Widget _buildPeriodFilterBar(GSBrandExtension brand) {
    final filter = _periodFilter;
    final isCustom = filter.period == FinancePeriod.custom;
    final isAllTime = filter.period == FinancePeriod.allTime;

    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.date_range_outlined, size: 18, color: brand.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'CASH FLOW REPORTING PERIOD',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.sm),

          // Period Chips
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final p in FinancePeriod.values)
                ChoiceChip(
                  label: Text(p.label),
                  selected: filter.period == p,
                  selectedColor: brand.primary.withValues(alpha: 0.18),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _periodFilter = filter.copyWith(period: p);
                      });
                    }
                  },
                ),
            ],
          ),

          // Date Navigator / Range Picker
          if (!isAllTime) ...[
            const SizedBox(height: GSSpacing.md),
            if (!isCustom) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: brand.background,
                  borderRadius: BorderRadius.circular(brand.buttonRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous Period',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        setState(() {
                          _periodFilter = _periodFilter.previous();
                        });
                      },
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pickReferenceDate,
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.calendar_month,
                                      size: 16, color: brand.primary),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      _periodFilter.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.arrow_drop_down,
                                      size: 18, color: brand.muted),
                                ],
                              ),
                              Text(
                                '${FinancePeriodFilter.formatDmy(_periodFilter.startDate)} – ${FinancePeriodFilter.formatDmy(_periodFilter.endDate)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: brand.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next Period',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () {
                        setState(() {
                          _periodFilter = _periodFilter.next();
                        });
                      },
                    ),
                    const SizedBox(width: 4),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () {
                        setState(() {
                          _periodFilter = _periodFilter.copyWith(
                            referenceDate: DateTime.now(),
                          );
                        });
                      },
                      icon: const Icon(Icons.today, size: 14),
                      label:
                          const Text('Current', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(GSSpacing.sm),
                decoration: BoxDecoration(
                  color: brand.background,
                  borderRadius: BorderRadius.circular(brand.buttonRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      onTap: _pickCustomStartDate,
                      borderRadius: BorderRadius.circular(brand.buttonRadius),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: brand.cardSolid,
                          borderRadius:
                              BorderRadius.circular(brand.buttonRadius),
                          border: Border.all(color: brand.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'From: ${FinancePeriodFilter.formatDmy(_periodFilter.startDate)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward, size: 14),
                    InkWell(
                      onTap: _pickCustomEndDate,
                      borderRadius: BorderRadius.circular(brand.buttonRadius),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: brand.cardSolid,
                          borderRadius:
                              BorderRadius.circular(brand.buttonRadius),
                          border: Border.all(color: brand.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.event, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'To: ${FinancePeriodFilter.formatDmy(_periodFilter.endDate)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _pickCustomDateRange,
                      icon: const Icon(Icons.date_range, size: 14),
                      label: const Text('Pick Range',
                          style: TextStyle(fontSize: 12)),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          const SizedBox(height: GSSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Active Cash Flow Period: ${_periodFilter.label} (${_periodTransactions.length} txns)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: brand.muted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                'Net: GHS ${_effectiveSummary.netBalanceGhs.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _effectiveSummary.netBalanceGhs >= 0
                      ? const Color(0xFF166534)
                      : const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final summary = _effectiveSummary;
    final periodTxns = _periodTransactions;

    final filtered = periodTxns.where((t) {
      if (_filter == 'INCOME' && t.type != FinanceType.income) return false;
      if (_filter == 'EXPENDITURE' && t.type != FinanceType.expenditure) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesDesc = t.description.toLowerCase().contains(q);
        final matchesParty = t.payerOrPayee.toLowerCase().contains(q);
        final matchesCat = t.category.label.toLowerCase().contains(q);
        final matchesRef = (t.referenceNumber ?? '').toLowerCase().contains(q);
        if (!matchesDesc && !matchesParty && !matchesCat && !matchesRef) {
          return false;
        }
      }
      return true;
    }).toList();

    return ResponsiveScaffold(
      title: 'Finance & Cash Flow',
      activeWorkspace: HealthCentreWorkspace.services,
      showBack: true,
      onBack: () => widget.onNavigate(HealthCentreWorkspace.services),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                const GuardBanner(
                  title: 'FINANCE & FACILITY CASH FLOW',
                  message:
                      'Track, reconcile and audit all cash flows, revenue and disbursements. '
                      'Monitor NHIS reimbursement inflows, Internal Generated Funds (IGF), donor partner support, '
                      'and facility expenditures including medical consumables, utilities, fuel and maintenance.',
                  severity: GuardBannerSeverity.info,
                ),
                const SizedBox(height: GSSpacing.md),

                // Primary actions stay at the top so they are available before
                // the user scrolls through period controls and KPI cards.
                Wrap(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.sm,
                  children: [
                    FilledButton.icon(
                      key: const Key('btn_record_income'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF166534),
                      ),
                      onPressed: () => _openRecordDialog(FinanceType.income),
                      icon: const Icon(Icons.add),
                      label: const Text('Record Income / Revenue'),
                    ),
                    FilledButton.icon(
                      key: const Key('btn_record_expenditure'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                      ),
                      onPressed: () =>
                          _openRecordDialog(FinanceType.expenditure),
                      icon: const Icon(Icons.remove),
                      label: const Text('Record Expenditure'),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('btn_view_financial_report'),
                      onPressed: _canAdvancedFinance ? () => _openFinancialReportDialog(brand) : null,
                      icon: const Icon(Icons.assessment_outlined),
                      label: const Text('View Financial Report'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('btn_download_finance_csv'),
                      onPressed: periodTxns.isEmpty || !_canAdvancedFinance ? null : _downloadPeriodCsv,
                      icon: const Icon(Icons.download),
                      label: const Text('Download Financial Report (CSV)'),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),

                if (!_canAdvancedFinance)
                  const ListTile(
                    leading: Icon(Icons.lock_outline),
                    title: Text('Financial statements and cash-flow analysis require activation'),
                    subtitle: Text('Basic income and expense records remain available at no cost. Request Advanced Finance through the facility portal.'),
                  ),
                // Cash Flow Period & Date Range Filter Bar
                if (_canAdvancedFinance) _buildPeriodFilterBar(brand),
                const SizedBox(height: GSSpacing.md),

                // Advanced financial metrics are not part of free basic bookkeeping.
                if (_canAdvancedFinance) Wrap(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.sm,
                  children: [
                    _kpiCard(
                      context,
                      'Total Inflow',
                      'GHS ${summary.totalIncomeGhs.toStringAsFixed(2)}',
                      const Color(0xFF166534),
                      Icons.trending_up,
                    ),
                    _kpiCard(
                      context,
                      'Total Outflow',
                      'GHS ${summary.totalExpenditureGhs.toStringAsFixed(2)}',
                      const Color(0xFFDC2626),
                      Icons.trending_down,
                    ),
                    _kpiCard(
                      context,
                      'Net Balance',
                      'GHS ${summary.netBalanceGhs.toStringAsFixed(2)}',
                      summary.netBalanceGhs >= 0
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFFB91C1C),
                      Icons.account_balance_wallet_outlined,
                    ),
                    _kpiCard(
                      context,
                      'NHIS Claims Paid',
                      'GHS ${summary.nhisCashGhs.toStringAsFixed(2)}',
                      brand.accent,
                      Icons.verified_outlined,
                    ),
                    _kpiCard(
                      context,
                      'IGF User Fees',
                      'GHS ${summary.igfCashGhs.toStringAsFixed(2)}',
                      const Color(0xFFB45309),
                      Icons.payments_outlined,
                    ),
                    _kpiCard(
                      context,
                      'Donations & Grants',
                      'GHS ${summary.donationsGhs.toStringAsFixed(2)}',
                      const Color(0xFF7C3AED),
                      Icons.volunteer_activism_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),

                // Search & Filter
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText:
                        'Search by description, payer/payee, category, or reference...',
                  ),
                  onChanged: (val) {
                    setState(() => _searchQuery = val.trim());
                  },
                ),
                const SizedBox(height: GSSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('All Transactions'),
                      selected: _filter == 'ALL',
                      onSelected: (s) {
                        if (s) setState(() => _filter = 'ALL');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Income Only'),
                      selected: _filter == 'INCOME',
                      onSelected: (s) {
                        if (s) setState(() => _filter = 'INCOME');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Expenditure Only'),
                      selected: _filter == 'EXPENDITURE',
                      onSelected: (s) {
                        if (s) setState(() => _filter = 'EXPENDITURE');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),

                // Transactions List
                Text(
                  'FINANCIAL LEDGER (${filtered.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.lg),
                    decoration: BoxDecoration(
                      color: brand.cardSolid,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: const Center(
                      child: Text('No matching financial transactions found.'),
                    ),
                  )
                else
                  ...filtered.map((tx) {
                    final isIncome = tx.type == FinanceType.income;
                    return Card(
                      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        side: BorderSide(color: brand.border),
                      ),
                      color: brand.cardSolid,
                      child: Padding(
                        padding: const EdgeInsets.all(GSSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isIncome
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFFEE2E2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isIncome
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                size: 20,
                                color: isIncome
                                    ? const Color(0xFF166534)
                                    : const Color(0xFF991B1B),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          tx.description,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${isIncome ? "+" : "-"} GHS ${tx.amountGhs.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: isIncome
                                              ? const Color(0xFF166534)
                                              : const Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${isIncome ? "Payer:" : "Payee:"} ${tx.payerOrPayee} • Category: ${tx.category.label}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: brand.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        'Date: ${tx.date.toIso8601String().substring(0, 10)}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: brand.muted,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '• Method: ${tx.paymentMethod.label}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: brand.muted,
                                        ),
                                      ),
                                      if (tx.referenceNumber != null) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          '• Ref: ${tx.referenceNumber}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: brand.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          tx.collectedBy != null
                                              ? 'Collected by: ${tx.collectedBy}${tx.workerId != null ? " [Staff ID: ${tx.workerId}]" : ""}'
                                              : 'Recorded by: ${tx.recordedBy}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: brand.muted,
                                            fontWeight: tx.collectedBy != null
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                      if (tx.patientId != null ||
                                          tx.category ==
                                              FinanceCategory.igfUserFees) ...[
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _openReceiptForTransaction(tx),
                                          icon: const Icon(Icons.receipt_long,
                                              size: 14),
                                          label: const Text('Receipt',
                                              style: TextStyle(fontSize: 11)),
                                          style: OutlinedButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }

  Widget _kpiCard(
    BuildContext context,
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Container(
      width: 175,
      padding: const EdgeInsets.all(GSSpacing.sm),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 11, color: brand.muted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, size: 16, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
