import 'package:meta/meta.dart';

import 'who_growth_reference.dart';

enum VaccineType {
  bcg('BCG', 'BCG (Birth)', 0, 0),
  opv0('OPV_0', 'OPV 0 (Birth)', 0, 0),
  opv1('OPV_1', 'OPV 1 (6 wks)', 42, 1),
  opv2('OPV_2', 'OPV 2 (10 wks)', 70, 2),
  opv3('OPV_3', 'OPV 3 (14 wks)', 98, 3),
  penta1('PENTA_1', 'Penta 1 (6 wks)', 42, 1),
  penta2('PENTA_2', 'Penta 2 (10 wks)', 70, 2),
  penta3('PENTA_3', 'Penta 3 (14 wks)', 98, 3),
  rota1('ROTA_1', 'Rota 1 (6 wks)', 42, 1),
  rota2('ROTA_2', 'Rota 2 (10 wks)', 70, 2),
  pcv1('PCV_1', 'PCV 1 (6 wks)', 42, 1),
  pcv2('PCV_2', 'PCV 2 (10 wks)', 70, 2),
  pcv3('PCV_3', 'PCV 3 (14 wks)', 98, 3),
  measles1('MEASLES_1', 'Measles 1 (9 mos)', 270, 1),
  yellowFever('YELLOW_FEVER', 'Yellow Fever (9 mos)', 270, 1);

  final String code;
  final String label;
  final int minAgeDays;
  final int doseNumber;

  const VaccineType(this.code, this.label, this.minAgeDays, this.doseNumber);

  static VaccineType fromCode(String code) {
    return VaccineType.values.firstWhere(
      (v) => v.code == code,
      orElse: () => VaccineType.bcg,
    );
  }
}

@immutable
class VaccineDose {
  final String id;
  final String patientId;
  final String vaccineCode;
  final int doseNumber;
  final String batchId;
  final String batchNumber;
  final String givenDate; // YYYY-MM-DD
  final String workerId;
  final bool eligibilityPassed;
  final String sessionType; // fixed | outreach | school

  const VaccineDose({
    required this.id,
    required this.patientId,
    required this.vaccineCode,
    required this.doseNumber,
    required this.batchId,
    required this.batchNumber,
    required this.givenDate,
    required this.workerId,
    this.eligibilityPassed = true,
    this.sessionType = 'fixed',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'vaccineCode': vaccineCode,
        'doseNumber': doseNumber,
        'batchId': batchId,
        'batchNumber': batchNumber,
        'givenDate': givenDate,
        'workerId': workerId,
        'eligibilityPassed': eligibilityPassed,
        'sessionType': sessionType,
      };

  factory VaccineDose.fromJson(Map<String, dynamic> json) => VaccineDose(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        vaccineCode: json['vaccineCode'] as String,
        doseNumber: json['doseNumber'] as int? ?? 1,
        batchId: json['batchId'] as String? ?? 'batch-default',
        batchNumber: json['batchNumber'] as String? ?? 'UNSPECIFIED',
        givenDate: json['givenDate'] as String? ?? '2026-01-01',
        workerId: json['workerId'] as String? ?? 'system',
        eligibilityPassed: json['eligibilityPassed'] as bool? ?? true,
        sessionType: json['sessionType'] as String? ?? 'fixed',
      );
}

@immutable
class VaccineEligibilityResult {
  final bool eligible;
  final List<String> reasons;

