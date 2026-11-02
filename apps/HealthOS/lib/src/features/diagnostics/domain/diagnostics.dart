import 'package:meta/meta.dart';

enum LabResultType { coded, numeric, text }

enum LabFlag {
  unreviewed('UNREVIEWED', 'Not evaluated'),
  normal('NORMAL', 'Normal'),
  abnormalLow('ABNORMAL_LOW', 'Low'),
  abnormalHigh('ABNORMAL_HIGH', 'High'),
  criticalLow('CRITICAL_LOW', 'Critical Low'),
  criticalHigh('CRITICAL_HIGH', 'Critical High'),
  reactive('REACTIVE', 'Reactive / Positive'),
  nonReactive('NON_REACTIVE', 'Non-Reactive / Negative');

  final String code;
  final String label;
  const LabFlag(this.code, this.label);

  static LabFlag fromCode(String? code) {
    return LabFlag.values.firstWhere(
      (f) => f.code == code,
      orElse: () => LabFlag.unreviewed,
    );
  }
}

enum LabOrderStatus {
  ordered('ORDERED', 'Ordered'),
  sampleCollected('SAMPLE_COLLECTED', 'Sample Collected'),
  inProgress('IN_PROGRESS', 'In Progress'),
  completed('COMPLETED', 'Completed'),
  verified('VERIFIED', 'Verified');

  final String code;
  final String label;
  const LabOrderStatus(this.code, this.label);

  static LabOrderStatus fromCode(String? code) {
    return LabOrderStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => LabOrderStatus.ordered,
    );
  }
}

@immutable
class LabTestDef {
  final String code; // LOINC code
  final String shortLabel;
  final String display;
  final String system;
  final String category;
  final String specimen;
  final LabResultType resultType;
  final List<String> options;
  final String? unit;
  final String refRange;
  final double? minNormal;
  final double? maxNormal;
  final double? minCritical;
  final double? maxCritical;
  final double nhisTariffGhs;
  final bool nhisCovered;
  final int turnaroundTimeMins;

  const LabTestDef({
    required this.code,
    required this.shortLabel,
    required this.display,
    this.system = 'LOINC',
    required this.category,
    required this.specimen,
    required this.resultType,
    this.options = const [],
    this.unit,
    required this.refRange,
    this.minNormal,
    this.maxNormal,
    this.minCritical,
    this.maxCritical,
    required this.nhisTariffGhs,
    this.nhisCovered = true,
    this.turnaroundTimeMins = 30,
  });

  LabFlag evaluateNumeric(double val) {
    if (minCritical != null && val < minCritical!) return LabFlag.criticalLow;
    if (maxCritical != null && val > maxCritical!) return LabFlag.criticalHigh;
    if (minNormal != null && val < minNormal!) return LabFlag.abnormalLow;
    if (maxNormal != null && val > maxNormal!) return LabFlag.abnormalHigh;
    return LabFlag.normal;
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'shortLabel': shortLabel,
        'display': display,
        'system': system,
        'category': category,
        'specimen': specimen,
        'resultType': resultType.name,
        'options': options,
        'unit': unit,
        'refRange': refRange,
        'minNormal': minNormal,
        'maxNormal': maxNormal,
        'minCritical': minCritical,
        'maxCritical': maxCritical,
        'nhisTariffGhs': nhisTariffGhs,
        'nhisCovered': nhisCovered,
        'turnaroundTimeMins': turnaroundTimeMins,
      };

