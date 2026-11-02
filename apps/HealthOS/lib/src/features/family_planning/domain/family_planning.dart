import 'package:meta/meta.dart';

enum FpMethod {
  combinedOralPills('COC', 'Combined Oral Contraceptive (Microgynon)'),
  progestinOnlyPills('POP', 'Progestin-Only Pill (Microlut)'),
  depoProvera('DMPA_IM', 'Depo-Provera / DMPA-IM Injection'),
  sayanaPress('DMPA_SC', 'Sayana Press / DMPA-SC Subcutaneous'),
  norigynon('MONTHLY_INJ', 'Norigynon Monthly Injection'),
  implantsJadelle('JADELLE', 'Jadelle Subdermal Implants (5 yrs)'),
  implantsImplanon('IMPLANON', 'Implanon NXT Subdermal Implant (3 yrs)'),
  maleCondoms('MALE_CONDOM', 'Male Condoms (Pieces)'),
  femaleCondoms('FEMALE_CONDOM', 'Female Condoms (Pieces)'),
  emergencyContraceptive('ECP', 'Emergency Contraceptive Pill (Levonorgestrel)'),
  iud('IUD', 'Intrauterine Contraceptive Device (Copper T)'),
  cycleBeads('CYCLE_BEADS', 'Standard Days Method (CycleBeads)');

  final String code;
  final String label;
  const FpMethod(this.code, this.label);

  static FpMethod fromCode(String code) {
    return FpMethod.values.firstWhere(
      (m) => m.code == code,
      orElse: () => FpMethod.maleCondoms,
    );
  }
}

enum AcceptorType {
  newAcceptor('NEW', 'New Acceptor (First time in life or new method)'),
  continuingUser('CONTINUING', 'Continuing User / Revisit'),
  switcher('SWITCHER', 'Switching from another FP method');

  final String code;
  final String label;
  const AcceptorType(this.code, this.label);

  static AcceptorType fromCode(String code) {
    return AcceptorType.values.firstWhere(
      (a) => a.code == code,
      orElse: () => AcceptorType.newAcceptor,
    );
  }
}

@immutable
class FpClientRecord {
  final String id;
  final String patientId;
  final DateTime registeredDate;
  final String workerId;
  final FpMethod primaryMethod;
  final AcceptorType acceptorType;
  final int quantityDispensed;
  final String? batchNumber;
  final double? bloodPressureSys;
  final double? bloodPressureDia;
  final double? weightKg;
  final String? nextAppointmentDate;
  final String? notes;

  const FpClientRecord({
    required this.id,
    required this.patientId,
    required this.registeredDate,
    required this.workerId,
    required this.primaryMethod,
    required this.acceptorType,
    this.quantityDispensed = 1,
    this.batchNumber,
    this.bloodPressureSys,
    this.bloodPressureDia,
    this.weightKg,
    this.nextAppointmentDate,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'registeredDate': registeredDate.toIso8601String(),
        'workerId': workerId,
        'primaryMethod': primaryMethod.code,
        'acceptorType': acceptorType.code,
        'quantityDispensed': quantityDispensed,
        if (batchNumber != null) 'batchNumber': batchNumber,
        if (bloodPressureSys != null) 'bloodPressureSys': bloodPressureSys,
        if (bloodPressureDia != null) 'bloodPressureDia': bloodPressureDia,
        if (weightKg != null) 'weightKg': weightKg,
        if (nextAppointmentDate != null)
          'nextAppointmentDate': nextAppointmentDate,
        if (notes != null) 'notes': notes,
      };

  factory FpClientRecord.fromJson(Map<String, dynamic> json) => FpClientRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        registeredDate:
            DateTime.tryParse(json['registeredDate'] as String? ?? '') ??
                DateTime.now(),
        workerId: json['workerId'] as String,
        primaryMethod:
            FpMethod.fromCode(json['primaryMethod'] as String? ?? ''),
        acceptorType:
            AcceptorType.fromCode(json['acceptorType'] as String? ?? ''),
        quantityDispensed: json['quantityDispensed'] as int? ?? 1,
        batchNumber: json['batchNumber'] as String?,
        bloodPressureSys: (json['bloodPressureSys'] as num?)?.toDouble(),
        bloodPressureDia: (json['bloodPressureDia'] as num?)?.toDouble(),
        weightKg: (json['weightKg'] as num?)?.toDouble(),
        nextAppointmentDate: json['nextAppointmentDate'] as String?,
        notes: json['notes'] as String?,
      );
}

