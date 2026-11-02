import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/health_promotion_models.dart';

/// Service providing access to GHS Health Promotion topics catalogue and discrepancy rules
class HealthPromotionSourceCatalog {
  static final List<HealthPromotionTopic> _topics = [];
  static bool _loaded = false;

  /// Returns list of all topics in catalog
  static List<HealthPromotionTopic> get topics {
    if (!_loaded) {
      _loadFallbackTopics();
    }
    return List.unmodifiable(_topics);
  }

  /// Categories in GHS source order
  static const List<String> categories = [
    'Communicable diseases',
    'Neglected tropical diseases',
    'Non-communicable diseases',
    'Reproductive health (safe motherhood)',
    'Family planning',
    'Nutrition and lifestyle',
    'Mental health',
    'Child health',
    'Personal hygiene / environmental health',
    'Other health topics',
  ];

  /// Set of register codes that have blocking reporting discrepancies with Monthly Report
  static const Set<String> blockedRegisterCodes = {
    'CD06', // Register: STIs; Monthly: Other Communicable Diseases
    'CD07', // Register: Other Communicable Diseases; Monthly: None (or CD06)
    'NT04', // Register: Diet; Monthly: Supplementation
    'NT05', // Register: Exercise; Monthly: Diet
    'NT06', // Register: Supplementation; Monthly: Exercise
    'PE06', // Register: Other Personal Hygiene; Monthly: Occupational Health
    'PE07', // Register: None / unmapped; Monthly: Other Personal & Environmental
    'CH02', // Register: Childhood Vaccination; Monthly: Newborn Care
    'CH03', // Register: Newborn Care; Monthly: CWC
    'CH04', // Register: CWC; Monthly: Child Clothing
    'CH05', // Register: Disability; Monthly: Other Child Health
    'GH01', 'GH02', 'GH03', 'GH04', 'GH05', 'GH06', 'GH07', // GHxx vs OTxx
  };

  /// Explanation for why a topic code has blocking reporting discrepancy
  static String? getDiscrepancyExplanation(String code) {
    switch (code) {
      case 'CD06':
        return 'Discrepancy: Register CD06 is "STIs" whereas Monthly Report CD06 is "Other Communicable Diseases". Unmapped per GHS SOURCE_DISCREPANCIES.json.';
      case 'CD07':
        return 'Discrepancy: Register CD07 is "Other Communicable Diseases" with no separate monthly row in source photo. Requires approved crosswalk.';
      case 'NT04':
      case 'NT05':
      case 'NT06':
        return 'Discrepancy: Nutrition ordering mismatch (Register NT04 Diet, NT05 Exercise, NT06 Supplementation vs Monthly NT04 Supplementation, NT05 Diet, NT06 Exercise). Unmapped per SOURCE_DISCREPANCIES.json.';
      case 'PE06':
      case 'PE07':
        return 'Discrepancy: Register PE06 is "Other Personal Hygiene" while Monthly PE06 is "Occupational Health" and PE07 is "Other". Unmapped per SOURCE_DISCREPANCIES.json.';
      case 'CH02':
      case 'CH03':
      case 'CH04':
      case 'CH05':
        return 'Discrepancy: Child health code conflict (Register CH02 Childhood Vaccination, CH03 Newborn Care, CH04 CWC, CH05 Disability vs Monthly CH02 Newborn, CH03 CWC, CH04 Child Clothing, CH05 Other). Unmapped per SOURCE_DISCREPANCIES.json.';
      default:
        if (code.startsWith('GH')) {
          return 'Discrepancy: Register GH01–GH07 (General Health) vs Monthly OT01–OT07 (Other Health Topics). Requires verified source mapping.';
        }
        return null;
    }
  }

  /// Whether a code is blocked from automatic inclusion in official monthly projection
  static bool isBlockedForReporting(String code) {
    return blockedRegisterCodes.contains(code);
  }

  /// Find topic by register code
  static HealthPromotionTopic? findByCode(String code) {
    for (final t in topics) {
      if (t.registerCode == code) return t;
    }
    return null;
  }

  /// Find topic by report code
  static HealthPromotionTopic? findByReportCode(String code) {
    for (final t in topics) {
      if (t.candidateReportCode == code) return t;
    }
    return null;
  }

  /// Get list of topics for a category
  static List<HealthPromotionTopic> topicsForCategory(String category) {
    return topics.where((t) => t.category == category).toList();
  }

