import 'fp_models.dart';

/// Evaluates GHS Family Planning classification rules and maps methods/commodities.
class FpClassificationEngine {
  /// Classifies a service contact based on client history, previous visits in year,
  /// method actions and commodity issues.
  static FpClassificationResult classifyContact({
    required bool counsellingOnlyVisit,
    required String modernFpEverBeforeToday, // 'yes', 'no', 'unknown'
    required bool hasPriorQualifyingContactThisYear,
    required bool hasCommodityIssued,
    required bool hasModernMethodAcceptedOrActive,
    required bool isRemovalOrReviewOnly,
  }) {
    // Rule 1: Counselling-only visit
    if (counsellingOnlyVisit || (!hasModernMethodAcceptedOrActive && !hasCommodityIssued && !isRemovalOrReviewOnly)) {
      return const FpClassificationResult(
        type: FpClassificationType.counsellingOnly,
        basis: 'Client received FP counselling only; no modern method accepted, dispensed or administered.',
      );
    }

    // Rule 2: Incomplete or unknown history
    if (modernFpEverBeforeToday == 'unknown') {
      return const FpClassificationResult(
        type: FpClassificationType.unresolved,
        basis: 'Prior modern FP history is unknown or unverified; requires reviewer confirmation.',
      );
    }

    // Rule 3: No prior modern FP use ever in client's lifetime -> First-Ever Acceptor
    if (modernFpEverBeforeToday == 'no') {
      return const FpClassificationResult(
        type: FpClassificationType.newAcceptorFirstEver,
        basis: 'First modern contraceptive method ever accepted in client lifetime (New Acceptor).',
      );
    }

    // Rule 4: Prior modern FP user with first qualifying facility visit in reporting year
    if (!hasPriorQualifyingContactThisYear) {
      if (hasCommodityIssued) {
        return const FpClassificationResult(
          type: FpClassificationType.continuingAcceptorWithCommodities,
          basis: 'Prior modern method user making first qualifying facility contact of the year, with commodities issued.',
        );
      } else {
        return const FpClassificationResult(
          type: FpClassificationType.continuingAcceptorWithoutCommodities,
          basis: 'Prior modern method user making first qualifying facility contact of the year, without commodities issued (e.g., long-acting method review).',
        );
      }
    }

    // Rule 5: Subsequent visit in the same reporting calendar year
    if (hasCommodityIssued) {
      return const FpClassificationResult(
        type: FpClassificationType.fpVisitWithCommodities,
        basis: 'Subsequent qualifying visit in the same calendar year, with method/commodities resupplied.',
      );
    } else {
      return const FpClassificationResult(
        type: FpClassificationType.fpVisitWithoutCommodities,
        basis: 'Subsequent visit in the same calendar year, without commodities issued (e.g., follow-up review or removal).',
      );
    }
  }

  /// Calculates client's age in full years on a given service date.
  static int calculateAge(String? dateOfBirth, String serviceDate) {
    if (dateOfBirth == null || dateOfBirth.isEmpty) return 25; // Default adult if missing
    try {
      final dob = DateTime.parse(dateOfBirth);
      final sDate = DateTime.parse(serviceDate);
      int age = sDate.year - dob.year;
      if (sDate.month < dob.month || (sDate.month == dob.month && sDate.day < dob.day)) {
        age--;
      }
      return age < 0 ? 0 : age;
    } catch (_) {
      return 25;
    }
  }