  const VaccineEligibilityResult({
    required this.eligible,
    required this.reasons,
  });
}

abstract final class VaccineScheduleGuard {
  static VaccineEligibilityResult validate({
    required String patientDob,
    required String vaccineCode,
    required String givenDate,
    required List<VaccineDose> priorDoses,
  }) {
    final reasons = <String>[];
    final dob = DateTime.tryParse(patientDob);
    final given = DateTime.tryParse(givenDate);

    if (dob == null || given == null) {
      return const VaccineEligibilityResult(
        eligible: false,
        reasons: ['Valid date of birth and administration date are required.'],
      );
    }

    final ageDays = given.difference(dob).inDays;
    final target = VaccineType.fromCode(vaccineCode);

    // 1. General age check
    if (ageDays < target.minAgeDays) {
      final weeks = ageDays ~/ 7;
      final requiredWeeks = target.minAgeDays ~/ 7;
      reasons.add(
        'Child is $weeks weeks old ($ageDays days). '
        '${target.label} requires a minimum age of $requiredWeeks weeks (${target.minAgeDays} days).',
      );
    }

    // 2. Specific Pentavalent 2 interval safeguard
    if (vaccineCode == 'PENTA_2') {
      final p1 = priorDoses.where((d) => d.vaccineCode == 'PENTA_1').toList();
      if (p1.isEmpty) {
        reasons.add(
          'Pentavalent 1 must be recorded before Pentavalent 2 can be administered.',
        );
      } else {
        final p1Date = DateTime.tryParse(p1.last.givenDate);
        if (p1Date != null) {
          final intervalDays = given.difference(p1Date).inDays;
          if (intervalDays < 28) {
            reasons.add(
              'Interval between Penta 1 and Penta 2 is only $intervalDays days. '
              'A minimum interval of 4 weeks (28 days) is clinically required.',
            );
          }
        }
      }
    }

    // 3. Specific Pentavalent 3 interval safeguard
    if (vaccineCode == 'PENTA_3') {
      final p2 = priorDoses.where((d) => d.vaccineCode == 'PENTA_2').toList();
      if (p2.isEmpty) {
        reasons.add(
          'Pentavalent 2 must be recorded before Pentavalent 3 can be administered.',
        );
      } else {
        final p2Date = DateTime.tryParse(p2.last.givenDate);
        if (p2Date != null) {
          final intervalDays = given.difference(p2Date).inDays;
          if (intervalDays < 28) {
            reasons.add(
              'Interval between Penta 2 and Penta 3 is only $intervalDays days. '
              'A minimum interval of 4 weeks (28 days) is clinically required.',
            );
          }
        }
      }
    }

    // 4. Duplicate dose check
    final duplicate =
        priorDoses.where((d) => d.vaccineCode == vaccineCode).toList();
    if (duplicate.isNotEmpty) {
      reasons.add(
        'Vaccine ${target.label} was already administered on ${duplicate.first.givenDate}.',
      );
    }

    return VaccineEligibilityResult(
      eligible: reasons.isEmpty,
      reasons: reasons,
    );
  }
}

@immutable
class ChildHealthRecord {
  final String id;
  final String patientId;
  final DateTime visitDate;
  final String workerId;
  final double weightKg;
  final double? heightCm;
  final double? muacCm;
  final String growthStatus; // 'NORMAL' | 'MAM' | 'SAM' | 'OVERWEIGHT'
  final double? growthZScore;
  final String? growthReference;
  final bool vitaminAGiven;
  final bool dewormingGiven;
  final bool llinVerified;
  final String? developmentalNotes;

  /// Planned child-welfare follow-up date (YYYY-MM-DD), recorded by the worker.
  final String? nextVisitDate;

  const ChildHealthRecord({
    required this.id,
    required this.patientId,
    required this.visitDate,
    required this.workerId,
    required this.weightKg,
    this.heightCm,
    this.muacCm,
    this.growthStatus = 'NEEDS_REVIEW',
    this.growthZScore,
    this.growthReference,
    this.vitaminAGiven = false,
    this.dewormingGiven = false,
    this.llinVerified = true,
    this.developmentalNotes,
    this.nextVisitDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'visitDate': visitDate.toIso8601String(),
        'workerId': workerId,
        'weightKg': weightKg,
        if (heightCm != null) 'heightCm': heightCm,
        if (muacCm != null) 'muacCm': muacCm,
        'growthStatus': growthStatus,
        if (growthZScore != null) 'growthZScore': growthZScore,
        if (growthReference != null) 'growthReference': growthReference,
        'vitaminAGiven': vitaminAGiven,
        'dewormingGiven': dewormingGiven,
        'llinVerified': llinVerified,
        if (developmentalNotes != null)
          'developmentalNotes': developmentalNotes,
        if (nextVisitDate != null) 'nextVisitDate': nextVisitDate,
      };

  factory ChildHealthRecord.fromJson(Map<String, dynamic> json) =>
      ChildHealthRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        visitDate: DateTime.tryParse(json['visitDate'] as String? ?? '') ??
            DateTime.now(),
        workerId: json['workerId'] as String,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 5.0,
        heightCm: (json['heightCm'] as num?)?.toDouble(),
        muacCm: (json['muacCm'] as num?)?.toDouble(),
        growthStatus: json['growthStatus'] as String? ?? 'NEEDS_REVIEW',
        growthZScore: (json['growthZScore'] as num?)?.toDouble(),
        growthReference: json['growthReference'] as String?,
        vitaminAGiven: json['vitaminAGiven'] as bool? ?? false,
        dewormingGiven: json['dewormingGiven'] as bool? ?? false,
        llinVerified: json['llinVerified'] as bool? ?? true,
        developmentalNotes: json['developmentalNotes'] as String?,
        nextVisitDate: json['nextVisitDate'] as String?,
      );

  factory ChildHealthRecord.fromAssessment({
    required String id,
    required String patientId,
    required DateTime visitDate,
    required String workerId,
    required double weightKg,
    required double heightCm,
    required WhoGrowthAssessment assessment,
    double? muacCm,
    bool vitaminAGiven = false,
    bool dewormingGiven = false,
    bool llinVerified = true,
    String? developmentalNotes,
    String? nextVisitDate,
  }) =>
      ChildHealthRecord(
        id: id,
        patientId: patientId,
        visitDate: visitDate,
        workerId: workerId,
        weightKg: weightKg,
        heightCm: heightCm,
        muacCm: muacCm,
        growthStatus: assessment.status.storageValue,
        growthZScore: assessment.zScore,
        growthReference: assessment.reference?.code,
        vitaminAGiven: vitaminAGiven,
        dewormingGiven: dewormingGiven,
        llinVerified: llinVerified,
        developmentalNotes: developmentalNotes,
        nextVisitDate: nextVisitDate,
      );
}

