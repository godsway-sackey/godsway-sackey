import 'package:meta/meta.dart';

enum FinanceType {
  income('INCOME', 'Income / Revenue'),
  expenditure('EXPENDITURE', 'Expenditure / Disbursement');

  final String code;
  final String label;
  const FinanceType(this.code, this.label);

  static FinanceType fromCode(String code) {
    return FinanceType.values.firstWhere(
      (t) => t.code == code,
      orElse: () => FinanceType.income,
    );
  }
}

enum FinanceCategory {
  // Income categories
  nhisReimbursement('NHIS_REIMBURSEMENT', 'NHIS Claims Reimbursement', FinanceType.income),
  igfUserFees('IGF_USER_FEES', 'Internal Generated Funds (IGF) / User Fees', FinanceType.income),
  donations('DONATIONS', 'Donations & Partner/Community Support', FinanceType.income),
  subventionGovt('GOVT_SUBVENTION', 'Government Subvention & District Grants', FinanceType.income),
  otherIncome('OTHER_INCOME', 'Other Facility Revenue', FinanceType.income),

  // Expenditure categories
  medicinesProcurement('MEDICINES_PROCUREMENT', 'Medicines Procurement (RMS / Private)', FinanceType.expenditure),
  consumablesProcurement('CONSUMABLES_PROCUREMENT', 'Medical Consumables & Supplies', FinanceType.expenditure),
  utilities('UTILITIES', 'Utilities (Electricity, Water, Connectivity)', FinanceType.expenditure),
  maintenanceRepairs('MAINTENANCE_REPAIRS', 'Facility Maintenance, Equipment & Solar', FinanceType.expenditure),
  referralTransportFuel('REFERRAL_TRANSPORT_FUEL', 'Referral Transport, Fuel & Vehicle Maintenance', FinanceType.expenditure),
  staffAllowances('STAFF_ALLOWANCES', 'Out-of-Station & Outreach Allowances', FinanceType.expenditure),
  officeSuppliesPrinting('OFFICE_PRINTING', 'Office Stationery & Printing Registers', FinanceType.expenditure),
  otherExpenditure('OTHER_EXPENDITURE', 'Other Operating Expenditure', FinanceType.expenditure);

  final String code;
  final String label;
  final FinanceType type;
  const FinanceCategory(this.code, this.label, this.type);

  static FinanceCategory fromCode(String code) {
    return FinanceCategory.values.firstWhere(
      (c) => c.code == code,
      orElse: () => FinanceCategory.igfUserFees,
    );
  }
}

enum PaymentMethod {
  cash('CASH', 'Cash'),
  momo('MOMO', 'Mobile Money (MTN/Telecel/AT)'),
  bankTransfer('BANK_TRANSFER', 'Bank Transfer / Direct Deposit'),
  cheque('CHEQUE', 'Cheque');

  final String code;
  final String label;
  const PaymentMethod(this.code, this.label);

  static PaymentMethod fromCode(String code) {
    return PaymentMethod.values.firstWhere(
      (p) => p.code == code,
      orElse: () => PaymentMethod.cash,
    );
  }
}

@immutable
class FinanceTransaction {
  final String id;
  final DateTime date;
  final FinanceType type;
  final FinanceCategory category;
  final double amountGhs;
  final PaymentMethod paymentMethod;
  final String? referenceNumber;
  final String payerOrPayee;
  final String description;
  final String recordedBy;
  final DateTime recordedAt;
  final String? workerId;
  final String? collectedBy;
  final String? patientId;
  final String? encounterId;

