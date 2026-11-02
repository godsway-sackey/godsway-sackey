import 'package:meta/meta.dart';
import 'package:gs_domain_common/gs_domain_common.dart';
import 'package:gs_patient_identity/gs_patient_identity.dart';

@immutable
class GhanaCodePreset {
  final String code;
  final String label;
  final String? description;

  const GhanaCodePreset({
    required this.code,
    required this.label,
    this.description,
  });
}

abstract final class GhanaEducationCodes {
  static const none = GhanaCodePreset(
    code: 'GHA-EDU-00',
    label: 'None / Never attended',
    description: 'No formal schooling',
  );
  static const primary = GhanaCodePreset(
    code: 'GHA-EDU-01',
    label: 'Primary / Basic (P1–P6)',
    description: 'Primary school level education',
  );
  static const jhs = GhanaCodePreset(
    code: 'GHA-EDU-02',
    label: 'Junior High School (JHS 1–3 / Middle School)',
    description: 'Junior High School or Middle School Leaving Certificate',
  );
  static const shs = GhanaCodePreset(
    code: 'GHA-EDU-03',
    label: 'Senior High School (SHS / SSS / Vocational)',
    description: 'Senior High School, Secondary, Technical or Vocational',
  );
  static const tertiary = GhanaCodePreset(
    code: 'GHA-EDU-04',
    label: 'Tertiary (University / Nursing / College / Poly)',
    description: 'Post-secondary tertiary institution or degree',
  );
  static const other = GhanaCodePreset(
    code: 'GHA-EDU-OTH',
    label: 'Other (Specify below)',
    description: 'Non-formal, adult literacy, or specialized training',
  );

  static const List<GhanaCodePreset> presets = [
    none,
    primary,
    jhs,
    shs,
    tertiary,
    other,
  ];

  static GhanaCodePreset? fromCode(String? code) {
    if (code == null) return null;
    for (final p in presets) {
      if (p.code == code) return p;
    }
    return null;
  }
}

abstract final class GhanaOccupationCodes {
  static const subsistenceFarmer = GhanaCodePreset(
    code: 'ISCO-6111-GH',
    label: 'Subsistence / Smallholder Farmer (Crops)',
    description:
        'Growing cassava, maize, yam, vegetables for household & local sale',
  );
  static const cashCropFarmer = GhanaCodePreset(
    code: 'ISCO-6112-GH',
    label: 'Cash Crop / Tree Crop Farmer (Cocoa/Cashew/Oil Palm)',
    description: 'Commercial tree crop farming',
  );
  static const livestockFarmer = GhanaCodePreset(
    code: 'ISCO-6121-GH',
    label: 'Livestock / Poultry Farmer',
    description: 'Rearing cattle, sheep, goats, poultry, pigs',
  );
  static const pettyTrader = GhanaCodePreset(
    code: 'ISCO-5211-GH',
    label: 'Market / Stall / Street Food Vendor',
    description:
        'Retail trading in market stalls, tabletop sales, or cooked food',
  );
  static const artisan = GhanaCodePreset(
    code: 'ISCO-7531-GH',
    label: 'Artisan / Seamstress / Tailor / Mason / Carpenter',
    description: 'Skilled craft trade and construction work',
  );
  static const driverRider = GhanaCodePreset(
    code: 'ISCO-8322-GH',
    label: 'Commercial Driver / Moto / Okada / Pragya Rider',
    description: 'Trotro driver, taxi driver, motorcycle/tricycle operator',
  );
  static const student = GhanaCodePreset(
    code: 'ISCO-9999-STU',
    label: 'Student / Pupil / Apprentice',
    description: 'Currently enrolled in school or informal apprenticeship',
  );
  static const infantChild = GhanaCodePreset(
    code: 'ISCO-0000-INFANT',
    label: 'Not applicable (Infant / Child under 5)',
    description: 'Child under 5 years of age',
  );
  static const unemployed = GhanaCodePreset(
    code: 'ISCO-9998-UNE',
    label: 'Unemployed / Homemaker',
    description: 'Home caring, unpaid domestic work, or seeking employment',
  );
  static const other = GhanaCodePreset(
    code: 'ISCO-OTH-GH',
    label: 'Other Occupation (Specify below)',
    description: 'Other trade or professional occupation',
  );

