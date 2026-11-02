import '../../patients/domain/patient.dart';
import 'maternal.dart';

/// Bidirectional adapter between the authoritative Ghana MCH Record Book
/// schema (gh.mch.anc.v1 / EMR-A 8-stage ANC record book) and the operational
/// domain models ([PregnancyRecord] and [AncVisit]).
///
/// Ensures single-source-of-truth parity: saving any stage of the 8-stage
/// ANC record book atomically projects and synchronises typed clinical attributes
/// into the operational database (feeding the ANC Register, Delivery Register,
/// and DHIMS2 monthly reports) while preserving the complete, lossless
/// versioned answers in [PregnancyRecord.recordBookForms].
class AncSchemaDomainMapper {
  static const String ancFormId = 'gh.mch.anc';
  static const String ancFormVersion = '1.0.0';

  /// Parses date from ISO string (YYYY-MM-DD) or DD-MM-YYYY format.
  static DateTime? parseDate(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    final dmy = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$').firstMatch(s);
    if (dmy != null) {
      final d = int.tryParse(dmy[1]!);
      final m = int.tryParse(dmy[2]!);
      final y = int.tryParse(dmy[3]!);
      if (d != null && m != null && y != null) return DateTime(y, m, d);
    }
    return null;
  }

  /// Formats date to standard YYYY-MM-DD format.
  static String formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Calculates Expected Date of Delivery (EDD) from LMP via Naegele rule (+280 days).
  static DateTime calculateEdd(DateTime lmp) =>
      lmp.add(const Duration(days: 280));

  /// Calculates gestational age in weeks from LMP.
  static int calculateGestationalWeeks(DateTime lmp, [DateTime? asOf]) {
    final ref = asOf ?? DateTime.now();
    final diff = ref.difference(lmp).inDays;
    return diff > 0 ? (diff ~/ 7) : 0;
  }