  /// Returns whether a topic is a clearly audience-targeted recommendation.
  /// The source register does not prescribe audience eligibility, therefore
  /// untagged general topics remain visible for every group.
  static bool isRelevantToAudience(
    HealthPromotionTopic topic, {
    required Set<String> ageGroups,
    required Set<String> sexes,
  }) {
    if (ageGroups.isEmpty || sexes.isEmpty) return true;
    const adultFemaleTopics = {
      'SM01',
      'SM02',
      'SM03',
      'SM04',
      'SM05',
      'SM06',
      'SM07',
      'SM08',
      'NT01',
      'NT02',
    };
    const adolescentTopics = {'FP02', 'FP03'};

    if (adultFemaleTopics.contains(topic.registerCode)) {
      return ageGroups.contains('adult') && sexes.contains('female');
    }
    if (adolescentTopics.contains(topic.registerCode)) {
      return ageGroups.contains('adolescent');
    }
    return true;
  }

  /// Initialize and load catalogue from asset bundle if available
  static Future<void> loadFromAssets() async {
    try {
      final jsonStr = await rootBundle.loadString(
          'packages/healthos_health_promotion/assets/catalogue/health_promotion_topics_register_report_v1.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      final list = (data['topics'] as List<dynamic>?) ?? [];
      _topics.clear();
      for (final item in list) {
        _topics
            .add(HealthPromotionTopic.fromJson(item as Map<String, dynamic>));
      }
      _loaded = true;
    } catch (_) {
      // Fallback to built-in topics
      if (!_loaded) {
        _loadFallbackTopics();
      }
    }
  }

  static void _loadFallbackTopics() {
    _topics.clear();
    _topics.addAll(const [
      // Communicable diseases
      HealthPromotionTopic(
          registerCode: 'CD01',
          registerLabel: 'Malaria',
          category: 'Communicable diseases',
          candidateReportCode: 'CD01',
          reportLabelAsPhotographed: 'Malaria'),
      HealthPromotionTopic(
          registerCode: 'CD02',
          registerLabel: 'Tuberculosis',
          category: 'Communicable diseases',
          candidateReportCode: 'CD02',
          reportLabelAsPhotographed: 'Tuberculosis'),
      HealthPromotionTopic(
          registerCode: 'CD03',
          registerLabel:
              'Emerging Infectious Disease (COVID, Monkey Pox, Lassa Fever etc.)',
          category: 'Communicable diseases',
          candidateReportCode: 'CD03',
          reportLabelAsPhotographed:
              'Emerging Infectious Disease (COVID, Monkey Pox, Lassa Fever etc.)'),
      HealthPromotionTopic(
          registerCode: 'CD04',
          registerLabel: 'HIV/AIDS',
          category: 'Communicable diseases',
          candidateReportCode: 'CD04',
          reportLabelAsPhotographed: 'HIV/AIDS'),
      HealthPromotionTopic(
          registerCode: 'CD06',
          registerLabel: 'STIs',
          category: 'Communicable diseases',
          candidateReportCode: null,
          reportLabelAsPhotographed: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register CD06 = STIs, CD07 = Other Communicable Diseases; monthly CD06 = Other Communicable Diseases'),
      HealthPromotionTopic(
          registerCode: 'CD07',
          registerLabel: 'Other Communicable Diseases',
          category: 'Communicable diseases',
          candidateReportCode: null,
          reportLabelAsPhotographed: null,
          mappingStatus: 'register_only_requires_mapping'),

      // Neglected tropical diseases
      HealthPromotionTopic(
          registerCode: 'NTD01',
          registerLabel: 'Leprosy',
          category: 'Neglected tropical diseases',
          candidateReportCode: 'NTD01',
          reportLabelAsPhotographed: 'Leprosy'),
      HealthPromotionTopic(
          registerCode: 'NTD02',
          registerLabel: 'Buruli Ulcer/Yaws',
          category: 'Neglected tropical diseases',
          candidateReportCode: 'NTD02',
          reportLabelAsPhotographed: 'Buruli Ulcer/Yaws'),
      HealthPromotionTopic(
          registerCode: 'NTD03',
          registerLabel: 'Snakebite',
          category: 'Neglected tropical diseases',
          candidateReportCode: 'NTD03',
          reportLabelAsPhotographed: 'Snakebite'),
      HealthPromotionTopic(
          registerCode: 'NTD04',
          registerLabel: 'Rabies',
          category: 'Neglected tropical diseases',
          candidateReportCode: 'NTD04',
          reportLabelAsPhotographed: 'Rabies'),
      HealthPromotionTopic(
          registerCode: 'NTD05',
          registerLabel: 'Onchocerciasis/Lymphatic Filariasis',
          category: 'Neglected tropical diseases',
          candidateReportCode: 'NTD05',
          reportLabelAsPhotographed: 'Onchocerciasis/Lymphatic Filariasis'),
      HealthPromotionTopic(
          registerCode: 'NTD06',
          registerLabel: 'Schistosomiasis/Soil Transmitted Helminths',
          category: 'Neglected tropical diseases',
          candidateReportCode: 'NTD06',
          reportLabelAsPhotographed:
              'Schistosomiasis/Soil Transmitted Helminths'),

      // Non-communicable diseases
      HealthPromotionTopic(
          registerCode: 'NCD01',
          registerLabel: 'Diabetes Mellitus',
          category: 'Non-communicable diseases',
          candidateReportCode: 'NCD01',
          reportLabelAsPhotographed: 'Diabetes Mellitus'),
      HealthPromotionTopic(
          registerCode: 'NCD02',
          registerLabel: 'Hypertension',
          category: 'Non-communicable diseases',
          candidateReportCode: 'NCD02',
          reportLabelAsPhotographed: 'Hypertension'),
      HealthPromotionTopic(
          registerCode: 'NCD03',
          registerLabel: 'Stroke',
          category: 'Non-communicable diseases',
          candidateReportCode: 'NCD03',
          reportLabelAsPhotographed: 'Stroke'),
      HealthPromotionTopic(
          registerCode: 'NCD04',
          registerLabel: 'Cancers',
          category: 'Non-communicable diseases',
          candidateReportCode: 'NCD04',
          reportLabelAsPhotographed: 'Cancers'),
      HealthPromotionTopic(
          registerCode: 'NCD05',
          registerLabel: 'Other NCDs',
          category: 'Non-communicable diseases',
          candidateReportCode: 'NCD05',
          reportLabelAsPhotographed: 'Other NCDs'),

      // Reproductive health (safe motherhood)
      HealthPromotionTopic(
          registerCode: 'SM01',
          registerLabel: 'Antenatal',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM01',
          reportLabelAsPhotographed: 'Antenatal'),
      HealthPromotionTopic(
          registerCode: 'SM02',
          registerLabel: 'Skilled Delivery',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM02',
          reportLabelAsPhotographed: 'Skilled Delivery'),
      HealthPromotionTopic(
          registerCode: 'SM03',
          registerLabel: 'Postnatal',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM03',
          reportLabelAsPhotographed: 'Postnatal'),
      HealthPromotionTopic(
          registerCode: 'SM04',
          registerLabel: 'PMTCT',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM04',
          reportLabelAsPhotographed: 'PMTCT'),
      HealthPromotionTopic(
          registerCode: 'SM05',
          registerLabel: 'Anaemia in Pregnancy',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM05',
          reportLabelAsPhotographed: 'Anaemia in Pregnancy'),
      HealthPromotionTopic(
          registerCode: 'SM06',
          registerLabel: 'Comprehensive Abortion Care',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM06',
          reportLabelAsPhotographed: 'Comprehensive Abortion Care'),
      HealthPromotionTopic(
          registerCode: 'SM07',
          registerLabel: 'Premature Delivery (below 36 weeks)',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM07',
          reportLabelAsPhotographed: 'Premature Delivery (below 36 weeks)'),
      HealthPromotionTopic(
          registerCode: 'SM08',
          registerLabel: 'Other Maternal/Reproductive Health Conditions/Issues',
          category: 'Reproductive health (safe motherhood)',
          candidateReportCode: 'SM08',
          reportLabelAsPhotographed:
              'Other Maternal/Reproductive Health Conditions/Issues'),

      // Family planning
      HealthPromotionTopic(
          registerCode: 'FP01',
          registerLabel: 'FP Methods',
          category: 'Family planning',
          candidateReportCode: 'FP01',
          reportLabelAsPhotographed: 'FP Methods'),
      HealthPromotionTopic(
          registerCode: 'FP02',
          registerLabel: 'Teenage Pregnancy',
          category: 'Family planning',
          candidateReportCode: 'FP02',
          reportLabelAsPhotographed: 'Teenage Pregnancy'),
      HealthPromotionTopic(
          registerCode: 'FP03',
          registerLabel: 'Adolescent Health',
          category: 'Family planning',
          candidateReportCode: 'FP03',
          reportLabelAsPhotographed: 'Adolescent Health'),
      HealthPromotionTopic(
          registerCode: 'FP04',
          registerLabel: 'Other Family Planning Conditions/Issues',
          category: 'Family planning',
          candidateReportCode: 'FP04',
          reportLabelAsPhotographed: 'Other Family Planning Conditions/Issues'),

      // Nutrition and lifestyle
      HealthPromotionTopic(
          registerCode: 'NT01',
          registerLabel: 'Breastfeeding Initiation',
          category: 'Nutrition and lifestyle',
          candidateReportCode: 'NT01',
          reportLabelAsPhotographed: 'Breastfeeding Initiation'),
      HealthPromotionTopic(
          registerCode: 'NT02',
          registerLabel: 'Exclusive Breastfeeding',
          category: 'Nutrition and lifestyle',
          candidateReportCode: 'NT02',
          reportLabelAsPhotographed: 'Exclusive Breastfeeding'),
      HealthPromotionTopic(
          registerCode: 'NT03',
          registerLabel: 'Complementary Feeding',
          category: 'Nutrition and lifestyle',
          candidateReportCode: 'NT03',
          reportLabelAsPhotographed: 'Complementary Feeding'),
      HealthPromotionTopic(
          registerCode: 'NT04',
          registerLabel: 'Diet',
          category: 'Nutrition and lifestyle',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register NT04=Diet, monthly NT04=Supplementation'),
      HealthPromotionTopic(
          registerCode: 'NT05',
          registerLabel: 'Exercise',
          category: 'Nutrition and lifestyle',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote: 'conflict: register NT05=Exercise, monthly NT05=Diet'),
      HealthPromotionTopic(
          registerCode: 'NT06',
          registerLabel: 'Supplementation',
          category: 'Nutrition and lifestyle',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register NT06=Supplementation, monthly NT06=Exercise'),
      HealthPromotionTopic(
          registerCode: 'NT07',
          registerLabel: 'Malnutrition',
          category: 'Nutrition and lifestyle',
          candidateReportCode: 'NT07',
          reportLabelAsPhotographed: 'Malnutrition'),
      HealthPromotionTopic(
          registerCode: 'NT08',
          registerLabel: 'Other Nutritional Conditions/Issues',
          category: 'Nutrition and lifestyle',
          candidateReportCode: 'NT08',
          reportLabelAsPhotographed: 'Other Nutritional Conditions/Issues'),

      // Mental health
      HealthPromotionTopic(
          registerCode: 'MH01',
          registerLabel: 'Alcohol Abuse',
          category: 'Mental health',
          candidateReportCode: 'MH01',
          reportLabelAsPhotographed: 'Alcohol Abuse'),
      HealthPromotionTopic(
          registerCode: 'MH02',
          registerLabel: 'Drug Abuse',
          category: 'Mental health',
          candidateReportCode: 'MH02',
          reportLabelAsPhotographed: 'Drug Abuse'),
      HealthPromotionTopic(
          registerCode: 'MH03',
          registerLabel: 'Smoking (weed, tobacco, shisha etc.)',
          category: 'Mental health',
          candidateReportCode: 'MH03',
          reportLabelAsPhotographed: 'Smoking (weed, tobacco, shisha etc.)'),
      HealthPromotionTopic(
          registerCode: 'MH04',
          registerLabel: 'Psychiatric Conditions',
          category: 'Mental health',
          candidateReportCode: 'MH04',
          reportLabelAsPhotographed: 'Psychiatric Conditions'),
      HealthPromotionTopic(
          registerCode: 'MH05',
          registerLabel: 'Other Mental Health Conditions/Issues',
          category: 'Mental health',
          candidateReportCode: 'MH05',
          reportLabelAsPhotographed: 'Other Mental Health Conditions/Issues'),

      // Child health
      HealthPromotionTopic(
          registerCode: 'CH01',
          registerLabel: 'Immunization / EPI',
          category: 'Child health',
          candidateReportCode: 'CH01',
          reportLabelAsPhotographed: 'Childhood Vaccination'),
      HealthPromotionTopic(
          registerCode: 'CH02',
          registerLabel: 'Childhood Vaccination',
          category: 'Child health',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register CH02=Vaccination, monthly CH02=Newborn Care'),
      HealthPromotionTopic(
          registerCode: 'CH03',
          registerLabel: 'Newborn Care',
          category: 'Child health',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote: 'conflict: register CH03=Newborn, monthly CH03=CWC'),
      HealthPromotionTopic(
          registerCode: 'CH04',
          registerLabel: 'CWC',
          category: 'Child health',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register CH04=CWC, monthly CH04=Child Clothing'),
      HealthPromotionTopic(
          registerCode: 'CH05',
          registerLabel: 'Disability',
          category: 'Child health',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register CH05=Disability, monthly CH05=Other Child Health'),

      // Personal hygiene / environmental health
      HealthPromotionTopic(
          registerCode: 'PE01',
          registerLabel: 'Oral Health',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: 'PE01',
          reportLabelAsPhotographed: 'Oral Health'),
      HealthPromotionTopic(
          registerCode: 'PE02',
          registerLabel: 'Environmental Care',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: 'PE02',
          reportLabelAsPhotographed: 'Environmental Care'),
      HealthPromotionTopic(
          registerCode: 'PE03',
          registerLabel: 'Hand Hygiene',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: 'PE03',
          reportLabelAsPhotographed: 'Hand Hygiene'),
      HealthPromotionTopic(
          registerCode: 'PE04',
          registerLabel: 'Body Hygiene',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: 'PE04',
          reportLabelAsPhotographed: 'Body Hygiene'),
      HealthPromotionTopic(
          registerCode: 'PE05',
          registerLabel: 'Heavy Metals & Poison Control',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: 'PE05',
          reportLabelAsPhotographed: 'Heavy Metals & Poison Control'),
      HealthPromotionTopic(
          registerCode: 'PE06',
          registerLabel: 'Other Personal Hygiene',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: null,
          mappingStatus: 'register_only_requires_mapping',
          reviewNote:
              'conflict: register PE06=Other Personal Hygiene; monthly PE06=Occupational Health'),
      HealthPromotionTopic(
          registerCode: 'PE07',
          registerLabel: 'Other Personal & Environmental Health',
          category: 'Personal hygiene / environmental health',
          candidateReportCode: 'PE07',
          reportLabelAsPhotographed: 'Other Personal & Environmental Health',
          mappingStatus: 'register_only_requires_mapping'),

      // Other health topics (OT01-OT07 / GH01-GH07)
      HealthPromotionTopic(
          registerCode: 'OT01',
          registerLabel: 'Gender Based Violence',
          category: 'Other health topics',
          candidateReportCode: 'OT01',
          reportLabelAsPhotographed: 'Gender Based Violence'),
      HealthPromotionTopic(
          registerCode: 'OT02',
          registerLabel: 'Home Accidents',
          category: 'Other health topics',
          candidateReportCode: 'OT02',
          reportLabelAsPhotographed: 'Home Accidents'),
      HealthPromotionTopic(
          registerCode: 'OT03',
          registerLabel: 'ENT',
          category: 'Other health topics',
          candidateReportCode: 'OT03',
          reportLabelAsPhotographed: 'ENT'),
      HealthPromotionTopic(
          registerCode: 'OT04',
          registerLabel: 'Eye',
          category: 'Other health topics',
          candidateReportCode: 'OT04',
          reportLabelAsPhotographed: 'Eye'),
      HealthPromotionTopic(
          registerCode: 'OT05',
          registerLabel: 'NHIS',
          category: 'Other health topics',
          candidateReportCode: 'OT05',
          reportLabelAsPhotographed: 'NHIS'),
      HealthPromotionTopic(
          registerCode: 'OT06',
          registerLabel: 'Bites from Animals/Reptiles & Insect',
          category: 'Other health topics',
          candidateReportCode: 'OT06',
          reportLabelAsPhotographed: 'Bites from Animals/Reptiles & Insect'),
      HealthPromotionTopic(
          registerCode: 'OT07',
          registerLabel: 'Other Health Conditions',
          category: 'Other health topics',
          candidateReportCode: 'OT07',
          reportLabelAsPhotographed: 'Other Health Conditions'),
    ]);
    _loaded = true;
  }
}