  static const List<GhanaCodePreset> presets = [
    subsistenceFarmer,
    pettyTrader,
    artisan,
    driverRider,
    cashCropFarmer,
    livestockFarmer,
    student,
    infantChild,
    unemployed,
    other,
  ];

  static GhanaCodePreset? fromCode(String? code) {
    if (code == null) return null;
    for (final p in presets) {
      if (p.code == code) return p;
    }
    return null;
  }
}

@immutable
class Patient {
  final String id;
  final String folderNumber;
  final String fullName;
  final String dateOfBirth; // YYYY-MM-DD
  final String sex; // 'Female' | 'Male'
  final String maritalStatus; // 'Single' | 'Married' | 'Divorced' | 'Widowed' | 'Not recorded'
  final String education;
  final String? educationCode;
  final String? educationStatus; // 'COMPLETED' | 'ATTENDED' | 'CURRENT'
  final String? educationSpecified;
  final String occupation;
  final String? occupationCode;
  final String? occupationSpecified;
  final String? phone;
  final String? community;
  final String sponsorType; // 'NONE' | 'NHIS'
  final String? nhisNumber;
  final String? nhisExpiryDate;
  final bool isExternalFacilityPatient;
  final String? externalFacilityId;
  final String? externalFacilityName;
  final String? bloodGroup;
  final String? allergies;
  final String? mpiId;
  final String? ghanaCard;
  final String? nextOfKinName;
  final String? nextOfKinPatientId;
  final String? nextOfKinPhone;
  final String? nextOfKinRelationship;
  final int? folderSerial;
  final int? folderYear;
  final DateTime createdAt;
  final String createdBy;
  final IdentityProvenance provenance;

  const Patient({
    required this.id,
    required this.folderNumber,
    required this.fullName,
    required this.dateOfBirth,
    required this.sex,
    this.maritalStatus = 'Single',
    required this.education,
    this.educationCode,
    this.educationStatus = 'COMPLETED',
    this.educationSpecified,
    required this.occupation,
    this.occupationCode,
    this.occupationSpecified,
    this.phone,
    this.community,
    this.sponsorType = 'NONE',
    this.nhisNumber,
    this.nhisExpiryDate,
    this.isExternalFacilityPatient = false,
    this.externalFacilityId,
    this.externalFacilityName,
    this.bloodGroup,
    this.allergies,
    this.mpiId,
    this.ghanaCard,
    this.nextOfKinName,
    this.nextOfKinPatientId,
    this.nextOfKinPhone,
    this.nextOfKinRelationship,
    this.folderSerial,
    this.folderYear,
    required this.createdAt,
    required this.createdBy,
    this.provenance = const IdentityProvenance(),
  });

