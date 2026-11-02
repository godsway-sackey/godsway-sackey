import 'package:flutter/foundation.dart';

/// Clinical diagnosis entry containing synchronized ICD-10, ICD-11,
/// category, reportability and clinical search synonyms.
@immutable
class IcdCodeEntry {
  final String icd10;
  final String icd11;
  final String label;
  final String category;
  final List<String> synonyms;
  final bool isReportable;
  final String? gdrg;

  const IcdCodeEntry({
    required this.icd10,
    required this.icd11,
    required this.label,
    required this.category,
    this.synonyms = const [],
    this.isReportable = false,
    this.gdrg,
  });

  String get displayTitle => '$icd10 • $label';
  String get dualCodeTag => 'ICD-10: $icd10 | ICD-11: $icd11';

  Map<String, dynamic> toJson() => {
    'icd10': icd10,
    'icd11': icd11,
    'label': label,
    'category': category,
    'synonyms': synonyms,
    'isReportable': isReportable,
    if (gdrg != null) 'gdrg': gdrg,
  };

  factory IcdCodeEntry.fromJson(Map<String, dynamic> json) => IcdCodeEntry(
    icd10: json['icd10'] as String,
    icd11: json['icd11'] as String? ?? '',
    label: json['label'] as String,
    category: json['category'] as String? ?? 'general',
    synonyms: (json['synonyms'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
    isReportable: json['isReportable'] as bool? ?? false,
    gdrg: json['gdrg'] as String?,
  );
}

/// Curated Ghana Health Service & WHO ICD-10/ICD-11 terminology reference catalog.
abstract final class HealthOsIcdDictionary {
  static const List<IcdCodeEntry> entries = [
    // 1. PREGNANCY, CHILDBIRTH & PUERPERIUM
    IcdCodeEntry(
      icd10: 'Z34.0',
      icd11: 'QA00',
      label: 'Supervision of normal first pregnancy (Primigravida ANC)',
      category: 'pregnancy',
      synonyms: ['anc normal', 'first pregnancy', 'primigravida'],
      gdrg: 'ANC01',
    ),
    IcdCodeEntry(
      icd10: 'Z34.8',
      icd11: 'QA01',
      label: 'Supervision of other normal pregnancy (Multigravida ANC)',
      category: 'pregnancy',
      synonyms: ['anc multipara', 'normal pregnancy'],
      gdrg: 'ANC01',
    ),
    IcdCodeEntry(
      icd10: 'Z34.9',
      icd11: 'QA0Z',
      label: 'Antenatal care (ANC) normal routine visit, unspecified',
      category: 'pregnancy',
      synonyms: ['anc visit', 'antenatal routine'],
      gdrg: 'ANC01',
    ),
    IcdCodeEntry(
      icd10: 'Z35.8',
      icd11: 'QA2Y',
      label: 'Supervision of high-risk pregnancy',
      category: 'pregnancy',
      synonyms: ['high risk pregnancy', 'anc high risk'],
      gdrg: 'ANC02',
    ),
    IcdCodeEntry(
      icd10: 'O03.9',
      icd11: 'JA03.Z',
      label: 'Spontaneous abortion, complete (Complete miscarriage)',
      category: 'pregnancy',
      synonyms: ['complete miscarriage', 'spontaneous loss'],
      gdrg: 'OBS02',
    ),
    IcdCodeEntry(
      icd10: 'O03.4',
      icd11: 'JA03.0',
      label: 'Spontaneous abortion, incomplete (Incomplete miscarriage)',
      category: 'pregnancy',
      synonyms: ['incomplete abortion', 'miscarriage'],
      gdrg: 'OBS02',
    ),
    IcdCodeEntry(
      icd10: 'O13',
      icd11: 'JA23',
      label: 'Gestational (pregnancy-induced) hypertension without proteinuria',
      category: 'pregnancy',
      synonyms: ['pih', 'gestational hypertension'],
      gdrg: 'OBS01',
    ),
    IcdCodeEntry(
      icd10: 'O14.0',
      icd11: 'JA24.0',
      label: 'Mild to moderate pre-eclampsia',
      category: 'pregnancy',
      isReportable: true,
      synonyms: ['preeclampsia mild', 'preeclampsia'],
      gdrg: 'OBS01',
    ),
    IcdCodeEntry(
      icd10: 'O14.1',
      icd11: 'JA24.1',
      label: 'Severe pre-eclampsia with adverse features / HELLP syndrome',
      category: 'pregnancy',
      isReportable: true,
      synonyms: ['severe preeclampsia', 'hellp syndrome', 'impending eclampsia'],
      gdrg: 'OBS03',
    ),
    IcdCodeEntry(
      icd10: 'O15.0',
      icd11: 'JA25.0',
      label: 'Eclampsia in pregnancy (Antenatal convulsions)',
      category: 'pregnancy',
      isReportable: true,
      synonyms: ['eclampsia antepartum', 'convulsions in pregnancy'],
      gdrg: 'OBS03',
    ),
    IcdCodeEntry(
      icd10: 'O46.9',
      icd11: 'JA63.Z',
      label: 'Antepartum hemorrhage (APH), unspecified',
      category: 'pregnancy',
      isReportable: true,
      synonyms: ['aph', 'third trimester bleeding'],
      gdrg: 'OBS04',
    ),
    IcdCodeEntry(
      icd10: 'O72.1',
      icd11: 'JB41.1',
      label: 'Other immediate postpartum hemorrhage (Primary PPH > 500ml)',
      category: 'pregnancy',
      isReportable: true,
      synonyms: ['primary pph', 'uterine atony pph', 'bleeding after delivery'],
      gdrg: 'OBS04',
    ),
    IcdCodeEntry(
      icd10: 'O80',
      icd11: 'JB30',
      label: 'Single spontaneous vertex delivery (Normal vaginal delivery - SVD)',
      category: 'pregnancy',
      synonyms: ['svd', 'normal delivery', 'spontaneous vertex'],
      gdrg: 'DEL01',
    ),
    IcdCodeEntry(
      icd10: 'O85',
      icd11: 'JB40',
      label: 'Puerperal sepsis (Postpartum uterine infection / endometritis)',
      category: 'pregnancy',
      isReportable: true,
      synonyms: ['puerperal sepsis', 'postpartum endometritis', 'childbed fever'],
      gdrg: 'DEL02',
    ),
    IcdCodeEntry(
      icd10: 'Z39.2',
      icd11: 'QA42',
      label: 'Routine postpartum follow-up (Postnatal Care - PNC)',
      category: 'pregnancy',
      synonyms: ['pnc visit', 'postnatal checkup'],
      gdrg: 'PNC01',
    ),
    IcdCodeEntry(
      icd10: 'Z30.0',
      icd11: 'QA10',
      label: 'General counseling and advice on contraception (Family Planning)',
      category: 'pregnancy',
      synonyms: ['family planning', 'fp counseling', 'contraceptive advice'],
      gdrg: 'FP001',
    ),
    IcdCodeEntry(
      icd10: 'Z30.4',
      icd11: 'QA14',
      label: 'Surveillance of contraceptive drugs (Depo-Provera / Implants / Pills)',
      category: 'pregnancy',
      synonyms: ['depo injection', 'jadelle', 'implanon', 'cocp', 'pop'],
      gdrg: 'FP002',
    ),

    // 2. INFECTIOUS & COMMUNICABLE DISEASES
    IcdCodeEntry(
      icd10: 'B54',
      icd11: '1F40',
      label: 'Uncomplicated Malaria (Plasmodium falciparum / mixed)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['malaria', 'fever', 'chills', 'plasmodium', 'falciparum'],
      gdrg: 'MAL01',
    ),
    IcdCodeEntry(
      icd10: 'B50.8',
      icd11: '1F41',
      label: 'Severe Malaria with clinical / lab complications',
      category: 'infectious',
      isReportable: true,
      synonyms: ['severe malaria', 'cerebral malaria', 'blackwater fever'],
      gdrg: 'MAL02',
    ),
    IcdCodeEntry(
      icd10: 'A01.0',
      icd11: '1A07.0',
      label: 'Typhoid Fever (Salmonella enterica serovar Typhi)',
      category: 'infectious',
      synonyms: ['typhoid', 'enteric fever', 'step ladder fever'],
      gdrg: 'TYP01',
    ),
    IcdCodeEntry(
      icd10: 'A00.9',
      icd11: '1A00',
      label: 'Cholera, unspecified (Vibrio cholerae)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['cholera', 'acute profuse watery diarrhea', 'rice water stools'],
      gdrg: 'CHO01',
    ),
    IcdCodeEntry(
      icd10: 'A09',
      icd11: '1A40.0',
      label: 'Acute Diarrhoeal Disease / Gastroenteritis',
      category: 'infectious',
      isReportable: true,
      synonyms: ['diarrhea', 'gastroenteritis', 'loose stools', 'vomiting'],
      gdrg: 'GIA01',
    ),
    IcdCodeEntry(
      icd10: 'A03.9',
      icd11: '1A03.Z',
      label: 'Shigellosis / Bacillary dysentery (Bloody diarrhoea)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['dysentery', 'bloody stool', 'tenesmus'],
      gdrg: 'DYS01',
    ),
    IcdCodeEntry(
      icd10: 'A15.0',
      icd11: '1B10.0',
      label: 'Tuberculosis of lung (Bacteriologically confirmed pulmonary TB)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['pulmonary tb', 'tuberculosis', 'ptb', 'cough 2 weeks', 'hemoptysis'],
      gdrg: 'TBC01',
    ),
    IcdCodeEntry(
      icd10: 'B20',
      icd11: '1C60',
      label: 'Human immunodeficiency virus [HIV] disease clinical staging',
      category: 'infectious',
      isReportable: true,
      synonyms: ['hiv', 'aids', 'art', 'retroviral infection'],
      gdrg: 'HIV01',
    ),
    IcdCodeEntry(
      icd10: 'A39.9',
      icd11: '1D00.1',
      label: 'Meningococcal meningitis / Bacterial meningitis, unspecified',
      category: 'infectious',
      isReportable: true,
      synonyms: ['meningitis', 'neck stiffness', 'photophobia', 'csm'],
      gdrg: 'MEN01',
    ),
    IcdCodeEntry(
      icd10: 'A95.9',
      icd11: '1D47',
      label: 'Yellow fever, unspecified',
      category: 'infectious',
      isReportable: true,
      synonyms: ['yellow fever', 'jaundice and fever', 'viral hemorrhagic'],
      gdrg: 'YEL01',
    ),
    IcdCodeEntry(
      icd10: 'B05.9',
      icd11: '1F03',
      label: 'Measles without complication',
      category: 'infectious',
      isReportable: true,
      synonyms: ['measles', 'rubeola', 'koplik spots', 'maculopapular rash'],
      gdrg: 'MEA01',
    ),
    IcdCodeEntry(
      icd10: 'B01.9',
      icd11: '1E90',
      label: 'Varicella without complication (Chickenpox)',
      category: 'infectious',
      synonyms: ['chicken pox', 'varicella', 'vesicular rash'],
      gdrg: 'CHK01',
    ),
    IcdCodeEntry(
      icd10: 'B18.1',
      icd11: '1E51.0',
      label: 'Chronic viral hepatitis B without delta-agent',
      category: 'infectious',
      synonyms: ['hepatitis b', 'hbsag positive', 'hep b'],
      gdrg: 'HEP01',
    ),
    IcdCodeEntry(
      icd10: 'A35',
      icd11: '1C11',
      label: 'Other tetanus (General tetanus)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['tetanus', 'lockjaw', 'spasms'],
      gdrg: 'TET01',
    ),
    IcdCodeEntry(
      icd10: 'A82.9',
      icd11: '1C82',
      label: 'Rabies, unspecified (Human rabies / dog bite risk)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['rabies', 'dog bite', 'hydrophobia'],
      gdrg: 'RAB01',
    ),
    IcdCodeEntry(
      icd10: 'A54.9',
      icd11: '1A70',
      label: 'Gonococcal infection, unspecified (Gonorrhoea / STI)',
      category: 'infectious',
      synonyms: ['gonorrhea', 'urethral discharge', 'sti', 'std'],
      gdrg: 'STI01',
    ),
    IcdCodeEntry(
      icd10: 'A53.9',
      icd11: '1A6Z',
      label: 'Syphilis, unspecified',
      category: 'infectious',
      synonyms: ['syphilis', 'vdrl positive', 'chancre'],
      gdrg: 'SYP01',
    ),
    IcdCodeEntry(
      icd10: 'B82.9',
      icd11: '1F8Z',
      label: 'Intestinal parasitism, unspecified (Intestinal worms / Helminths)',
      category: 'infectious',
      synonyms: ['worms', 'helminthiasis', 'ascaris', 'hookworm'],
      gdrg: 'WRM01',
    ),
    IcdCodeEntry(
      icd10: 'U07.1',
      icd11: 'RA01',
      label: 'COVID-19, virus identified (SARS-CoV-2 infection)',
      category: 'infectious',
      isReportable: true,
      synonyms: ['covid-19', 'coronavirus', 'sars-cov-2'],
      gdrg: 'COV01',
    ),

    // 3. RESPIRATORY & GENERAL MORBIDITY
    IcdCodeEntry(
      icd10: 'J06.9',
      icd11: 'CA00',
      label: 'Upper Respiratory Tract Infection (URTI)',
      category: 'general',
      synonyms: ['urti', 'common cold', 'rhinopharyngitis', 'nasopharyngitis', 'sore throat'],
      gdrg: 'RES01',
    ),
    IcdCodeEntry(
      icd10: 'J18.9',
      icd11: 'CA40.Z',
      label: 'Pneumonia (Non-severe / Community Acquired)',
      category: 'general',
      isReportable: true,
      synonyms: ['pneumonia', 'chest infection', 'consolidation', 'fast breathing'],
      gdrg: 'PNE01',
    ),
    IcdCodeEntry(
      icd10: 'J45.9',
      icd11: 'CA23',
      label: 'Asthma, unspecified (Bronchial asthma)',
      category: 'chronic_ncd',
      synonyms: ['asthma', 'wheezing', 'bronchospasm', 'shortness of breath'],
      gdrg: 'AST01',
    ),
    IcdCodeEntry(
      icd10: 'K29.7',
      icd11: 'DA42',
      label: 'Gastritis / Dyspepsia / Peptic Ulcer Syndrome',
      category: 'general',
      synonyms: ['pud', 'gastritis', 'heartburn', 'epigastric pain', 'dyspepsia'],
      gdrg: 'GAS01',
    ),
    IcdCodeEntry(
      icd10: 'N39.0',
      icd11: 'GC08',
      label: 'Urinary Tract Infection (Suspected UTI / Cystitis)',
      category: 'general',
      synonyms: ['uti', 'dysuria', 'cystitis', 'frequency', 'burning micturition'],
      gdrg: 'UTI01',
    ),
    IcdCodeEntry(
      icd10: 'L30.9',
      icd11: 'EA80',
      label: 'Dermatitis / Skin Sepsis / Fungal Infection',
      category: 'general',
      synonyms: ['skin rash', 'itching', 'eczema', 'tinea', 'fungal', 'boil', 'abscess'],
      gdrg: 'SKN01',
    ),
    IcdCodeEntry(
      icd10: 'H10.9',
      icd11: '9A60',
      label: 'Conjunctivitis (Apollo / Pink eye / Eye infection)',
      category: 'general',
      synonyms: ['conjunctivitis', 'apollo', 'red eye', 'eye discharge'],
      gdrg: 'EYE01',
    ),
    IcdCodeEntry(
      icd10: 'H66.9',
      icd11: 'AA40',
      label: 'Otitis media (Ear infection / discharge), unspecified',
      category: 'general',
      synonyms: ['otitis media', 'ear discharge', 'ear ache', 'otitis'],
      gdrg: 'EAR01',
    ),
    IcdCodeEntry(
      icd10: 'M79.1',
      icd11: 'FB56',
      label: 'Myalgia / Musculoskeletal Joint Pain',
      category: 'general',
      synonyms: ['joint pain', 'body pains', 'back pain', 'myalgia', 'rheumatism'],
      gdrg: 'MUS01',
    ),
    IcdCodeEntry(
      icd10: 'R50.9',
      icd11: 'MG26',
      label: 'Fever of Unknown Origin / Unspecified Infection',
      category: 'general',
      synonyms: ['fever', 'puo', 'pyrexia', 'hotness of body'],
      gdrg: 'FEV01',
    ),

    // 4. CHRONIC NON-COMMUNICABLE DISEASES (NCDS)
    IcdCodeEntry(
      icd10: 'I10',
      icd11: 'BA00',
      label: 'Essential (primary) hypertension',
      category: 'chronic_ncd',
      isReportable: true,
      synonyms: ['hypertension', 'high blood pressure', 'bp', 'elevated bp'],
      gdrg: 'HYP01',
    ),
    IcdCodeEntry(
      icd10: 'I50.9',
      icd11: 'BD11',
      label: 'Heart failure, unspecified (Congestive Cardiac Failure - CCF)',
      category: 'chronic_ncd',
      synonyms: ['heart failure', 'ccf', 'congestive heart failure', 'cardiac edema'],
      gdrg: 'CCF01',
    ),
    IcdCodeEntry(
      icd10: 'I64',
      icd11: '8B20',
      label: 'Stroke, not specified as hemorrhage or infarction (CVA)',
      category: 'chronic_ncd',
      isReportable: true,
      synonyms: ['stroke', 'cva', 'hemiplegia', 'facial weakness'],
      gdrg: 'STR01',
    ),
    IcdCodeEntry(
      icd10: 'E11.9',
      icd11: '5A11',
      label: 'Type 2 diabetes mellitus without complications',
      category: 'chronic_ncd',
      isReportable: true,
      synonyms: ['type 2 diabetes', 'niddm', 'diabetes mellitus', 'high blood sugar'],
      gdrg: 'DIA01',
    ),
    IcdCodeEntry(
      icd10: 'E10.9',
      icd11: '5A10',
      label: 'Type 1 diabetes mellitus without complications',
      category: 'chronic_ncd',
      synonyms: ['type 1 diabetes', 'iddm', 'juvenile diabetes'],
      gdrg: 'DIA02',
    ),
    IcdCodeEntry(
      icd10: 'D57.1',
      icd11: '3A51',
      label: 'Sickle-cell disease without crisis (HbSS / HbSC)',
      category: 'chronic_ncd',
      synonyms: ['sickle cell', 'sickle cell anaemia', 'hbss', 'hbsc'],
      gdrg: 'SCD01',
    ),
    IcdCodeEntry(
      icd10: 'D57.0',
      icd11: '3A51.0',
      label: 'Sickle-cell disease with acute crisis (Vaso-occlusive)',
      category: 'chronic_ncd',
      synonyms: ['sickle cell crisis', 'voc', 'bone pain crisis'],
      gdrg: 'SCD02',
    ),
    IcdCodeEntry(
      icd10: 'D64.9',
      icd11: '3A70',
      label: 'Anemia, unspecified',
      category: 'chronic_ncd',
      synonyms: ['anaemia', 'low hb', 'pallor', 'weakness'],
      gdrg: 'ANE01',
    ),
    IcdCodeEntry(
      icd10: 'G40.9',
      icd11: '8A60',
      label: 'Epilepsy, unspecified (Seizure disorder)',
      category: 'chronic_ncd',
      synonyms: ['epilepsy', 'seizures', 'convulsions', 'fits'],
      gdrg: 'EPI01',
    ),
    IcdCodeEntry(
      icd10: 'N18.9',
      icd11: 'GB61',
      label: 'Chronic kidney disease, unspecified (CKD)',
      category: 'chronic_ncd',
      synonyms: ['ckd', 'chronic renal failure', 'kidney disease'],
      gdrg: 'CKD01',
    ),

    // 5. PEDIATRIC & CHILD HEALTH
    IcdCodeEntry(
      icd10: 'E43',
      icd11: '5B51',
      label: 'Severe protein-energy malnutrition (SAM / Kwashiorkor / Marasmus)',
      category: 'pediatric',
      isReportable: true,
      synonyms: ['sam', 'severe acute malnutrition', 'kwashiorkor', 'marasmus', 'wasting'],
      gdrg: 'MAL02',
    ),
    IcdCodeEntry(
      icd10: 'E44.0',
      icd11: '5B52',
      label: 'Moderate protein-energy malnutrition (MAM / Underweight child)',
      category: 'pediatric',
      synonyms: ['mam', 'moderate malnutrition', 'underweight', 'growth faltering'],
      gdrg: 'MAL03',
    ),
    IcdCodeEntry(
      icd10: 'P59.9',
      icd11: 'KA8Z',
      label: 'Neonatal jaundice, unspecified',
      category: 'pediatric',
      synonyms: ['neonatal jaundice', 'yellow baby', 'hyperbilirubinemia'],
      gdrg: 'NEO01',
    ),
    IcdCodeEntry(
      icd10: 'P36.9',
      icd11: 'KA65',
      label: 'Bacterial sepsis of newborn, unspecified (Neonatal sepsis)',
      category: 'pediatric',
      isReportable: true,
      synonyms: ['neonatal sepsis', 'febrile infant', 'hypothermia infant'],
      gdrg: 'NEO02',
    ),
    IcdCodeEntry(
      icd10: 'Z23',
      icd11: 'QC02',
      label: 'Need for immunization against combination diseases (EPI visit)',
      category: 'pediatric',
      synonyms: ['immunization', 'vaccination', 'epi', 'cwc'],
      gdrg: 'EPI01',
    ),

    // 6. TRAUMA, INJURIES & EMERGENCY
    IcdCodeEntry(
      icd10: 'T14.1',
      icd11: 'ND50',
      label: 'Minor Wound / Laceration / Soft Tissue Trauma',
      category: 'trauma_emergency',
      synonyms: ['wound', 'cut', 'laceration', 'trauma', 'bleeding wound'],
      gdrg: 'TRM01',
    ),
    IcdCodeEntry(
      icd10: 'T14.0',
      icd11: 'ND30',
      label: 'Superficial injury / Abrasion / Contusion / Bruise',
      category: 'trauma_emergency',
      synonyms: ['abrasion', 'scratch', 'contusion', 'bruise', 'blunt injury'],
      gdrg: 'TRM02',
    ),
    IcdCodeEntry(
      icd10: 'T30.0',
      icd11: 'ND90',
      label: 'Burn of unspecified body region (Thermal burn / scald)',
      category: 'trauma_emergency',
      synonyms: ['burns', 'scald', 'fire burn', 'hot water burn'],
      gdrg: 'BRN01',
    ),
    IcdCodeEntry(
      icd10: 'T63.0',
      icd11: 'NE60',
      label: 'Toxic effect of snake venom (Snake bite envenomation)',
      category: 'trauma_emergency',
      isReportable: true,
      synonyms: ['snake bite', 'envenomation', 'fang marks'],
      gdrg: 'SNK01',
    ),
    IcdCodeEntry(
      icd10: 'V89.2',
      icd11: 'PA00',
      label: 'Person injured in road traffic accident (RTA), unspecified',
      category: 'trauma_emergency',
      isReportable: true,
      synonyms: ['rta', 'motor vehicle accident', 'motorcycle accident', 'pedestrian accident'],
      gdrg: 'RTA01',
    ),
    IcdCodeEntry(
      icd10: 'S82.9',
      icd11: 'NC82',
      label: 'Fracture of lower leg (Tibia / Fibula), unspecified',
      category: 'trauma_emergency',
      synonyms: ['fracture', 'broken leg', 'broken bone'],
      gdrg: 'FRC01',
    ),
    IcdCodeEntry(
      icd10: 'K02.9',
      icd11: 'DA08.0',
      label: 'Dental caries, unspecified (Tooth decay / Toothache)',
      category: 'general',
      synonyms: ['toothache', 'dental caries', 'tooth decay'],
      gdrg: 'DNT01',
    ),
  ];

  /// Search ICD entries matching query across ICD-10, ICD-11, label and synonyms.
  static List<IcdCodeEntry> search(String query, {String? category, int limit = 50}) {
    final q = query.trim().toLowerCase();
    return entries.where((entry) {
      if (category != null && category != 'all' && entry.category != category) {
        return false;
      }
      if (q.isEmpty) return true;
      if (entry.icd10.toLowerCase().contains(q)) return true;
      if (entry.icd11.toLowerCase().contains(q)) return true;
      if (entry.label.toLowerCase().contains(q)) return true;
      for (final s in entry.synonyms) {
        if (s.toLowerCase().contains(q)) return true;
      }
      return false;
    }).take(limit).toList();
  }

  /// Locate entry by ICD-10 code (case-insensitive).
  static IcdCodeEntry? findByCode(String? code) {
    if (code == null || code.trim().isEmpty) return null;
    final c = code.trim().toLowerCase();
    for (final e in entries) {
      if (e.icd10.toLowerCase() == c || e.icd11.toLowerCase() == c) return e;
    }
    return null;
  }
}

