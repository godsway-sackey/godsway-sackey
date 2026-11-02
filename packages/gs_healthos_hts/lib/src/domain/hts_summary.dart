import 'package:meta/meta.dart';
import 'hts_models.dart';

/// One cell value in the monthly summary disaggregation matrix.
@immutable
class HtsSummaryCell {
  final String dimension; // 'age_sex', 'populations', 'testing_points', 'entry_points', 'organisations'
  final String category; // e.g. '20-24', 'FSW', 'OPD', 'Provider Initiated', 'Health Facility'
  final String sex; // 'Male', 'Female'
  final String indicator; // 'hivTests', 'clientsTested', 'testedPositive', 'previouslyPositive', 'newlyPositive', 'testedNegative', 'linkedHivCare', 'linkedPrevention'
  final int count;

  const HtsSummaryCell({
    required this.dimension,
    required this.category,
    required this.sex,
    required this.indicator,
    required this.count,
  });

  Map<String, dynamic> toJson() => {
        'dimension': dimension,
        'category': category,
        'sex': sex,
        'indicator': indicator,
        'count': count,
      };

  factory HtsSummaryCell.fromJson(Map<String, dynamic> json) => HtsSummaryCell(
        dimension: json['dimension'] as String,
        category: json['category'] as String,
        sex: json['sex'] as String,
        indicator: json['indicator'] as String,
        count: json['count'] as int? ?? 0,
      );
}

/// Category indicator totals for a single category and sex.
@immutable
class HtsCategoryMetrics {
  final String category;
  final String sex;
  final int hivTests;
  final int clientsTested;
  final int testedPositive;
  final int previouslyPositive;
  final int newlyPositive;
  final int testedNegative;
  final int linkedHivCare;
  final int linkedPrevention;

  const HtsCategoryMetrics({
    required this.category,
    required this.sex,
    required this.hivTests,
    required this.clientsTested,
    required this.testedPositive,
    required this.previouslyPositive,
    required this.newlyPositive,
    required this.testedNegative,
    required this.linkedHivCare,
    required this.linkedPrevention,
  });

  Map<String, dynamic> toJson() => {
        'category': category,
        'sex': sex,
        'hivTests': hivTests,
        'clientsTested': clientsTested,
        'testedPositive': testedPositive,
        'previouslyPositive': previouslyPositive,
        'newlyPositive': newlyPositive,
        'testedNegative': testedNegative,
        'linkedHivCare': linkedHivCare,
        'linkedPrevention': linkedPrevention,
      };

  factory HtsCategoryMetrics.empty(String category, String sex) =>
      HtsCategoryMetrics(
        category: category,
        sex: sex,
        hivTests: 0,
        clientsTested: 0,
        testedPositive: 0,
        previouslyPositive: 0,
        newlyPositive: 0,
        testedNegative: 0,
        linkedHivCare: 0,
        linkedPrevention: 0,
      );
}

/// Represents the National AIDS/STI Control Programme Monthly Returns Form (October 2025).
@immutable
class HtsMonthlyReport {
  final String facilityName;
  final String subdistrict;
  final String district;
  final String region;
  final int year;
  final int month;

  // Breakdown 1: Age Group and Sex (11 age groups x 2 sexes x 8 indicators)
  final Map<String, HtsCategoryMetrics> ageSexMetrics;

  // Breakdown 2: Populations (10 populations x 2 sexes x 8 indicators)
  final Map<String, HtsCategoryMetrics> populationMetrics;

  // Breakdown 3: Testing Points (8 points x 2 sexes x 8 indicators)
  final Map<String, HtsCategoryMetrics> testingPointMetrics;

  // Breakdown 4: Entry Points (5 entry points x 2 sexes x 8 indicators)
  final Map<String, HtsCategoryMetrics> entryPointMetrics;

  // Breakdown 5: Organisation (2 organisations x 2 sexes x 8 indicators)
  final Map<String, HtsCategoryMetrics> organisationMetrics;

  // Overall Totals
  final int totalTests;
  final int totalClientsTested;
  final int totalPositive;
  final int totalPreviouslyPositive;
  final int totalNewlyPositive;
  final int totalNegative;
  final int totalLinkedCare;
  final int totalLinkedPrevention;

  final DateTime generatedAt;