  Patient copyWith({
    String? id,
    String? folderNumber,
    String? fullName,
    String? dateOfBirth,
    String? sex,
    String? maritalStatus,
    String? education,
    String? educationCode,
    String? educationStatus,
    String? educationSpecified,
    String? occupation,
    String? occupationCode,
    String? occupationSpecified,
    String? phone,
    String? community,
    String? sponsorType,
    String? nhisNumber,
    String? nhisExpiryDate,
    bool? isExternalFacilityPatient,
    String? externalFacilityId,
    String? externalFacilityName,
    String? bloodGroup,
    String? allergies,
    String? mpiId,
    String? ghanaCard,
    String? nextOfKinName,
    String? nextOfKinPatientId,
    String? nextOfKinPhone,
    String? nextOfKinRelationship,
    int? folderSerial,
    int? folderYear,
    DateTime? createdAt,
    String? createdBy,
    IdentityProvenance? provenance,
  }) {
    return Patient(
      id: id ?? this.id,
      folderNumber: folderNumber ?? this.folderNumber,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      sex: sex ?? this.sex,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      education: education ?? this.education,
      educationCode: educationCode ?? this.educationCode,
      educationStatus: educationStatus ?? this.educationStatus,
      educationSpecified: educationSpecified ?? this.educationSpecified,
      occupation: occupation ?? this.occupation,
      occupationCode: occupationCode ?? this.occupationCode,
      occupationSpecified: occupationSpecified ?? this.occupationSpecified,
      phone: phone ?? this.phone,
      community: community ?? this.community,
      sponsorType: sponsorType ?? this.sponsorType,
      nhisNumber: nhisNumber ?? this.nhisNumber,
      nhisExpiryDate: nhisExpiryDate ?? this.nhisExpiryDate,
      isExternalFacilityPatient:
          isExternalFacilityPatient ?? this.isExternalFacilityPatient,
      externalFacilityId: externalFacilityId ?? this.externalFacilityId,
      externalFacilityName: externalFacilityName ?? this.externalFacilityName,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      mpiId: mpiId ?? this.mpiId,
      ghanaCard: ghanaCard ?? this.ghanaCard,
      nextOfKinName: nextOfKinName ?? this.nextOfKinName,
      nextOfKinPatientId: nextOfKinPatientId ?? this.nextOfKinPatientId,
      nextOfKinPhone: nextOfKinPhone ?? this.nextOfKinPhone,
      nextOfKinRelationship:
          nextOfKinRelationship ?? this.nextOfKinRelationship,
      folderSerial: folderSerial ?? this.folderSerial,
      folderYear: folderYear ?? this.folderYear,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      provenance: provenance ?? this.provenance,
    );
  }

  int get ageYears {
    final dob = DateTime.tryParse(dateOfBirth);
    if (dob == null) return 0;
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age < 0 ? 0 : age;
  }

  int get age => ageYears;
  bool get isFemale => sex.toLowerCase() == 'female';
  bool get isMale => sex.toLowerCase() == 'male';

  int get ageMonths {
    final dob = DateTime.tryParse(dateOfBirth);
    if (dob == null) return 0;
    final now = DateTime.now();
    return (now.year - dob.year) * 12 + now.month - dob.month;
  }

  int get ageDays {
    final dob = DateTime.tryParse(dateOfBirth);
    if (dob == null) return 0;
    return DateTime.now().difference(dob).inDays;
  }

  String get formattedAge {
    if (ageYears > 0) return '$ageYears yrs';
    if (ageMonths > 0) return '$ageMonths mos';
    return '$ageDays days';
  }

  EntityId get universalPersonKey => EntityId(id);
  String get shortCode => MpiIdentityFormat.shortCode(universalPersonKey);
  String get maskedShortCode => MpiIdentityFormat.maskShortCode(shortCode);

  MpiPatientIdentity toMpiIdentity({
    required String facilityId,
  }) {
    final nameParts = fullName.trim().split(RegExp(r'\s+'));
    final given = nameParts.isNotEmpty ? nameParts.first : fullName;
    final family = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    return MpiPatientIdentity(
      universalPersonKey: universalPersonKey,
      nationalId: ghanaCard ?? nhisNumber,
      givenName: given,
      familyName: family,
      dateOfBirth: DateTime.tryParse(dateOfBirth),
      gender: sex.toLowerCase().startsWith('f')
          ? 'female'
          : 'male',
      phoneNumber: phone,
      provenance: provenance,
      localFacilityIdentifiers: {
        facilityId: folderNumber,
      },
    );
  }