  /// Resolves an internal or input method code to the canonical GHS Form B commodity row id.
  static String mapMethodToFormBCommodity(String methodCode) {
    final lower = methodCode.toLowerCase().trim();
    if (lower.contains('male_condom') || lower.contains('male condom')) {
      return FpCommodityRow.maleCondomLatex;
    }
    if (lower.contains('female_condom') || lower.contains('female condom')) {
      return FpCommodityRow.femaleCondom;
    }
    if (lower.contains('jadelle')) {
      return FpCommodityRow.jadelle;
    }
    if (lower.contains('implanon')) {
      return FpCommodityRow.implanonNxt;
    }
    if (lower.contains('sino') || lower.contains('zarin')) {
      return FpCommodityRow.sinoImplantZarin;
    }
    if (lower.contains('cycle_beads') || lower.contains('cycle beads')) {
      return FpCommodityRow.naturalCycleBeads;
    }
    if (lower.contains('natural_other') || lower.contains('natural other')) {
      return FpCommodityRow.naturalOthers;
    }
    if (lower.contains('sayana_self') || lower.contains('self_inject') || lower.contains('self inject')) {
      return FpCommodityRow.dmpaScSelfInject;
    }
    if (lower.contains('sayana') || lower.contains('dmpa_sc') || lower.contains('provider_admin')) {
      return FpCommodityRow.dmpaScProviderAdmin;
    }
    if (lower.contains('depo') || lower.contains('dmpa')) {
      return FpCommodityRow.dmpa150DepoProvera;
    }
    if (lower.contains('norigynon') || lower.contains('cic')) {
      return FpCommodityRow.cicNorigynon;
    }
    if (lower.contains('lng_ius') || lower.contains('lng-ius') || lower.contains('mirena')) {
      return FpCommodityRow.lngIus;
    }
    if (lower.contains('iud') || lower.contains('copper') || lower.contains('tcu380a')) {
      return FpCommodityRow.copperTcu380aIud;
    }
    if (lower.contains('cs_btl') || lower.contains('c/s btl')) {
      return FpCommodityRow.csBtl;
    }
    if (lower.contains('btl') || lower.contains('tubal ligation')) {
      return FpCommodityRow.btl;
    }
    if (lower.contains('vasectomy')) {
      return FpCommodityRow.vasectomy;
    }
    if (lower.contains('lam') || lower.contains('amenorrhea')) {
      return FpCommodityRow.lam;
    }
    if (lower.contains('emergency') || lower.contains('ecp') || lower.contains('postinor')) {
      return FpCommodityRow.emergencyContraceptivePills;
    }
    if (lower.contains('microlut') || lower.contains('pop') || lower.contains('ovrette')) {
      return FpCommodityRow.microlut;
    }
    if (lower.contains('microgynon') || lower.contains('pill') || lower.contains('lo-femenal')) {
      return FpCommodityRow.microgynon;
    }
    return FpCommodityRow.maleCondomLatex;
  }

  /// Maps a method code or commodity row to Form B2 row id (A through P).
  static String mapMethodToFormB2Row(String methodCode) {
    final formBId = mapMethodToFormBCommodity(methodCode);
    switch (formBId) {
      case FpCommodityRow.microgynon:
        return FpFormB2Row.fMicrogynon;
      case FpCommodityRow.microlut:
        return FpFormB2Row.gMicrolut;
      case FpCommodityRow.femaleCondom:
        return FpFormB2Row.cFemaleCondom;
      case FpCommodityRow.copperTcu380aIud:
      case FpCommodityRow.lngIus:
        return FpFormB2Row.eIud;
      case FpCommodityRow.emergencyContraceptivePills:
        return FpFormB2Row.hEmergencyContraceptive;
      case FpCommodityRow.dmpa150DepoProvera:
      case FpCommodityRow.dmpaScProviderAdmin:
      case FpCommodityRow.dmpaScSelfInject:
        return FpFormB2Row.jDepoProvera;
      case FpCommodityRow.btl:
        return FpFormB2Row.k1Btl;
      case FpCommodityRow.csBtl:
        return FpFormB2Row.k2CsBtl;
      case FpCommodityRow.vasectomy:
        return FpFormB2Row.lVasectomy;
      case FpCommodityRow.lam:
        return FpFormB2Row.mLam;
      case FpCommodityRow.naturalCycleBeads:
      case FpCommodityRow.naturalOthers:
        return FpFormB2Row.nNaturalFp;
      case FpCommodityRow.cicNorigynon:
        return FpFormB2Row.oNorigynon;
      case FpCommodityRow.jadelle:
      case FpCommodityRow.implanonNxt:
      case FpCommodityRow.sinoImplantZarin:
        return FpFormB2Row.pImplants;
      default:
        return FpFormB2Row.aCombinedOralPill;
    }
  }

  /// Normalizes marital status text into GHS Form B categories
  static String normalizeMaritalStatus(String? maritalStatus) {
    final lower = (maritalStatus ?? '').toLowerCase().trim();
    if (lower.contains('never') || lower.contains('single')) return 'never_married';
    if (lower.contains('married')) return 'married';
    if (lower.contains('cohabit') || lower.contains('consensual') || lower.contains('informal')) return 'cohabiting';
    if (lower.contains('divorce') || lower.contains('separated')) return 'divorced';
    if (lower.contains('widow')) return 'widowed';
    return 'never_married';
  }
}

/// Result of FP Classification Evaluation
class FpClassificationResult {
  final FpClassificationType type;
  final String basis;

  const FpClassificationResult({
    required this.type,
    required this.basis,
  });
}