  factory LabTestDef.fromJson(Map<String, dynamic> json) => LabTestDef(
        code: json['code'] as String,
        shortLabel: json['shortLabel'] as String,
        display: json['display'] as String,
        system: json['system'] as String? ?? 'LOINC',
        category: json['category'] as String,
        specimen: json['specimen'] as String,
        resultType: LabResultType.values
            .byName(json['resultType'] as String? ?? 'text'),
        options: (json['options'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        unit: json['unit'] as String?,
        refRange: json['refRange'] as String? ?? '',
        minNormal: (json['minNormal'] as num?)?.toDouble(),
        maxNormal: (json['maxNormal'] as num?)?.toDouble(),
        minCritical: (json['minCritical'] as num?)?.toDouble(),
        maxCritical: (json['maxCritical'] as num?)?.toDouble(),
        nhisTariffGhs: (json['nhisTariffGhs'] as num?)?.toDouble() ?? 0.0,
        nhisCovered: json['nhisCovered'] as bool? ?? true,
        turnaroundTimeMins: json['turnaroundTimeMins'] as int? ?? 30,
      );
}

/// Standard ClinicOS-compatible Level B1 Health Centre Diagnostic Catalog
const List<LabTestDef> hcLabTestCatalog = [
  LabTestDef(
    code: '32710-6',
    shortLabel: 'Malaria RDT',
    display: 'Malaria Rapid Diagnostic Test',
    category: 'Parasitology',
    specimen: 'Capillary / Whole Blood',
    resultType: LabResultType.coded,
    options: [
      'Negative',
      'Positive (P. falciparum)',
      'Positive (Pan)',
      'Invalid'
    ],
    refRange: 'Negative',
    nhisTariffGhs: 8.0,
    turnaroundTimeMins: 15,
  ),
  LabTestDef(
    code: '59408-5',
    shortLabel: 'Blood Film (BFs)',
    display: 'Blood Film for Malaria Parasites (Microscopy)',
    category: 'Parasitology',
    specimen: 'Whole Blood (EDTA)',
    resultType: LabResultType.text,
    refRange: 'No parasites seen (NPS)',
    nhisTariffGhs: 12.0,
    turnaroundTimeMins: 45,
  ),
  LabTestDef(
    code: '718-7',
    shortLabel: 'Hemoglobin (Hb)',
    display: 'Hemoglobin Concentration (Hemocue)',
    category: 'Haematology',
    specimen: 'Capillary / EDTA Blood',
    resultType: LabResultType.numeric,
    unit: 'g/dL',
    refRange: '11.5 - 16.5 g/dL',
    minNormal: 11.5,
    maxNormal: 16.5,
    minCritical: 7.0,
    maxCritical: 19.0,
    nhisTariffGhs: 10.0,
    turnaroundTimeMins: 10,
  ),
  LabTestDef(
    code: '57021-8',
    shortLabel: 'Full Blood Count (FBC)',
    display: 'Complete Blood Count (CBC Panel)',
    category: 'Haematology',
    specimen: 'Whole Blood (EDTA)',
    resultType: LabResultType.text,
    refRange: 'WBC: 4.0-10.0 x10^9/L, Hb: 11.5-16.5 g/dL, PLT: 150-450 x10^9/L',
    nhisTariffGhs: 25.0,
    turnaroundTimeMins: 45,
  ),
  LabTestDef(
    code: '1558-6',
    shortLabel: 'Fasting Blood Sugar (FBS)',
    display: 'Fasting Blood Glucose',
    category: 'Chemical Pathology',
    specimen: 'Fluoride Plasma / Capillary',
    resultType: LabResultType.numeric,
    unit: 'mmol/L',
    refRange: '3.9 - 5.6 mmol/L',
    minNormal: 3.9,
    maxNormal: 5.6,
    minCritical: 2.5,
    maxCritical: 16.0,
    nhisTariffGhs: 12.0,
    turnaroundTimeMins: 15,
  ),
  LabTestDef(
    code: '2345-7',
    shortLabel: 'Random Blood Sugar (RBS)',
    display: 'Random Blood Glucose',
    category: 'Chemical Pathology',
    specimen: 'Capillary / Fluoride Plasma',
    resultType: LabResultType.numeric,
    unit: 'mmol/L',
    refRange: '4.0 - 7.8 mmol/L',
    minNormal: 4.0,
    maxNormal: 7.8,
    minCritical: 2.5,
    maxCritical: 18.0,
    nhisTariffGhs: 10.0,
    turnaroundTimeMins: 10,
  ),
  LabTestDef(
    code: '24357-6',
    shortLabel: 'Urinalysis (Dipstick)',
    display: 'Urine 10-Parameter Dipstick Panel',
    category: 'Clinical Microscopy',
    specimen: 'Midstream Urine',
    resultType: LabResultType.text,
    refRange: 'Negative / Normal for Protein, Glucose, Leukocytes, Nitrite',
    nhisTariffGhs: 8.0,
    turnaroundTimeMins: 15,
  ),
  LabTestDef(
    code: '5804-0',
    shortLabel: 'Urine R/E & Microscopy',
    display: 'Urine Routine Examination & Deposits',
    category: 'Clinical Microscopy',
    specimen: 'Midstream Urine',
    resultType: LabResultType.text,
    refRange:
        'WBC 0-5 / HPF, RBC 0-2 / HPF, Epithelial 0-5 / HPF, No casts/crystals',
    nhisTariffGhs: 15.0,
    turnaroundTimeMins: 30,
  ),
  LabTestDef(
    code: '626-2',
    shortLabel: 'Stool R/E',
    display: 'Stool Routine Examination for Ova & Parasites',
    category: 'Parasitology',
    specimen: 'Fresh Stool',
    resultType: LabResultType.text,
    refRange: 'No cysts, ova, or trophozoites seen',
    nhisTariffGhs: 12.0,
    turnaroundTimeMins: 30,
  ),
  LabTestDef(
    code: '18880-7',
    shortLabel: 'Widal Test',
    display: 'Salmonella Typhi & Paratyphi Antibody Titre',
    category: 'Serology',
    specimen: 'Serum',
    resultType: LabResultType.text,
    refRange: 'TO < 1:80, TH < 1:80 (Non-significant)',
    nhisTariffGhs: 15.0,
    turnaroundTimeMins: 30,
  ),
  LabTestDef(
    code: '5195-3',
    shortLabel: 'HBsAg Screening',
    display: 'Hepatitis B Surface Antigen Rapid Screen',
    category: 'Serology',
    specimen: 'Serum / Plasma / Whole Blood',
    resultType: LabResultType.coded,
    options: ['Non-Reactive', 'Reactive'],
    refRange: 'Non-Reactive',
    nhisTariffGhs: 12.0,
    turnaroundTimeMins: 20,
  ),
  LabTestDef(
    code: '13955-0',
    shortLabel: 'HCV Screening',
    display: 'Hepatitis C Antibody Rapid Screen',
    category: 'Serology',
    specimen: 'Serum / Plasma / Whole Blood',
    resultType: LabResultType.coded,
    options: ['Non-Reactive', 'Reactive'],
    refRange: 'Non-Reactive',
    nhisTariffGhs: 12.0,
    turnaroundTimeMins: 20,
  ),
  LabTestDef(
    code: '20507-0',
    shortLabel: 'Syphilis (VDRL / RPR)',
    display: 'Treponemal / Non-Treponemal Rapid Screen',
    category: 'Serology',
    specimen: 'Serum / Whole Blood',
    resultType: LabResultType.coded,
    options: ['Non-Reactive', 'Reactive'],
    refRange: 'Non-Reactive',
    nhisTariffGhs: 10.0,
    turnaroundTimeMins: 20,
  ),
  LabTestDef(
    code: '56888-1',
    shortLabel: 'HIV 1/2 Rapid Test',
    display: 'HIV 1/2 Diagnostic Screening (Determine / Stat-Pak)',
    category: 'Serology',
    specimen: 'Capillary / Whole Blood',
    resultType: LabResultType.coded,
    options: ['Non-Reactive', 'Reactive', 'Invalid'],
    refRange: 'Non-Reactive',
    nhisTariffGhs: 0.0, // National HIV/AIDS Control Programme
    turnaroundTimeMins: 15,
  ),
  LabTestDef(
    code: '2106-3',
    shortLabel: 'Pregnancy Test (UPT)',
    display: 'Urine Pregnancy Test (hCG Strip)',
    category: 'Serology',
    specimen: 'Early Morning Urine',
    resultType: LabResultType.coded,
    options: ['Negative', 'Positive'],
    refRange: 'Negative',
    nhisTariffGhs: 8.0,
    turnaroundTimeMins: 10,
  ),
  LabTestDef(
    code: '11545-1',
    shortLabel: 'Sputum AFB Smear',
    display: 'Sputum Smear Microscopy for Acid-Fast Bacilli',
    category: 'Microbiology',
    specimen: 'Early Morning Sputum',
    resultType: LabResultType.coded,
    options: [
      'Negative (No AFB seen)',
      'Positive 1+',
      'Positive 2+',
      'Positive 3+'
    ],
    refRange: 'Negative (No AFB seen)',
    nhisTariffGhs: 0.0, // National TB Programme
    turnaroundTimeMins: 60,
  ),
  LabTestDef(
    code: '883-9',
    shortLabel: 'Blood Group & Rh',
    display: 'ABO and Rhesus Factor Typing',
    category: 'Haematology',
    specimen: 'Whole Blood (EDTA)',
    resultType: LabResultType.coded,
    options: [
      'A Positive',
      'A Negative',
      'B Positive',
      'B Negative',
      'AB Positive',
      'AB Negative',
      'O Positive',
      'O Negative'
    ],
    refRange: 'N/A',
    nhisTariffGhs: 15.0,
    turnaroundTimeMins: 20,
  ),
  LabTestDef(
    code: '14309-9',
    shortLabel: 'Sickling Test',
    display: 'Sickling Screening (Sodium Metabisulfite)',
    category: 'Haematology',
    specimen: 'Whole Blood (EDTA)',
    resultType: LabResultType.coded,
    options: ['Negative', 'Positive'],
    refRange: 'Negative',
    nhisTariffGhs: 12.0,
    turnaroundTimeMins: 30,
  ),
  LabTestDef(
    code: '2160-0',
    shortLabel: 'Serum Creatinine',
    display: 'Serum Creatinine (Renal Function)',
    category: 'Chemical Pathology',
    specimen: 'Serum / Lithium Heparin Plasma',
    resultType: LabResultType.numeric,
    unit: 'umol/L',
    refRange: '53 - 106 umol/L',
    minNormal: 53.0,
    maxNormal: 106.0,
    minCritical: 30.0,
    maxCritical: 350.0,
    nhisTariffGhs: 18.0,
    turnaroundTimeMins: 45,
  ),
];

@immutable
class DiagnosticOrder {
  final String id;
  final String? encounterId;
  final String patientId;
  final String patientName;
  final String patientFolderNumber;
  final int patientAge;
  final String patientGender;
  final List<LabTestDef> tests;
  final String priority; // 'ROUTINE', 'URGENT', 'STAT'
  final LabOrderStatus status;
  final String orderedBy;
  final DateTime orderedAt;
  final DateTime? sampleCollectedAt;
  final String? accessionNumber;
  final String clinicalIndication;
  final String requestingService;
  final String? specimenDetails;
  final String? collectedBy;
  final DateTime? sampleReceivedAt;
  final bool isReferredOut;
  final String? referredToFacility;
  final String? referralReason;

  const DiagnosticOrder({
    required this.id,
    this.encounterId,
    required this.patientId,
    required this.patientName,
    required this.patientFolderNumber,
    required this.patientAge,
    required this.patientGender,
    required this.tests,
    this.priority = 'ROUTINE',
    this.status = LabOrderStatus.ordered,
    required this.orderedBy,
    required this.orderedAt,
    this.sampleCollectedAt,
    this.accessionNumber,
    this.clinicalIndication = 'Routine clinical evaluation',
    this.requestingService = 'OPD / General Consultation',
    this.specimenDetails,
    this.collectedBy,
    this.sampleReceivedAt,
    this.isReferredOut = false,
    this.referredToFacility,
    this.referralReason,
  });

  double get totalTariffGhs => tests.fold(
      0.0, (sum, t) => sum + (t.nhisCovered ? t.nhisTariffGhs : 0.0));

  DiagnosticOrder copyWith({
    String? id,
    String? encounterId,
    String? patientId,
    String? patientName,
    String? patientFolderNumber,
    int? patientAge,
    String? patientGender,
    List<LabTestDef>? tests,
    String? priority,
    LabOrderStatus? status,
    String? orderedBy,
    DateTime? orderedAt,
    DateTime? sampleCollectedAt,
    String? accessionNumber,
    String? clinicalIndication,
    String? requestingService,
    String? specimenDetails,
    String? collectedBy,
    DateTime? sampleReceivedAt,
    bool? isReferredOut,
    String? referredToFacility,
    String? referralReason,
  }) {
    return DiagnosticOrder(
      id: id ?? this.id,
      encounterId: encounterId ?? this.encounterId,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientFolderNumber: patientFolderNumber ?? this.patientFolderNumber,
      patientAge: patientAge ?? this.patientAge,
      patientGender: patientGender ?? this.patientGender,
      tests: tests ?? this.tests,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      orderedBy: orderedBy ?? this.orderedBy,
      orderedAt: orderedAt ?? this.orderedAt,
      sampleCollectedAt: sampleCollectedAt ?? this.sampleCollectedAt,
      accessionNumber: accessionNumber ?? this.accessionNumber,
      clinicalIndication: clinicalIndication ?? this.clinicalIndication,
      requestingService: requestingService ?? this.requestingService,
      specimenDetails: specimenDetails ?? this.specimenDetails,
      collectedBy: collectedBy ?? this.collectedBy,
      sampleReceivedAt: sampleReceivedAt ?? this.sampleReceivedAt,
      isReferredOut: isReferredOut ?? this.isReferredOut,
      referredToFacility: referredToFacility ?? this.referredToFacility,
      referralReason: referralReason ?? this.referralReason,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'encounterId': encounterId,
        'patientId': patientId,
        'patientName': patientName,
        'patientFolderNumber': patientFolderNumber,
        'patientAge': patientAge,
        'patientGender': patientGender,
        'tests': tests.map((t) => t.toJson()).toList(),
        'priority': priority,
        'status': status.code,
        'orderedBy': orderedBy,
        'orderedAt': orderedAt.toIso8601String(),
        'sampleCollectedAt': sampleCollectedAt?.toIso8601String(),
        'accessionNumber': accessionNumber,
        'clinicalIndication': clinicalIndication,
        'requestingService': requestingService,
        if (specimenDetails != null) 'specimenDetails': specimenDetails,
        if (collectedBy != null) 'collectedBy': collectedBy,
        if (sampleReceivedAt != null)
          'sampleReceivedAt': sampleReceivedAt!.toIso8601String(),
        'isReferredOut': isReferredOut,
        if (referredToFacility != null)
          'referredToFacility': referredToFacility,
        if (referralReason != null) 'referralReason': referralReason,
      };

  factory DiagnosticOrder.fromJson(Map<String, dynamic> json) =>
      DiagnosticOrder(
        id: json['id'] as String,
        encounterId: json['encounterId'] as String?,
        patientId: json['patientId'] as String,
        patientName: json['patientName'] as String,
        patientFolderNumber: json['patientFolderNumber'] as String? ?? 'HC-REC',
        patientAge: json['patientAge'] as int? ?? 30,
        patientGender: json['patientGender'] as String? ?? 'F',
        tests: (json['tests'] as List<dynamic>? ?? [])
            .map(
                (t) => LabTestDef.fromJson(Map<String, dynamic>.from(t as Map)))
            .toList(),
        priority: json['priority'] as String? ?? 'ROUTINE',
        status: LabOrderStatus.fromCode(json['status'] as String?),
        orderedBy: json['orderedBy'] as String? ?? 'Physician Assistant',
        orderedAt: DateTime.tryParse(json['orderedAt'] as String? ?? '') ??
            DateTime.now(),
        sampleCollectedAt: json['sampleCollectedAt'] != null
            ? DateTime.tryParse(json['sampleCollectedAt'] as String)
            : null,
        accessionNumber: json['accessionNumber'] as String?,
        clinicalIndication: json['clinicalIndication'] as String? ?? '',
        requestingService:
            json['requestingService'] as String? ?? 'OPD / General Consultation',
        specimenDetails: json['specimenDetails'] as String?,
        collectedBy: json['collectedBy'] as String?,
        sampleReceivedAt: json['sampleReceivedAt'] != null
            ? DateTime.tryParse(json['sampleReceivedAt'] as String)
            : null,
        isReferredOut: json['isReferredOut'] as bool? ?? false,
        referredToFacility: json['referredToFacility'] as String?,
        referralReason: json['referralReason'] as String?,
      );
}

@immutable
class LabResultItem {
  final String testCode;
  final String testName;
  final String loincCode;
  final String resultValue;
  final double? numericValue;
  final String? unit;
  final LabFlag flag;
  final String refRange;
  final String technicianNotes;

  const LabResultItem({
    required this.testCode,
    required this.testName,
    required this.loincCode,
    required this.resultValue,
    this.numericValue,
    this.unit,
    this.flag = LabFlag.unreviewed,
    required this.refRange,
    this.technicianNotes = '',
  });

  Map<String, dynamic> toJson() => {
        'testCode': testCode,
        'testName': testName,
        'loincCode': loincCode,
        'resultValue': resultValue,
        'numericValue': numericValue,
        'unit': unit,
        'flag': flag.code,
        'refRange': refRange,
        'technicianNotes': technicianNotes,
      };

  factory LabResultItem.fromJson(Map<String, dynamic> json) => LabResultItem(
        testCode: json['testCode'] as String,
        testName: json['testName'] as String,
        loincCode: json['loincCode'] as String,
        resultValue: json['resultValue'] as String,
        numericValue: (json['numericValue'] as num?)?.toDouble(),
        unit: json['unit'] as String?,
        flag: LabFlag.fromCode(json['flag'] as String?),
        refRange: json['refRange'] as String? ?? '',
        technicianNotes: json['technicianNotes'] as String? ?? '',
      );
}

@immutable
class DiagnosticResult {
  final String id;
  final String orderId;
  final String? encounterId;
  final String patientId;
  final String patientName;
  final String patientFolderNumber;
  final List<LabResultItem> items;
  final String technicianName;
  final DateTime processedAt;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final String clinicalSummary;
  final bool isVerified;

  const DiagnosticResult({
    required this.id,
    required this.orderId,
    this.encounterId,
    required this.patientId,
    required this.patientName,
    required this.patientFolderNumber,
    required this.items,
    required this.technicianName,
    required this.processedAt,
    this.verifiedBy,
    this.verifiedAt,
    this.clinicalSummary = '',
    this.isVerified = false,
  });

  DiagnosticResult copyWith({
    String? id,
    String? orderId,
    String? encounterId,
    String? patientId,
    String? patientName,
    String? patientFolderNumber,
    List<LabResultItem>? items,
    String? technicianName,
    DateTime? processedAt,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? clinicalSummary,
    bool? isVerified,
  }) {
    return DiagnosticResult(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      encounterId: encounterId ?? this.encounterId,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientFolderNumber: patientFolderNumber ?? this.patientFolderNumber,
      items: items ?? this.items,
      technicianName: technicianName ?? this.technicianName,
      processedAt: processedAt ?? this.processedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      clinicalSummary: clinicalSummary ?? this.clinicalSummary,
      isVerified: isVerified ?? this.isVerified,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'encounterId': encounterId,
        'patientId': patientId,
        'patientName': patientName,
        'patientFolderNumber': patientFolderNumber,
        'items': items.map((i) => i.toJson()).toList(),
        'technicianName': technicianName,
        'processedAt': processedAt.toIso8601String(),
        'verifiedBy': verifiedBy,
        'verifiedAt': verifiedAt?.toIso8601String(),
        'clinicalSummary': clinicalSummary,
        'isVerified': isVerified,
      };

  factory DiagnosticResult.fromJson(Map<String, dynamic> json) =>
      DiagnosticResult(
        id: json['id'] as String,
        orderId: json['orderId'] as String,
        encounterId: json['encounterId'] as String?,
        patientId: json['patientId'] as String,
        patientName: json['patientName'] as String,
        patientFolderNumber: json['patientFolderNumber'] as String? ?? 'HC-REC',
        items: (json['items'] as List<dynamic>? ?? [])
            .map((i) =>
                LabResultItem.fromJson(Map<String, dynamic>.from(i as Map)))
            .toList(),
        technicianName: json['technicianName'] as String? ?? 'Lab Scientist',
        processedAt: DateTime.tryParse(json['processedAt'] as String? ?? '') ??
            DateTime.now(),
        verifiedBy: json['verifiedBy'] as String?,
        verifiedAt: json['verifiedAt'] != null
            ? DateTime.tryParse(json['verifiedAt'] as String)
            : null,
        clinicalSummary: json['clinicalSummary'] as String? ?? '',
        isVerified: json['isVerified'] as bool? ?? false,
      );
}