  const FinanceTransaction({
    required this.id,
    required this.date,
    required this.type,
    required this.category,
    required this.amountGhs,
    this.paymentMethod = PaymentMethod.cash,
    this.referenceNumber,
    required this.payerOrPayee,
    required this.description,
    required this.recordedBy,
    required this.recordedAt,
    this.workerId,
    this.collectedBy,
    this.patientId,
    this.encounterId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'type': type.code,
        'category': category.code,
        'amountGhs': amountGhs,
        'paymentMethod': paymentMethod.code,
        if (referenceNumber != null) 'referenceNumber': referenceNumber,
        'payerOrPayee': payerOrPayee,
        'description': description,
        'recordedBy': recordedBy,
        'recordedAt': recordedAt.toIso8601String(),
        if (workerId != null) 'workerId': workerId,
        if (collectedBy != null) 'collectedBy': collectedBy,
        if (patientId != null) 'patientId': patientId,
        if (encounterId != null) 'encounterId': encounterId,
      };

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) =>
      FinanceTransaction(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        type: FinanceType.fromCode(json['type'] as String? ?? 'INCOME'),
        category: FinanceCategory.fromCode(
            json['category'] as String? ?? 'IGF_USER_FEES'),
        amountGhs: (json['amountGhs'] as num?)?.toDouble() ?? 0.0,
        paymentMethod: PaymentMethod.fromCode(
            json['paymentMethod'] as String? ?? 'CASH'),
        referenceNumber: json['referenceNumber'] as String?,
        payerOrPayee: json['payerOrPayee'] as String? ?? 'General Public',
        description: json['description'] as String? ?? '',
        recordedBy: json['recordedBy'] as String? ?? 'Admin',
        recordedAt: json['recordedAt'] != null
            ? DateTime.parse(json['recordedAt'] as String)
            : DateTime.now(),
        workerId: json['workerId'] as String?,
        collectedBy: json['collectedBy'] as String?,
        patientId: json['patientId'] as String?,
        encounterId: json['encounterId'] as String?,
      );
}

class FinanceSummary {
  final double totalIncomeGhs;
  final double totalExpenditureGhs;
  final double netBalanceGhs;
  final double nhisCashGhs;
  final double igfCashGhs;
  final double donationsGhs;
  final double governmentSubventionGhs;
  final double otherIncomeGhs;
  final int transactionCount;
  final Map<FinanceCategory, double> incomeByCategory;
  final Map<FinanceCategory, double> expenditureByCategory;

  const FinanceSummary({
    required this.totalIncomeGhs,
    required this.totalExpenditureGhs,
    required this.netBalanceGhs,
    required this.nhisCashGhs,
    required this.igfCashGhs,
    required this.donationsGhs,
    required this.governmentSubventionGhs,
    required this.otherIncomeGhs,
    required this.transactionCount,
    this.incomeByCategory = const {},
    this.expenditureByCategory = const {},
  });

  factory FinanceSummary.fromTransactions(List<FinanceTransaction> transactions) =>
      FinanceSummary.calculate(transactions);

  factory FinanceSummary.calculate(List<FinanceTransaction> transactions) {
    double totalIncome = 0;
    double totalExpenditure = 0;
    double nhisCash = 0;
    double igfCash = 0;
    double donations = 0;
    double govt = 0;
    double otherInc = 0;
    final incomeByCat = <FinanceCategory, double>{};
    final expenditureByCat = <FinanceCategory, double>{};

    for (final t in transactions) {
      if (t.type == FinanceType.income) {
        totalIncome += t.amountGhs;
        incomeByCat[t.category] = (incomeByCat[t.category] ?? 0.0) + t.amountGhs;
        switch (t.category) {
          case FinanceCategory.nhisReimbursement:
            nhisCash += t.amountGhs;
            break;
          case FinanceCategory.igfUserFees:
            igfCash += t.amountGhs;
            break;
          case FinanceCategory.donations:
            donations += t.amountGhs;
            break;
          case FinanceCategory.subventionGovt:
            govt += t.amountGhs;
            break;
          default:
            otherInc += t.amountGhs;
            break;
        }
      } else {
        totalExpenditure += t.amountGhs;
        expenditureByCat[t.category] =
            (expenditureByCat[t.category] ?? 0.0) + t.amountGhs;
      }
    }

    return FinanceSummary(
      totalIncomeGhs: totalIncome,
      totalExpenditureGhs: totalExpenditure,
      netBalanceGhs: totalIncome - totalExpenditure,
      nhisCashGhs: nhisCash,
      igfCashGhs: igfCash,
      donationsGhs: donations,
      governmentSubventionGhs: govt,
      otherIncomeGhs: otherInc,
      transactionCount: transactions.length,
      incomeByCategory: incomeByCat,
      expenditureByCategory: expenditureByCat,
    );
  }
}

