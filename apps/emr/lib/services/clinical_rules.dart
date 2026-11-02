/// Clinical Decision Support Rules & Danger Sign Alerts for Primary Health Care
class ClinicalRuleResult {
  final bool hasAlert;
  final String message;
  final bool isDanger;

  const ClinicalRuleResult({
    required this.hasAlert,
    required this.message,
    this.isDanger = false,
  });

  static const empty = ClinicalRuleResult(hasAlert: false, message: '');
}

class ClinicalRulesService {
  /// Evaluates clinical values entered in a form and returns warnings/alerts.
  static List<ClinicalRuleResult> evaluate(Map<String, dynamic> values) {
    final alerts = <ClinicalRuleResult>[];

    // 1. Axillary Temperature check
    final tempVal = _parseDouble(values['temp'] ?? values['mother_temp'] ?? values['temperature']);
    if (tempVal != null) {
      if (tempVal >= 39.0) {
        alerts.add(ClinicalRuleResult(
          hasAlert: true,
          isDanger: true,
          message: 'CRITICAL HIGH FEVER ($tempVal°C): Initiate cooling, rapid malaria testing, and screen for severe infection.',
        ));
      } else if (tempVal >= 37.5) {
        alerts.add(ClinicalRuleResult(
          hasAlert: true,
          isDanger: false,
          message: 'FEVER ALERT ($tempVal°C): Perform Malaria RDT and check for danger signs.',
        ));
      }
    }

    // 2. Blood Pressure check (Systolic & Diastolic)
    final sysVal = _parseDouble(values['sys_bp'] ?? values['bp_sys'] ?? values['systolic']);
    final diaVal = _parseDouble(values['dia_bp'] ?? values['bp_dia'] ?? values['diastolic']);

    if (sysVal != null || diaVal != null) {
      final sys = sysVal ?? 0;
      final dia = diaVal ?? 0;

      if (sys >= 160 || dia >= 110) {
        alerts.add(ClinicalRuleResult(
          hasAlert: true,
          isDanger: true,
          message: 'SEVERE HYPERTENSION / IMPENDING ECLAMPSIA (${sys.toInt()}/${dia.toInt()} mmHg): Urgent management & referral preparation.',
        ));
      } else if (sys >= 140 || dia >= 90) {
        alerts.add(ClinicalRuleResult(
          hasAlert: true,
          isDanger: false,
          message: 'HYPERTENSION ALERT (${sys.toInt()}/${dia.toInt()} mmHg): Recheck BP after 15 mins rest and test urine protein.',
        ));
      }
    }

    // 3. Child Mid-Upper Arm Circumference (MUAC)
    final muacVal = _parseDouble(values['muac_cm'] ?? values['muac']);
    if (muacVal != null) {
      if (muacVal < 11.5) {
        alerts.add(ClinicalRuleResult(
          hasAlert: true,
          isDanger: true,
          message: 'RED FLAG: SEVERE ACUTE MALNUTRITION (MUAC $muacVal cm): Enrol in CMAM / RUTF treatment immediately.',
        ));
      } else if (muacVal < 12.5) {
        alerts.add(ClinicalRuleResult(
          hasAlert: true,
          isDanger: false,
          message: 'YELLOW FLAG: MODERATE ACUTE MALNUTRITION (MUAC $muacVal cm): Counsel caregiver and schedule growth monitoring.',
        ));
      }
    }

    return alerts;
  }

  static double? _parseDouble(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    if (val is String) {
      return double.tryParse(val.trim());
    }
    return null;
  }
}