  const HtsMonthlyReport({
    required this.facilityName,
    required this.subdistrict,
    required this.district,
    required this.region,
    required this.year,
    required this.month,
    required this.ageSexMetrics,
    required this.populationMetrics,
    required this.testingPointMetrics,
    required this.entryPointMetrics,
    required this.organisationMetrics,
    required this.totalTests,
    required this.totalClientsTested,
    required this.totalPositive,
    required this.totalPreviouslyPositive,
    required this.totalNewlyPositive,
    required this.totalNegative,
    required this.totalLinkedCare,
    required this.totalLinkedPrevention,
    required this.generatedAt,
  });

  Map<String, dynamic> toJson() => {
        'facilityName': facilityName,
        'subdistrict': subdistrict,
        'district': district,
        'region': region,
        'year': year,
        'month': month,
        'ageSexMetrics':
            ageSexMetrics.map((k, v) => MapEntry(k, v.toJson())),
        'populationMetrics':
            populationMetrics.map((k, v) => MapEntry(k, v.toJson())),
        'testingPointMetrics':
            testingPointMetrics.map((k, v) => MapEntry(k, v.toJson())),
        'entryPointMetrics':
            entryPointMetrics.map((k, v) => MapEntry(k, v.toJson())),
        'organisationMetrics':
            organisationMetrics.map((k, v) => MapEntry(k, v.toJson())),
        'totalTests': totalTests,
        'totalClientsTested': totalClientsTested,
        'totalPositive': totalPositive,
        'totalPreviouslyPositive': totalPreviouslyPositive,
        'totalNewlyPositive': totalNewlyPositive,
        'totalNegative': totalNegative,
        'totalLinkedCare': totalLinkedCare,
        'totalLinkedPrevention': totalLinkedPrevention,
        'generatedAt': generatedAt.toIso8601String(),
      };
}

/// Aggregates source clinical episodes and assay attempts into the 2025 HIV Summary form.
class HtsSummaryCompiler {
  HtsSummaryCompiler._();

  static const List<String> ageGroups = [
    '0-4',
    '5-9',
    '10-14',
    '15-19',
    '20-24',
    '25-29',
    '30-34',
    '35-39',
    '40-44',
    '45-49',
    '50+',
  ];

  static const List<String> populations = [
    'Partner of Index Client',
    'Child of Index Client',
    'STI Client',
    'High Risk Client',
    'MSM',
    'FSW',
    'Prisoners',
    'PWID',
    'TB Patients',
    'Other Population',
  ];

  static const List<String> testingPoints = [
    'OPD',
    'IPD',
    'CWC',
    'FP',
    'ART',
    'LAB',
    'Community',
    'Others',
  ];

  static const List<String> entryPoints = [
    'HIV Self Testing',
    'Diagnostic Testing',
    'Client Initiated',
    'Provider Initiated',
    'Others',
  ];

  static const List<String> organisations = [
    'Health Facility',
    'Others',
  ];

  static String mapAgeToGroup(int age) {
    if (age <= 4) return '0-4';
    if (age <= 9) return '5-9';
    if (age <= 14) return '10-14';
    if (age <= 19) return '15-19';
    if (age <= 24) return '20-24';
    if (age <= 29) return '25-29';
    if (age <= 34) return '30-34';
    if (age <= 39) return '35-39';
    if (age <= 44) return '40-44';
    if (age <= 49) return '45-49';
    return '50+';
  }

  static String normaliseSex(String rawSex) {
    final s = rawSex.trim().toLowerCase();
    if (s.startsWith('m')) return 'Male';
    return 'Female';
  }