enum FinancePeriod {
  allTime('ALL_TIME', 'All Time'),
  weekly('WEEKLY', 'Weekly'),
  monthly('MONTHLY', 'Monthly'),
  quarterly('QUARTERLY', 'Quarterly'),
  halfYearly('HALF_YEARLY', 'Half-Yearly'),
  annual('ANNUAL', 'Annual'),
  custom('CUSTOM', 'Custom Range');

  final String code;
  final String label;
  const FinancePeriod(this.code, this.label);

  static FinancePeriod fromCode(String code) {
    return FinancePeriod.values.firstWhere(
      (p) => p.code == code,
      orElse: () => FinancePeriod.allTime,
    );
  }
}

class FinancePeriodFilter {
  final FinancePeriod period;
  final DateTime referenceDate;
  final DateTime? customStartDate;
  final DateTime? customEndDate;

  const FinancePeriodFilter({
    this.period = FinancePeriod.allTime,
    required this.referenceDate,
    this.customStartDate,
    this.customEndDate,
  });

  DateTime get startDate {
    switch (period) {
      case FinancePeriod.allTime:
        return DateTime(2000, 1, 1);
      case FinancePeriod.weekly:
        final weekday = referenceDate.weekday; // 1 = Mon, 7 = Sun
        final monday = DateTime(
          referenceDate.year,
          referenceDate.month,
          referenceDate.day,
        ).subtract(Duration(days: weekday - 1));
        return DateTime(monday.year, monday.month, monday.day, 0, 0, 0);
      case FinancePeriod.monthly:
        return DateTime(referenceDate.year, referenceDate.month, 1, 0, 0, 0);
      case FinancePeriod.quarterly:
        final q = ((referenceDate.month - 1) ~/ 3) + 1;
        final startMonth = (q - 1) * 3 + 1;
        return DateTime(referenceDate.year, startMonth, 1, 0, 0, 0);
      case FinancePeriod.halfYearly:
        final h = referenceDate.month <= 6 ? 1 : 2;
        final startMonth = h == 1 ? 1 : 7;
        return DateTime(referenceDate.year, startMonth, 1, 0, 0, 0);
      case FinancePeriod.annual:
        return DateTime(referenceDate.year, 1, 1, 0, 0, 0);
      case FinancePeriod.custom:
        final start =
            customStartDate ?? DateTime(referenceDate.year, referenceDate.month, 1);
        return DateTime(start.year, start.month, start.day, 0, 0, 0);
    }
  }

  DateTime get endDate {
    switch (period) {
      case FinancePeriod.allTime:
        return DateTime(2099, 12, 31, 23, 59, 59, 999);
      case FinancePeriod.weekly:
        final start = startDate;
        return DateTime(start.year, start.month, start.day + 6, 23, 59, 59, 999);
      case FinancePeriod.monthly:
        return DateTime(
            referenceDate.year, referenceDate.month + 1, 0, 23, 59, 59, 999);
      case FinancePeriod.quarterly:
        final q = ((referenceDate.month - 1) ~/ 3) + 1;
        final startMonth = (q - 1) * 3 + 1;
        return DateTime(
            referenceDate.year, startMonth + 3, 0, 23, 59, 59, 999);
      case FinancePeriod.halfYearly:
        final h = referenceDate.month <= 6 ? 1 : 2;
        final endMonth = h == 1 ? 6 : 12;
        return DateTime(
            referenceDate.year, endMonth + 1, 0, 23, 59, 59, 999);
      case FinancePeriod.annual:
        return DateTime(referenceDate.year, 12, 31, 23, 59, 59, 999);
      case FinancePeriod.custom:
        final end = customEndDate ?? DateTime.now();
        return DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
    }
  }

  bool matches(DateTime date) {
    if (period == FinancePeriod.allTime) return true;
    return !date.isBefore(startDate) && !date.isAfter(endDate);
  }