  /// Projects schema answers into an operational [PregnancyRecord].
  ///
  /// Merges answers from [schemaData] into [base], filling obstetric history,
  /// baseline exam, investigations, preventive care, contacts, and storing
  /// the full payload in [base.recordBookForms].
  static PregnancyRecord projectPregnancyRecord({
    required PregnancyRecord base,
    required Map<String, dynamic> schemaData,
    Patient? patient,
  }) {
    // 1. Stage 1 (page_03: care_entry & mother_book_registration)
    final p03 = (schemaData['page_03'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_03'] as Map)
        : const <String, dynamic>{};
    final careEntry = (p03['care_entry'] is Map)
        ? Map<String, dynamic>.from(p03['care_entry'] as Map)
        : const <String, dynamic>{};
    final reg = (p03['mother_book_registration'] is Map)
        ? Map<String, dynamic>.from(p03['mother_book_registration'] as Map)
        : const <String, dynamic>{};

    final isReferred = careEntry['is_transferred_in']
            ?.toString()
            .toLowerCase()
            .contains('yes') ==
        true;
    final referringFacility =
        careEntry['source_facility_name']?.toString() ?? base.referringFacility;
    final prevVisitCount =
        int.tryParse(careEntry['prior_anc_visit_count']?.toString() ?? '') ??
            base.previousFacilityVisitCount;
    final referralRemarks =
        careEntry['transfer_notes']?.toString() ?? base.referralRemarks;

    final spouseName = reg['spouse_name']?.toString() ?? base.spouseName;
    final spousePhone =
        reg['spouse_telephone']?.toString() ?? base.spousePhone;
    final emergencyContactName =
        reg['contact_person_name']?.toString() ?? base.emergencyContactName;
    final emergencyContactPhone =
        reg['emergency_phone']?.toString() ?? base.emergencyContactPhone;
    final emergencyTransportPlan = reg['emergency_transport_phone']?.toString() ??
        base.emergencyTransportPlan;

    // 2. Stage 2 (page_04: obstetric_history)
    final p04 = (schemaData['page_04'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_04'] as Map)
        : const <String, dynamic>{};
    final obs = (p04['obstetric_history'] is Map)
        ? Map<String, dynamic>.from(p04['obstetric_history'] as Map)
        : const <String, dynamic>{};

    final gravida =
        int.tryParse(obs['number_pregnancies']?.toString() ?? '') ??
            base.gravida;
    final parity =
        int.tryParse(obs['number_births']?.toString() ?? '') ?? base.parity;
    final spontAbortions =
        int.tryParse(obs['number_abortions_spontaneous']?.toString() ?? '') ??
            base.spontaneousAbortions;
    final indAbortions =
        int.tryParse(obs['number_abortions_induced']?.toString() ?? '') ??
            base.inducedAbortions;
    final totalAbortions =
        (spontAbortions ?? 0) + (indAbortions ?? 0);

    // Past pregnancies table
    final pastPregEntries = <PastPregnancyEntry>[];
    if (obs['previous_pregnancies'] is List) {
      for (final rowRaw in (obs['previous_pregnancies'] as List)) {
        if (rowRaw is! Map) continue;
        final row = Map<String, dynamic>.from(rowRaw);
        pastPregEntries.add(
          PastPregnancyEntry(
            year: row['delivery_or_loss_date']?.toString(),
            gestationalAge: row['gestational_age_at_birth']?.toString(),
            ancReceived: row['place_birth']?.toString(),
            deliveryPlace: row['place_birth']?.toString(),
            deliveryType: row['mode_delivery']?.toString(),
            outcome: row['delivery_outcome']?.toString(),
            birthWeightKg:
                double.tryParse(row['child_birth_weight']?.toString() ?? ''),
            babySex: row['child_sex']?.toString(),
            babyCondition: row['child_present_health']?.toString(),
            puerperiumComplications:
                row['labour_postpartum_complications']?.toString() ??
                    row['miscarriage_type']?.toString(),
          ),
        );
      }
    }

    // Risk factors
    final riskList = <String>[];
    if (obs['major_risk_factors'] is List) {
      riskList.addAll(
        (obs['major_risk_factors'] as List).map((e) => e.toString()),
      );
    } else if (obs['major_risk_factors'] is String) {
      riskList.add(obs['major_risk_factors'].toString());
    }
    final otherRisk = obs['major_risk_factors_other']?.toString();
    final isHighRisk =
        riskList.isNotEmpty || (otherRisk != null && otherRisk.trim().isNotEmpty);
    final highRiskNotes = [
      if (riskList.isNotEmpty) riskList.join(', '),
      if (otherRisk != null && otherRisk.trim().isNotEmpty) 'Other: $otherRisk',
    ].join('; ');

    // 3. Stage 3 (page_05: infant_feeding, medical_surgical, family, physical exam)
    final p05 = (schemaData['page_05'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_05'] as Map)
        : const <String, dynamic>{};
    final feeding = (p05['infant_feeding'] is Map)
        ? Map<String, dynamic>.from(p05['infant_feeding'] as Map)
        : const <String, dynamic>{};
    final medSurg = (p05['medical_surgical_history'] is Map)
        ? Map<String, dynamic>.from(p05['medical_surgical_history'] as Map)
        : const <String, dynamic>{};
    final family = (p05['family_history'] is Map)
        ? Map<String, dynamic>.from(p05['family_history'] as Map)
        : const <String, dynamic>{};
    final exam = (p05['first_visit_physical_exam'] is Map)
        ? Map<String, dynamic>.from(p05['first_visit_physical_exam'] as Map)
        : const <String, dynamic>{};

    final lastChildBfMonths = int.tryParse(
            feeding['duration_breastfeeding']?.toString() ??
                feeding['breastfed_if_yes_how_long']?.toString() ??
                '') ??
        base.lastChildBreastfeedingMonths;
    final lastChildExclMonths = feeding['exclusively_breastfed_last_child']
                ?.toString()
                .toLowerCase()
                .contains('yes') ==
            true
        ? (base.lastChildExclusiveMonths ?? 6)
        : base.lastChildExclusiveMonths;

    final positiveMeds = medSurg.entries
        .where((e) =>
            e.value != null &&
            e.value.toString().isNotEmpty &&
            e.value.toString().toLowerCase() != 'no' &&
            e.value.toString().toLowerCase() != 'nil' &&
            e.value.toString().toLowerCase() != 'none')
        .map((e) => '${e.key}: ${e.value}')
        .toList();
    final medicalHistory = positiveMeds.isNotEmpty
        ? positiveMeds.join(', ')
        : base.medicalHistory;

    final positiveFamily = family.entries
        .where((e) =>
            e.value != null &&
            e.value.toString().isNotEmpty &&
            e.value.toString().toLowerCase() != 'no' &&
            e.value.toString().toLowerCase() != 'nil' &&
            e.value.toString().toLowerCase() != 'none')
        .map((e) => '${e.key}: ${e.value}')
        .toList();
    final familyHistory = positiveFamily.isNotEmpty
        ? positiveFamily.join(', ')
        : base.familyHistory;

    final baselineGenCond =
        exam['general_condition']?.toString() ?? base.baselineGeneralCondition;
    final baselineBreasts =
        exam['breasts']?.toString() ?? base.baselineBreasts;
    final baselineHeart = exam['heart']?.toString();
    final baselineLung = exam['lung']?.toString();
    final baselineCvsResp = (baselineHeart != null || baselineLung != null)
        ? 'Heart: ${baselineHeart ?? "Normal"}; Lung: ${baselineLung ?? "Normal"}'
        : base.baselineCvsResp;
    final baselineAbdomen =
        exam['abdomen']?.toString() ?? base.baselineAbdomen;
    final baselineOedema =
        exam['exam_other']?.toString() ?? base.baselinePedalOedema;

    // 4. Stage 4 (page_06: current_pregnancy, investigations, ultrasound_results)
    final p06 = (schemaData['page_06'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_06'] as Map)
        : const <String, dynamic>{};
    final currPreg = (p06['current_pregnancy'] is Map)
        ? Map<String, dynamic>.from(p06['current_pregnancy'] as Map)
        : const <String, dynamic>{};
    final inv = (p06['investigations'] is Map)
        ? Map<String, dynamic>.from(p06['investigations'] as Map)
        : const <String, dynamic>{};
    final usResults = (p06['ultrasound_results'] is Map)
        ? Map<String, dynamic>.from(p06['ultrasound_results'] as Map)
        : const <String, dynamic>{};

    final rawLmp = currPreg['lmp_first_day']?.toString();
    final rawEdd = currPreg['edd']?.toString();
    final eddBasis = currPreg['edd_basis']?.toString() ?? base.datingMethod;

    final parsedLmp = parseDate(rawLmp) ?? parseDate(base.lmpDate);
    final lmpStr = parsedLmp != null ? formatDate(parsedLmp) : base.lmpDate;

    final parsedEdd = parseDate(rawEdd) ??
        (parsedLmp != null ? calculateEdd(parsedLmp) : parseDate(base.eddDate));
    final eddStr = parsedEdd != null ? formatDate(parsedEdd) : base.eddDate;

    final gestWeeks = parsedLmp != null
        ? calculateGestationalWeeks(parsedLmp).toString()
        : base.gestationWeeks;

    final heightCm = double.tryParse(currPreg['height']?.toString() ?? '') ??
        base.heightCm;
    final weightKg =
        double.tryParse(currPreg['weight_at_anc1']?.toString() ?? '') ??
            base.bookingWeightKg;
    final bmi = double.tryParse(currPreg['bmi_anc1']?.toString() ?? '') ??
        (heightCm != null && heightCm > 0 && weightKg != null
            ? double.parse(
                (weightKg / ((heightCm / 100) * (heightCm / 100)))
                    .toStringAsFixed(1))
            : base.bookingBmi);
    final priorContraception =
        currPreg['contraception_before_pregnancy']?.toString() ??
            base.priorContraceptionMethod;

    // Parse investigations table
    double? bookingHb = base.bookingHb;
    String? bloodGroup = base.bloodGroup;
    String? rhFactor = base.rhFactor;
    String? sickling = base.sickling;
    String? syphilisBooking = base.syphilisBooking;
    String? hivBooking = base.hivBooking;
    String? hivRetest = base.hivRetest;
    String? hbsAg = base.hbsAg;
    String? bookingUrineProtein = base.bookingUrineProtein;
    String? bookingUrineSugar = base.bookingUrineSugar;
    String? malariaBf = base.malariaBf;
    String? bookingStoolRe = base.bookingStoolRe;

    if (inv['investigation_results'] is List) {
      for (final testRowRaw in (inv['investigation_results'] as List)) {
        if (testRowRaw is! Map) continue;
        final row = Map<String, dynamic>.from(testRowRaw);
        final testName = row['test']?.toString().toLowerCase() ?? '';
        final result = row['result']?.toString();
        if (result == null || result.trim().isEmpty) continue;

        if (testName.contains('hbsag') || testName.contains('hepatitis')) {
          hbsAg = result;
        } else if (testName.contains('haemoglobin') ||
            testName.contains('hb*') ||
            testName.startsWith('hb') ||
            testName.contains(' hb')) {
          if (testName.contains('booking') ||
              testName.contains('first') ||
              testName.contains('1st') ||
              (!testName.contains('28') && !testName.contains('36') && !testName.contains('repeat'))) {
            bookingHb = double.tryParse(result) ?? bookingHb;
          }
        } else if (testName.contains('blood group')) {
          bloodGroup = result;
        } else if (testName.contains('rh') || testName.contains('rhesus')) {
          rhFactor = result;
        } else if (testName.contains('sickling')) {
          sickling = result;
        } else if (testName.contains('syphilis') || testName.contains('vdrl')) {
          syphilisBooking = result;
        } else if (testName.contains('hiv')) {
          if (testName.contains('retest') || testName.contains('34')) {
            hivRetest = result;
          } else {
            hivBooking = result;
          }
        } else if (testName.contains('urine protein') || testName.contains('protein')) {
          bookingUrineProtein = result;
        } else if (testName.contains('urine sugar') || testName.contains('glucose') || testName.contains('sugar')) {
          bookingUrineSugar = result;
        } else if (testName.contains('malaria') || testName.contains('bf')) {
          malariaBf = result;
        } else if (testName.contains('stool')) {
          bookingStoolRe = result;
        }
      }
    }

    // Scans
    String? scanBefore20w = base.scanBefore20w;
    String? scanAfter32w = base.scanAfter32w;
    String? scanOther = base.scanOther;
    if (usResults['ultrasound_scans'] is List) {
      for (final scanRaw in (usResults['ultrasound_scans'] as List)) {
        if (scanRaw is! Map) continue;
        final scan = Map<String, dynamic>.from(scanRaw);
        final scanName = scan['scan']?.toString().toLowerCase() ?? '';
        final summary = '${scan['date'] ?? ""}: ${scan['abnormality'] ?? scan['presentation'] ?? "Normal"}';
        if (scanName.contains('before 20') || scanName.contains('<20')) {
          scanBefore20w = summary;
        } else if (scanName.contains('after 32') || scanName.contains('>32')) {
          scanAfter32w = summary;
        } else if (scanOther == null) {
          scanOther = summary;
        }
      }
    }

    // 5. Stage 6 (page_08: tetanus_diphtheria, malaria_prevention, iptp, deworming)
    final p08 = (schemaData['page_08'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_08'] as Map)
        : const <String, dynamic>{};
    final tdSec = (p08['tetanus_diphtheria'] is Map)
        ? Map<String, dynamic>.from(p08['tetanus_diphtheria'] as Map)
        : const <String, dynamic>{};
    final malSec = (p08['malaria_prevention'] is Map)
        ? Map<String, dynamic>.from(p08['malaria_prevention'] as Map)
        : const <String, dynamic>{};
    final iptpSec = (p08['iptp'] is Map)
        ? Map<String, dynamic>.from(p08['iptp'] as Map)
        : const <String, dynamic>{};
    final dewormSec = (p08['deworming'] is Map)
        ? Map<String, dynamic>.from(p08['deworming'] as Map)
        : const <String, dynamic>{};

    final tdDoses = Map<String, String>.from(base.tdDoses ?? const {});
    if (tdSec['tetanus_diphtheria_doses'] is List) {
      for (final doseRaw in (tdSec['tetanus_diphtheria_doses'] as List)) {
        if (doseRaw is! Map) continue;
        final d = Map<String, dynamic>.from(doseRaw);
        final doseKey = d['dose']?.toString();
        final dateGiven = d['date_given']?.toString();
        if (doseKey != null && dateGiven != null && dateGiven.trim().isNotEmpty) {
          tdDoses[doseKey] = dateGiven;
        }
      }
    }

    final llinIssuedDate =
        malSec['llin_date_supplied']?.toString() ?? base.llinIssuedDate;
    final g6pdResult = malSec['g6pd_status']?.toString();
    final g6pdRecord = g6pdResult != null && g6pdResult.trim().isNotEmpty
        ? G6pdInvestigation(
            status: 'COMPLETED',
            result: g6pdResult,
            testDate: formatDate(DateTime.now()),
          )
        : base.g6pd;

    final iptpDoses = Map<String, String>.from(base.iptpDoses ?? const {});
    if (iptpSec['iptp_doses'] is List) {
      for (final doseRaw in (iptpSec['iptp_doses'] as List)) {
        if (doseRaw is! Map) continue;
        final d = Map<String, dynamic>.from(doseRaw);
        final doseKey = d['dose']?.toString();
        final dateGiven = d['date_given']?.toString();
        if (doseKey != null && dateGiven != null && dateGiven.trim().isNotEmpty) {
          iptpDoses[doseKey] = dateGiven;
        }
      }
    }

    final dewormingDate =
        dewormSec['deworming_date']?.toString() ?? base.dewormingDate;

    // 6. Stage 7 (page_09: topics_client_counselling)
    final p09 = (schemaData['page_09'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_09'] as Map)
        : const <String, dynamic>{};
    final counselSec = (p09['topics_client_counselling'] is Map)
        ? Map<String, dynamic>.from(p09['topics_client_counselling'] as Map)
        : const <String, dynamic>{};
    final counsellingTopics =
        Map<String, String>.from(base.counsellingTopics ?? const {});
    if (counselSec['counselling_topic_dates'] is List) {
      for (final cRaw in (counselSec['counselling_topic_dates'] as List)) {
        if (cRaw is! Map) continue;
        final c = Map<String, dynamic>.from(cRaw);
        final topic = c['topic']?.toString() ?? c['other_topic']?.toString();
        final dateGiven = c['counselling_date']?.toString();
        if (topic != null && dateGiven != null && dateGiven.trim().isNotEmpty) {
          counsellingTopics[topic] = dateGiven;
        }
      }
    }

    // 7. Store the full raw payload in recordBookForms
    final forms = Map<String, dynamic>.from(base.recordBookForms);
    forms[ancFormId] = {
      'version': ancFormVersion,
      'savedAt': DateTime.now().toIso8601String(),
      'data': schemaData,
    };

    return base.copyWith(
      lmpDate: lmpStr,
      eddDate: eddStr,
      gestationWeeks: gestWeeks,
      gravida: gravida,
      parity: parity,
      abortions: totalAbortions,
      spontaneousAbortions: spontAbortions,
      inducedAbortions: indAbortions,
      datingMethod: eddBasis,
      isReferred: isReferred,
      referringFacility: referringFacility,
      previousFacilityVisitCount: prevVisitCount,
      referralRemarks: referralRemarks,
      spouseName: spouseName,
      spousePhone: spousePhone,
      emergencyContactName: emergencyContactName,
      emergencyContactPhone: emergencyContactPhone,
      emergencyTransportPlan: emergencyTransportPlan,
      pastPregnancies: pastPregEntries.isNotEmpty
          ? pastPregEntries
          : base.pastPregnancies,
      riskFactorsList:
          riskList.isNotEmpty ? riskList : base.riskFactorsList,
      isHighRisk: isHighRisk || base.isHighRisk,
      highRiskFactors: highRiskNotes.isNotEmpty
          ? highRiskNotes
          : base.highRiskFactors,
      lastChildBreastfeedingMonths: lastChildBfMonths,
      lastChildExclusiveMonths: lastChildExclMonths,
      medicalHistory: medicalHistory,
      familyHistory: familyHistory,
      baselineGeneralCondition: baselineGenCond,
      baselineBreasts: baselineBreasts,
      baselineCvsResp: baselineCvsResp,
      baselineAbdomen: baselineAbdomen,
      baselinePedalOedema: baselineOedema,
      heightCm: heightCm,
      bookingWeightKg: weightKg,
      bookingBmi: bmi,
      priorContraceptionMethod: priorContraception,
      bookingHb: bookingHb,
      bloodGroup: bloodGroup,
      rhFactor: rhFactor,
      sickling: sickling,
      syphilisBooking: syphilisBooking,
      hivBooking: hivBooking,
      hivRetest: hivRetest,
      hbsAg: hbsAg,
      bookingUrineProtein: bookingUrineProtein,
      bookingUrineSugar: bookingUrineSugar,
      malariaBf: malariaBf,
      bookingStoolRe: bookingStoolRe,
      scanBefore20w: scanBefore20w,
      scanAfter32w: scanAfter32w,
      scanOther: scanOther,
      tdDoses: tdDoses,
      llinIssuedDate: llinIssuedDate,
      g6pd: g6pdRecord,
      iptpDoses: iptpDoses,
      dewormingDate: dewormingDate,
      counsellingTopics: counsellingTopics,
      recordBookForms: forms,
    );
  }

  /// Projects visits recorded in Stage 5 (page_07: antenatal_records) into
  /// operational [AncVisit] records for maternal register and DHIMS2 parity.
  static List<AncVisit> projectAncVisits({
    required PregnancyRecord pregnancy,
    required Map<String, dynamic> schemaData,
    required String workerId,
    List<AncVisit> existingVisits = const [],
  }) {
    final p07 = (schemaData['page_07'] is Map)
        ? Map<String, dynamic>.from(schemaData['page_07'] as Map)
        : const <String, dynamic>{};
    final ancSec = (p07['antenatal_records'] is Map)
        ? Map<String, dynamic>.from(p07['antenatal_records'] as Map)
        : const <String, dynamic>{};
    final rawVisits = ancSec['antenatal_visits'];
    if (rawVisits is! List || rawVisits.isEmpty) return existingVisits;

    final result = <AncVisit>[];
    final priorVisits = pregnancy.previousFacilityVisitCount ?? 0;

    for (var i = 0; i < rawVisits.length; i++) {
      final v = rawVisits[i];
      if (v is! Map) continue;
      final row = Map<String, dynamic>.from(v);

      final dateStr = row['date']?.toString();
      final parsedDate = parseDate(dateStr) ?? DateTime.now();

      final bpStr = row['bp']?.toString() ?? '';
      int? systolic;
      int? diastolic;
      final bpMatch = RegExp(r'^(\d{2,3})[\s/]+(\d{2,3})$').firstMatch(bpStr.trim());
      if (bpMatch != null) {
        systolic = int.tryParse(bpMatch[1]!);
        diastolic = int.tryParse(bpMatch[2]!);
      }

      final weightKg = double.tryParse(row['weight']?.toString() ?? '');
      final gestWeeks = int.tryParse(row['gest_age_weeks']?.toString() ?? '') ??
          calculateGestationalWeeks(parseDate(pregnancy.lmpDate) ?? DateTime.now(), parsedDate);
      final fundalHeight = double.tryParse(row['fundal_height']?.toString() ?? '');
      final ifaDays = int.tryParse(row['ifa_days_supplied']?.toString() ?? '');
      final fhr = row['fetal_heart_rate']?.toString();
      final presentation = row['presentation']?.toString();
      final descent = row['descent']?.toString();
      final complaints = row['complaints_remarks']?.toString();
      final attestation = row['name_signature']?.toString();
      final nextVisit = row['next_visit_date']?.toString();

      final overallVisitNum = priorVisits + (i + 1);

      // Check if this visit matches an existing visit
      final existing = existingVisits.firstWhere(
        (ev) => ev.visitNumber == overallVisitNum,
        orElse: () => AncVisit(
          id: 'anc-${pregnancy.id}-$overallVisitNum',
          patientId: pregnancy.patientId,
          pregnancyId: pregnancy.id,
          visitNumber: overallVisitNum,
          localVisitNumber: i + 1,
          visitDate: parsedDate,
          workerId: workerId,
          gestationalAgeWeeks: gestWeeks > 0 ? gestWeeks : 1,
        ),
      );

      result.add(
        AncVisit(
          id: existing.id,
          patientId: pregnancy.patientId,
          pregnancyId: pregnancy.id,
          encounterId: existing.encounterId ?? 'enc-anc-${pregnancy.id}-$overallVisitNum',
          visitNumber: overallVisitNum,
          localVisitNumber: i + 1,
          visitDate: parsedDate,
          workerId: workerId,
          gestationalAgeWeeks: gestWeeks > 0 ? gestWeeks : existing.gestationalAgeWeeks,
          weightKg: weightKg ?? existing.weightKg,
          systolic: systolic ?? existing.systolic,
          diastolic: diastolic ?? existing.diastolic,
          fundalHeightCm: fundalHeight ?? existing.fundalHeightCm,
          fetalHeartRateBpm: fhr ?? existing.fetalHeartRateBpm,
          fetalPresentation: presentation ?? existing.fetalPresentation,
          fetalDescent: descent ?? existing.fetalDescent,
          ironFolateGiven: (ifaDays != null && ifaDays > 0) || existing.ironFolateGiven,
          daysSupplied: ifaDays ?? existing.daysSupplied,
          ironSupplied: (ifaDays != null && ifaDays > 0) ? 'YES' : existing.ironSupplied,
          folicAcidSupplied: (ifaDays != null && ifaDays > 0) ? 'YES' : existing.folicAcidSupplied,
          urineProtein: row['urine_protein']?.toString() ?? existing.urineProtein,
          urineSugar: row['urine_sugar']?.toString() ?? existing.urineSugar,
          notes: complaints ?? existing.notes,
          providerAttestation: attestation ?? existing.providerAttestation,
          nextVisitDate: nextVisit ?? existing.nextVisitDate,
          isHighRisk: pregnancy.isHighRisk,
          riskReason: pregnancy.highRiskFactors,
          tetanusDose: existing.tetanusDose,
          tetanusDate: existing.tetanusDate,
          iptpDose: existing.iptpDose,
          iptpDate: existing.iptpDate,
          llinGiven: existing.llinGiven,
        ),
      );
    }

    return result;
  }

  /// Hydrates flattened schema key-value pairs (e.g. `page_04.obstetric_history.number_pregnancies`)
  /// for all 8 stages from both existing `recordBookForms` and operational records.
  static Map<String, dynamic> populateSchemaValues({
    required PregnancyRecord pregnancy,
    List<AncVisit> visits = const [],
    Patient? patient,
  }) {
    final values = <String, dynamic>{};

    // 1. If recordBookForms already has stored data, restore first
    final stored = pregnancy.recordBookForms[ancFormId];
    if (stored is Map && stored['data'] is Map) {
      final data = Map<String, dynamic>.from(stored['data'] as Map);
      for (final pEntry in data.entries) {
        if (pEntry.value is! Map) continue;
        for (final sEntry in (pEntry.value as Map).entries) {
          if (sEntry.value is! Map) continue;
          for (final fEntry in (sEntry.value as Map).entries) {
            final key = '${pEntry.key}.${sEntry.key}.${fEntry.key}';
            if (fEntry.value is List) {
              final list = fEntry.value as List;
              if (list.isNotEmpty && list.first is! Map) {
                values[key] = List<String>.from(list.map((e) => e.toString()));
                continue;
              }
              for (var row = 0; row < list.length; row++) {
                if (list[row] is! Map) continue;
                for (final cell in (list[row] as Map).entries) {
                  values['$key.$row.${cell.key}'] = cell.value;
                }
              }
            } else {
              values[key] = fEntry.value;
            }
          }
        }
      }
    }

    // 2. Stage 1 (page_03: Family Identification)
    if (pregnancy.isReferred) {
      values.putIfAbsent(
        'page_03.care_entry.is_transferred_in',
        () => 'Yes — transferred/referred from another facility',
      );
    }
    if (pregnancy.referringFacility != null) {
      values.putIfAbsent(
        'page_03.care_entry.source_facility_name',
        () => pregnancy.referringFacility,
      );
    }
    if (pregnancy.previousFacilityVisitCount != null) {
      values.putIfAbsent(
        'page_03.care_entry.prior_anc_visit_count',
        () => pregnancy.previousFacilityVisitCount,
      );
    }
    if (pregnancy.referralRemarks != null) {
      values.putIfAbsent(
        'page_03.care_entry.transfer_notes',
        () => pregnancy.referralRemarks,
      );
    }
    final nokRel = patient?.nextOfKinRelationship?.toLowerCase().trim() ?? '';
    final isSpouseNok = nokRel.contains('spouse') ||
        nokRel.contains('husband') ||
        nokRel.contains('partner') ||
        nokRel.contains('wife');

    final effectiveSpouseName = pregnancy.spouseName ??
        (isSpouseNok ? patient?.nextOfKinName : null);
    final effectiveSpousePhone = pregnancy.spousePhone ??
        (isSpouseNok ? patient?.nextOfKinPhone : null);

    if (effectiveSpouseName != null && effectiveSpouseName.trim().isNotEmpty) {
      values.putIfAbsent(
        'page_03.mother_book_registration.spouse_name',
        () => effectiveSpouseName,
      );
    }
    if (effectiveSpousePhone != null && effectiveSpousePhone.trim().isNotEmpty) {
      values.putIfAbsent(
        'page_03.mother_book_registration.spouse_telephone',
        () => effectiveSpousePhone,
      );
    }

    final effectiveEmergName =
        pregnancy.emergencyContactName ?? patient?.nextOfKinName;
    final effectiveEmergPhone =
        pregnancy.emergencyContactPhone ?? patient?.nextOfKinPhone;

    if (effectiveEmergName != null && effectiveEmergName.trim().isNotEmpty) {
      values.putIfAbsent(
        'page_03.mother_book_registration.contact_person_name',
        () => effectiveEmergName,
      );
    }
    if (effectiveEmergPhone != null && effectiveEmergPhone.trim().isNotEmpty) {
      values.putIfAbsent(
        'page_03.mother_book_registration.emergency_phone',
        () => effectiveEmergPhone,
      );
    }
    if (pregnancy.emergencyTransportPlan != null) {
      values.putIfAbsent(
        'page_03.mother_book_registration.emergency_transport_phone',
        () => pregnancy.emergencyTransportPlan,
      );
    }

    // 3. Stage 2 (page_04: Obstetric History)
    values.putIfAbsent(
      'page_04.obstetric_history.number_pregnancies',
      () => pregnancy.gravida,
    );
    values.putIfAbsent(
      'page_04.obstetric_history.number_births',
      () => pregnancy.parity,
    );
    values.putIfAbsent(
      'page_04.obstetric_history.number_abortions_spontaneous',
      () => pregnancy.spontaneousAbortions ?? 0,
    );
    values.putIfAbsent(
      'page_04.obstetric_history.number_abortions_induced',
      () => pregnancy.inducedAbortions ?? 0,
    );

    // Prepopulate past pregnancies if not already stored
    final pastPregKey = 'page_04.obstetric_history.previous_pregnancies';
    if (!values.containsKey('$pastPregKey.0.delivery_or_loss_date') &&
        pregnancy.pastPregnancies.isNotEmpty) {
      for (var i = 0; i < pregnancy.pastPregnancies.length; i++) {
        final p = pregnancy.pastPregnancies[i];
        if (p.year != null) values['$pastPregKey.$i.delivery_or_loss_date'] = p.year;
        if (p.deliveryPlace != null) values['$pastPregKey.$i.place_birth'] = p.deliveryPlace;
        if (p.deliveryType != null) values['$pastPregKey.$i.mode_delivery'] = p.deliveryType;
        if (p.outcome != null) values['$pastPregKey.$i.delivery_outcome'] = p.outcome;
        if (p.gestationalAge != null) values['$pastPregKey.$i.gestational_age_at_birth'] = p.gestationalAge;
        if (p.babySex != null) values['$pastPregKey.$i.child_sex'] = p.babySex;
        if (p.birthWeightKg != null) values['$pastPregKey.$i.child_birth_weight'] = p.birthWeightKg;
        if (p.babyCondition != null) values['$pastPregKey.$i.child_present_health'] = p.babyCondition;
      }
    }
    if (pregnancy.riskFactorsList.isNotEmpty) {
      values.putIfAbsent(
        'page_04.obstetric_history.major_risk_factors',
        () => List<String>.from(pregnancy.riskFactorsList),
      );
    }
    if (pregnancy.highRiskFactors != null) {
      values.putIfAbsent(
        'page_04.obstetric_history.major_risk_factors_other',
        () => pregnancy.highRiskFactors,
      );
    }

    // 4. Stage 3 (page_05: Health History & Exam)
    if (pregnancy.lastChildBreastfeedingMonths != null) {
      values.putIfAbsent(
        'page_05.infant_feeding.duration_breastfeeding',
        () => pregnancy.lastChildBreastfeedingMonths.toString(),
      );
    }
    if (pregnancy.baselineGeneralCondition != null) {
      values.putIfAbsent(
        'page_05.first_visit_physical_exam.general_condition',
        () => pregnancy.baselineGeneralCondition,
      );
    }
    if (pregnancy.baselineBreasts != null) {
      values.putIfAbsent(
        'page_05.first_visit_physical_exam.breasts',
        () => pregnancy.baselineBreasts,
      );
    }
    if (pregnancy.baselineAbdomen != null) {
      values.putIfAbsent(
        'page_05.first_visit_physical_exam.abdomen',
        () => pregnancy.baselineAbdomen,
      );
    }
    if (pregnancy.baselinePedalOedema != null) {
      values.putIfAbsent(
        'page_05.first_visit_physical_exam.exam_other',
        () => pregnancy.baselinePedalOedema,
      );
    }

    // 5. Stage 4 (page_06: Current Pregnancy & Investigations)
    values.putIfAbsent(
      'page_06.current_pregnancy.lmp_first_day',
      () => pregnancy.lmpDate,
    );
    values.putIfAbsent(
      'page_06.current_pregnancy.edd',
      () => pregnancy.eddDate,
    );
    values.putIfAbsent(
      'page_06.current_pregnancy.edd_basis',
      () => pregnancy.datingMethod,
    );
    if (pregnancy.heightCm != null) {
      values.putIfAbsent(
        'page_06.current_pregnancy.height',
        () => pregnancy.heightCm,
      );
    }
    if (pregnancy.bookingWeightKg != null) {
      values.putIfAbsent(
        'page_06.current_pregnancy.weight_at_anc1',
        () => pregnancy.bookingWeightKg,
      );
    }
    if (pregnancy.bookingBmi != null) {
      values.putIfAbsent(
        'page_06.current_pregnancy.bmi_anc1',
        () => pregnancy.bookingBmi,
      );
    }
    if (pregnancy.priorContraceptionMethod != null) {
      values.putIfAbsent(
        'page_06.current_pregnancy.contraception_before_pregnancy',
        () => pregnancy.priorContraceptionMethod,
      );
    }

    // Prepopulate investigations if not already stored
    final invKey = 'page_06.investigations.investigation_results';
    final testConfigs = <(String, String?)>[
      ('Haemoglobin (Booking)', pregnancy.bookingHb?.toString()),
      ('Blood group', pregnancy.bloodGroup),
      ('Rhesus factor', pregnancy.rhFactor),
      ('Sickling test', pregnancy.sickling),
      ('Syphilis (VDRL / RDT)', pregnancy.syphilisBooking),
      ('HIV (Booking)', pregnancy.hivBooking),
      ('HIV (Retest at 34w)', pregnancy.hivRetest),
      ('Hepatitis B (HBsAg)', pregnancy.hbsAg),
      ('Urine protein', pregnancy.bookingUrineProtein),
      ('Urine glucose', pregnancy.bookingUrineSugar),
      ('BF for Malaria', pregnancy.malariaBf),
      ('Stool R/E', pregnancy.bookingStoolRe),
    ];
    if (!values.containsKey('$invKey.0.test')) {
      for (var i = 0; i < testConfigs.length; i++) {
        final cfg = testConfigs[i];
        values['$invKey.$i.test'] = cfg.$1;
        if (cfg.$2 != null) {
          values['$invKey.$i.result'] = cfg.$2;
          values['$invKey.$i.date'] = formatDate(pregnancy.registeredDate);
        }
      }
    }

    // 6. Stage 5 (page_07: Antenatal Records)
    final ancVisitsKey = 'page_07.antenatal_records.antenatal_visits';
    if (!values.containsKey('$ancVisitsKey.0.date') && visits.isNotEmpty) {
      for (var i = 0; i < visits.length; i++) {
        final v = visits[i];
        values['$ancVisitsKey.$i.date'] = formatDate(v.visitDate);
        if (v.weightKg != null) values['$ancVisitsKey.$i.weight'] = v.weightKg;
        if (v.systolic != null && v.diastolic != null) {
          values['$ancVisitsKey.$i.bp'] = '${v.systolic}/${v.diastolic}';
        }
        values['$ancVisitsKey.$i.gest_age_weeks'] = v.gestationalAgeWeeks;
        if (v.fundalHeightCm != null) values['$ancVisitsKey.$i.fundal_height'] = v.fundalHeightCm;
        if (v.fetalPresentation != null) values['$ancVisitsKey.$i.presentation'] = v.fetalPresentation;
        if (v.fetalDescent != null) values['$ancVisitsKey.$i.descent'] = v.fetalDescent;
        if (v.fetalHeartRateBpm != null) values['$ancVisitsKey.$i.fetal_heart_rate'] = v.fetalHeartRateBpm;
        if (v.daysSupplied != null) values['$ancVisitsKey.$i.ifa_days_supplied'] = v.daysSupplied;
        if (v.urineProtein != null) values['$ancVisitsKey.$i.urine_protein'] = v.urineProtein;
        if (v.urineSugar != null) values['$ancVisitsKey.$i.urine_sugar'] = v.urineSugar;
        if (v.notes != null) values['$ancVisitsKey.$i.complaints_remarks'] = v.notes;
        if (v.providerAttestation != null) values['$ancVisitsKey.$i.name_signature'] = v.providerAttestation;
        if (v.nextVisitDate != null) values['$ancVisitsKey.$i.next_visit_date'] = v.nextVisitDate;
      }
    }

    // 7. Stage 6 (page_08: Td, IPTp, Malaria, Deworming)
    final tdKey = 'page_08.tetanus_diphtheria.tetanus_diphtheria_doses';
    final tdDosesList = const ['TT1', 'TT2', 'TT3', 'TT4', 'TT5'];
    if (!values.containsKey('$tdKey.0.dose')) {
      for (var i = 0; i < tdDosesList.length; i++) {
        final dName = tdDosesList[i];
        values['$tdKey.$i.dose'] = dName;
        final dateGiven = pregnancy.tdDoses?[dName];
        if (dateGiven != null) values['$tdKey.$i.date_given'] = dateGiven;
      }
    }
    if (pregnancy.llinIssuedDate != null) {
      values.putIfAbsent(
        'page_08.malaria_prevention.llin_date_supplied',
        () => pregnancy.llinIssuedDate,
      );
    }
    if (pregnancy.g6pd?.result != null) {
      values.putIfAbsent(
        'page_08.malaria_prevention.g6pd_status',
        () => pregnancy.g6pd!.result,
      );
    }
    final iptpKey = 'page_08.iptp.iptp_doses';
    final iptpList = const ['IPTp 1', 'IPTp 2', 'IPTp 3', 'IPTp 4', 'IPTp 5'];
    if (!values.containsKey('$iptpKey.0.dose')) {
      for (var i = 0; i < iptpList.length; i++) {
        final dName = iptpList[i];
        values['$iptpKey.$i.dose'] = dName;
        final dateGiven = pregnancy.iptpDoses?[dName];
        if (dateGiven != null) values['$iptpKey.$i.date_given'] = dateGiven;
      }
    }
    if (pregnancy.dewormingDate != null) {
      values.putIfAbsent(
        'page_08.deworming.deworming_date',
        () => pregnancy.dewormingDate,
      );
    }

    return values;
  }
}