  static HtsMonthlyReport compile({
    required String facilityName,
    required String subdistrict,
    required String district,
    required String region,
    required int year,
    required int month,
    required List<HtsEpisode> episodes,
  }) {
    // Filter episodes for matching month and year
    final matchingEpisodes = episodes.where((e) {
      return e.visitDate.year == year && e.visitDate.month == month;
    }).toList();

    // Map helpers
    Map<String, HtsCategoryMetrics> compileDimension({
      required List<String> categoryList,
      required String Function(HtsEpisode e) categoryExtractor,
    }) {
      final res = <String, HtsCategoryMetrics>{};
      for (final cat in categoryList) {
        for (final sex in ['Male', 'Female']) {
          final key = '${cat}_$sex';
          final epForCat = matchingEpisodes.where((e) {
            final eSex = normaliseSex(e.registerRow.sex);
            final eCat = categoryExtractor(e);
            return eSex == sex && (eCat.contains(cat) || cat.contains(eCat));
          }).toList();

          int tests = 0;
          for (final ep in epForCat) {
            tests += ep.attempts.isNotEmpty ? ep.attempts.length : 1;
          }
          final clients = epForCat.map((e) => e.patientId).toSet().length;
          final pos = epForCat
              .where((e) =>
                  e.finalInterpretation == 'HIV_POSITIVE' ||
                  e.registerRow.finalTestResult.toLowerCase().contains('pos'))
              .length;
          final prevPos = epForCat
              .where((e) =>
                  e.registerRow.previouslyTestedPositive ||
                  e.finalInterpretation == 'KNOWN_POSITIVE_NO_RETEST')
              .length;
          final newlyPos = (pos - prevPos) >= 0 ? (pos - prevPos) : 0;
          final neg = epForCat
              .where((e) =>
                  e.finalInterpretation == 'HIV_NEGATIVE' ||
                  e.registerRow.finalTestResult.toLowerCase().contains('neg'))
              .length;
          final linkedCare =
              epForCat.where((e) => e.registerRow.linkedToHivCare).length;
          final linkedPrev =
              epForCat.where((e) => e.registerRow.linkedToPrevention).length;

          res[key] = HtsCategoryMetrics(
            category: cat,
            sex: sex,
            hivTests: tests,
            clientsTested: clients,
            testedPositive: pos,
            previouslyPositive: prevPos,
            newlyPositive: newlyPos,
            testedNegative: neg,
            linkedHivCare: linkedCare,
            linkedPrevention: linkedPrev,
          );
        }
      }
      return res;
    }

    // 1. Age and Sex
    final ageSex = compileDimension(
      categoryList: ageGroups,
      categoryExtractor: (e) {
        final ageStr = e.registerRow.dateOfBirthOrAge;
        final parsedAge = int.tryParse(ageStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 25;
        return mapAgeToGroup(parsedAge);
      },
    );

    // 2. Populations
    final populationMetrics = compileDimension(
      categoryList: populations,
      categoryExtractor: (e) => e.registerRow.clientType,
    );

    // 3. Testing Points
    final testingPointMetrics = compileDimension(
      categoryList: testingPoints,
      categoryExtractor: (e) => e.registerRow.testingPoint,
    );

    // 4. Entry Points
    final entryPointMetrics = compileDimension(
      categoryList: entryPoints,
      categoryExtractor: (e) => e.registerRow.entryPoint,
    );

    // 5. Organisation
    final organisationMetrics = compileDimension(
      categoryList: organisations,
      categoryExtractor: (e) => e.registerRow.organisation,
    );

    // Calculate total summary metrics
    int totTests = 0;
    for (final e in matchingEpisodes) {
      totTests += e.attempts.isNotEmpty ? e.attempts.length : 1;
    }
    final totClients =
        matchingEpisodes.map((e) => e.patientId).toSet().length;
    final totPos = matchingEpisodes
        .where((e) =>
            e.finalInterpretation == 'HIV_POSITIVE' ||
            e.registerRow.finalTestResult.toLowerCase().contains('pos'))
        .length;
    final totPrevPos = matchingEpisodes
        .where((e) =>
            e.registerRow.previouslyTestedPositive ||
            e.finalInterpretation == 'KNOWN_POSITIVE_NO_RETEST')
        .length;
    final totNewlyPos = (totPos - totPrevPos) >= 0 ? (totPos - totPrevPos) : 0;
    final totNeg = matchingEpisodes
        .where((e) =>
            e.finalInterpretation == 'HIV_NEGATIVE' ||
            e.registerRow.finalTestResult.toLowerCase().contains('neg'))
        .length;
    final totLinkedCare =
        matchingEpisodes.where((e) => e.registerRow.linkedToHivCare).length;
    final totLinkedPrev = matchingEpisodes
        .where((e) => e.registerRow.linkedToPrevention)
        .length;

    return HtsMonthlyReport(
      facilityName: facilityName,
      subdistrict: subdistrict,
      district: district,
      region: region,
      year: year,
      month: month,
      ageSexMetrics: ageSex,
      populationMetrics: populationMetrics,
      testingPointMetrics: testingPointMetrics,
      entryPointMetrics: entryPointMetrics,
      organisationMetrics: organisationMetrics,
      totalTests: totTests,
      totalClientsTested: totClients,
      totalPositive: totPos,
      totalPreviouslyPositive: totPrevPos,
      totalNewlyPositive: totNewlyPos,
      totalNegative: totNeg,
      totalLinkedCare: totLinkedCare,
      totalLinkedPrevention: totLinkedPrev,
      generatedAt: DateTime.now(),
    );
  }
}