  String get label {
    switch (period) {
      case FinancePeriod.allTime:
        return 'All-Time Records';
      case FinancePeriod.weekly:
        return 'Weekly (${_formatDmy(startDate)} – ${_formatDmy(endDate)})';
      case FinancePeriod.monthly:
        return 'Monthly (${_monthName(referenceDate.month)} ${referenceDate.year})';
      case FinancePeriod.quarterly:
        final q = ((referenceDate.month - 1) ~/ 3) + 1;
        final startMonth = (q - 1) * 3 + 1;
        return 'Quarterly (Q$q ${referenceDate.year}: ${_monthShort(startMonth)} – ${_monthShort(startMonth + 2)})';
      case FinancePeriod.halfYearly:
        final h = referenceDate.month <= 6 ? 1 : 2;
        return 'Half-Yearly (H$h ${referenceDate.year}: ${h == 1 ? "Jan – Jun" : "Jul – Dec"})';
      case FinancePeriod.annual:
        return 'Annual (FY ${referenceDate.year})';
      case FinancePeriod.custom:
        return 'Custom Range (${_formatDmy(startDate)} – ${_formatDmy(endDate)})';
    }
  }

  FinancePeriodFilter copyWith({
    FinancePeriod? period,
    DateTime? referenceDate,
    DateTime? customStartDate,
    DateTime? customEndDate,
  }) {
    return FinancePeriodFilter(
      period: period ?? this.period,
      referenceDate: referenceDate ?? this.referenceDate,
      customStartDate: customStartDate ?? this.customStartDate,
      customEndDate: customEndDate ?? this.customEndDate,
    );
  }

  FinancePeriodFilter previous() {
    switch (period) {
      case FinancePeriod.weekly:
        return copyWith(
            referenceDate: referenceDate.subtract(const Duration(days: 7)));
      case FinancePeriod.monthly:
        return copyWith(
            referenceDate:
                DateTime(referenceDate.year, referenceDate.month - 1, 1));
      case FinancePeriod.quarterly:
        return copyWith(
            referenceDate:
                DateTime(referenceDate.year, referenceDate.month - 3, 1));
      case FinancePeriod.halfYearly:
        return copyWith(
            referenceDate:
                DateTime(referenceDate.year, referenceDate.month - 6, 1));
      case FinancePeriod.annual:
        return copyWith(referenceDate: DateTime(referenceDate.year - 1, 1, 1));
      default:
        return this;
    }
  }

  FinancePeriodFilter next() {
    switch (period) {
      case FinancePeriod.weekly:
        return copyWith(
            referenceDate: referenceDate.add(const Duration(days: 7)));
      case FinancePeriod.monthly:
        return copyWith(
            referenceDate:
                DateTime(referenceDate.year, referenceDate.month + 1, 1));
      case FinancePeriod.quarterly:
        return copyWith(
            referenceDate:
                DateTime(referenceDate.year, referenceDate.month + 3, 1));
      case FinancePeriod.halfYearly:
        return copyWith(
            referenceDate:
                DateTime(referenceDate.year, referenceDate.month + 6, 1));
      case FinancePeriod.annual:
        return copyWith(referenceDate: DateTime(referenceDate.year + 1, 1, 1));
      default:
        return this;
    }
  }

  static String formatDmy(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _formatDmy(DateTime d) => formatDmy(d);

  static String _monthName(int m) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return (m >= 1 && m <= 12) ? months[m] : '';
  }

  static String _monthShort(int m) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return (m >= 1 && m <= 12) ? months[m] : '';
  }
}

class FinanceLedger {
  static String toCsv(List<FinanceTransaction> transactions) {
    String cell(String? value) {
      final safe = (value ?? '').replaceAll('"', '""');
      return '"$safe"';
    }

    final headers = [
      'Transaction ID',
      'Date',
      'Type',
      'Category Code',
      'Category Description',
      'Amount (GHS)',
      'Payment Method',
      'Reference Number',
      'Payer / Payee',
      'Description',
      'Recorded By',
      'Collected By',
      'Staff ID',
      'Recorded At',
    ];

    final sorted = List.of(transactions)
      ..sort((a, b) => b.date.compareTo(a.date));

    final rows = [
      headers,
      ...sorted.map(
        (tx) => [
          tx.id,
          tx.date.toIso8601String().substring(0, 10),
          tx.type.label,
          tx.category.code,
          tx.category.label,
          tx.amountGhs.toStringAsFixed(2),
          tx.paymentMethod.label,
          tx.referenceNumber ?? '',
          tx.payerOrPayee,
          tx.description,
          tx.recordedBy,
          tx.collectedBy ?? tx.recordedBy,
          tx.workerId ?? '',
          tx.recordedAt.toIso8601String(),
        ],
      ),
    ];

    return rows.map((row) => row.map(cell).join(',')).join('\r\n');
  }