  static Patient? findDuplicate(
    List<Patient> existingList, {
    required String fullName,
    required String dateOfBirth,
  }) {
    final normName = fullName.trim().toLowerCase();
    final normDob = dateOfBirth.trim();
    for (final p in existingList) {
      if (p.fullName.trim().toLowerCase() == normName &&
          p.dateOfBirth.trim() == normDob) {
        return p;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'folderNumber': folderNumber,
    'fullName': fullName,
    'dateOfBirth': dateOfBirth,
    'sex': sex,
    'maritalStatus': maritalStatus,
    'education': education,
    if (educationCode != null) 'educationCode': educationCode,
    if (educationStatus != null) 'educationStatus': educationStatus,
    if (educationSpecified != null) 'educationSpecified': educationSpecified,
    'occupation': occupation,
    if (occupationCode != null) 'occupationCode': occupationCode,
    if (occupationSpecified != null) 'occupationSpecified': occupationSpecified,
    if (phone != null) 'phone': phone,
    if (community != null) 'community': community,
    'sponsorType': sponsorType,
    if (nhisNumber != null) 'nhisNumber': nhisNumber,
    if (nhisExpiryDate != null) 'nhisExpiryDate': nhisExpiryDate,
    'isExternalFacilityPatient': isExternalFacilityPatient,
    if (externalFacilityId != null) 'externalFacilityId': externalFacilityId,
    if (externalFacilityName != null)
      'externalFacilityName': externalFacilityName,
    if (bloodGroup != null) 'bloodGroup': bloodGroup,
    if (allergies != null) 'allergies': allergies,
    if (mpiId != null) 'mpiId': mpiId,
    if (ghanaCard != null) 'ghanaCard': ghanaCard,
    if (nextOfKinName != null) 'nextOfKinName': nextOfKinName,
    if (nextOfKinPatientId != null) 'nextOfKinPatientId': nextOfKinPatientId,
    if (nextOfKinPhone != null) 'nextOfKinPhone': nextOfKinPhone,
    if (nextOfKinRelationship != null)
      'nextOfKinRelationship': nextOfKinRelationship,
    if (folderSerial != null) 'folderSerial': folderSerial,
    if (folderYear != null) 'folderYear': folderYear,
    'createdAt': createdAt.toIso8601String(),
    'createdBy': createdBy,
    'provenance': provenance.toJson(),
  };

  factory Patient.fromJson(Map<String, dynamic> json) => Patient(
    id: json['id'] as String,
    folderNumber:
        json['folderNumber'] as String? ??
        json['patientId'] as String? ??
        'CHPS-00000',
    fullName: json['fullName'] as String,
    dateOfBirth:
        json['dateOfBirth'] as String? ??
        json['dob'] as String? ??
        '2000-01-01',
    sex: json['sex'] as String? ?? 'Not recorded',
    maritalStatus: json['maritalStatus'] as String? ?? 'Not recorded',
    education: json['education'] as String? ?? 'Not recorded',
    educationCode: json['educationCode'] as String?,
    educationStatus: json['educationStatus'] as String?,
    educationSpecified: json['educationSpecified'] as String?,
    occupation: json['occupation'] as String? ?? 'Not recorded',
    occupationCode: json['occupationCode'] as String?,
    occupationSpecified: json['occupationSpecified'] as String?,
    phone: json['phone'] as String?,
    community: json['community'] as String?,
    sponsorType: json['sponsorType'] as String? ?? 'NONE',
    nhisNumber: json['nhisNumber'] as String? ?? json['insuranceNo'] as String?,
    nhisExpiryDate:
        json['nhisExpiryDate'] as String? ?? json['insuranceExpiryDate'] as String?,
    isExternalFacilityPatient:
        json['isExternalFacilityPatient'] as bool? ?? false,
    externalFacilityId: json['externalFacilityId'] as String?,
    externalFacilityName: json['externalFacilityName'] as String?,
    bloodGroup: json['bloodGroup'] as String?,
    allergies: json['allergies'] as String?,
    mpiId: json['mpiId'] as String? ?? json['mpi_id'] as String?,
    ghanaCard:
        json['ghanaCard'] as String? ?? json['ghana_card_or_ecowas'] as String?,
    nextOfKinName: json['nextOfKinName'] as String?,
    nextOfKinPatientId: json['nextOfKinPatientId'] as String?,
    nextOfKinPhone: json['nextOfKinPhone'] as String?,
    nextOfKinRelationship: json['nextOfKinRelationship'] as String?,
    folderSerial: json['folderSerial'] as int? ?? json['folder_serial'] as int?,
    folderYear:
        json['folderYear'] as int? ?? json['folder_registration_year'] as int?,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    createdBy: json['createdBy'] as String? ?? 'system',
    provenance: json['provenance'] is Map<String, dynamic>
        ? IdentityProvenance.fromJson(
            json['provenance'] as Map<String, dynamic>,
          )
        : const IdentityProvenance(),
  );
}