  static String toPeriodStatementCsv({
    required String facilityName,
    required FinancePeriodFilter periodFilter,
    required FinanceSummary summary,
    required List<FinanceTransaction> transactions,
  }) {
    String cell(String? value) {
      final safe = (value ?? '').replaceAll('"', '""');
      return '"$safe"';
    }

    final rows = <List<String>>[
      ['HEALTHOS GHANA HEALTH SERVICE - FINANCIAL CASH FLOW STATEMENT REPORT'],
      ['Facility Name', facilityName],
      ['Financial Reporting Period', periodFilter.label],
      [
        'Date Range',
        '${FinancePeriodFilter._formatDmy(periodFilter.startDate)} to ${FinancePeriodFilter._formatDmy(periodFilter.endDate)}'
      ],
      [
        'Generated On',
        DateTime.now().toIso8601String().substring(0, 19).replaceAll('T', ' ')
      ],
      ['Total Cash Inflow (GHS)', summary.totalIncomeGhs.toStringAsFixed(2)],
      [
        'Total Cash Outflow (GHS)',
        summary.totalExpenditureGhs.toStringAsFixed(2)
      ],
      ['Net Cash Flow / Balance (GHS)', summary.netBalanceGhs.toStringAsFixed(2)],
      ['Total Transactions in Period', transactions.length.toString()],
      [],
      ['REVENUE / INFLOW BREAKDOWN BY CATEGORY'],
      ['Category Code', 'Category Description', 'Amount (GHS)'],
      ...FinanceCategory.values
          .where((c) => c.type == FinanceType.income)
          .map((c) => [
                c.code,
                c.label,
                (summary.incomeByCategory[c] ?? 0.0).toStringAsFixed(2),
              ]),
      [
        'TOTAL_INFLOW',
        'Total Operating Inflows / Revenue',
        summary.totalIncomeGhs.toStringAsFixed(2)
      ],
      [],
      ['EXPENDITURE / DISBURSEMENT BREAKDOWN BY CATEGORY'],
      ['Category Code', 'Category Description', 'Amount (GHS)'],
      ...FinanceCategory.values
          .where((c) => c.type == FinanceType.expenditure)
          .map((c) => [
                c.code,
                c.label,
                (summary.expenditureByCategory[c] ?? 0.0).toStringAsFixed(2),
              ]),
      [
        'TOTAL_OUTFLOW',
        'Total Operating Disbursements / Expenditure',
        summary.totalExpenditureGhs.toStringAsFixed(2)
      ],
      [],
      [
        'NET_OPERATING_BALANCE',
        'Net Operating Surplus / (Deficit)',
        summary.netBalanceGhs.toStringAsFixed(2)
      ],
      [],
      ['DETAILED TRANSACTION LEDGER FOR PERIOD'],
      [
        'Transaction ID',
        'Date',
        'Type',
        'Category Code',
        'Category Description',
        'Amount (GHS)',
        'Payment Method',
        'Reference Number',
        'Payer / Payee',
        'Description',
        'Recorded By',
        'Collected By',
        'Staff ID',
      ],
      ...transactions.map((tx) => [
            tx.id,
            tx.date.toIso8601String().substring(0, 10),
            tx.type.label,
            tx.category.code,
            tx.category.label,
            tx.amountGhs.toStringAsFixed(2),
            tx.paymentMethod.label,
            tx.referenceNumber ?? '',
            tx.payerOrPayee,
            tx.description,
            tx.recordedBy,
            tx.collectedBy ?? tx.recordedBy,
            tx.workerId ?? '',
          ]),
    ];

    return rows.map((row) => row.map(cell).join(',')).join('\r\n');
  }
}
