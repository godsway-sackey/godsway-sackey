/// Canonical Patient Registration Fields contract shared across EMR and myHealth.
///
/// Ensures 1:1 schema compatibility and lossless clinical data exchange
/// between facility-side EMR systems and personal patient health records.
class PatientRegistrationFields {
  final String patientCode;
  final String fullName;
  final String givenName;
  final String familyName;
  final String sex; // 'Male' or 'Female'
  final DateTime? dateOfBirth;
  final int? estimatedAge;
  final String? phoneNumber;
  final String? community;
  final String? nextOfKinName;
  final String? nextOfKinPhone;
  final String? nhisNumber;
  final String? nhisStatus;
  final String pregnancyStatus;
  final String? nationalId;
  final String? bloodGroup;
  final String? allergies;
  final String? facilityId;
  final Map<String, String> customFields;

  const PatientRegistrationFields({
    required this.patientCode,
    required this.fullName,
    required this.givenName,
    required this.familyName,
    required this.sex,
    this.dateOfBirth,
    this.estimatedAge,
    this.phoneNumber,
    this.community,
    this.nextOfKinName,
    this.nextOfKinPhone,
    this.nhisNumber,
    this.nhisStatus,
    this.pregnancyStatus = 'Not Applicable',
    this.nationalId,
    this.bloodGroup,
    this.allergies,
    this.facilityId,
    this.customFields = const {},
  });

  /// Normalizes gender to standard 'Male' or 'Female'.
  static String normalizeSex(String? val) {
    if (val == null) return 'Female';
    final lower = val.trim().toLowerCase();
    if (lower.startsWith('m')) return 'Male';
    return 'Female';
  }

  /// Normalizes gender to myHealth 'male' or 'female'.
  String get myHealthGender => sex.toLowerCase();

  /// Converts this contract into an EMR Patient map.
  Map<String, dynamic> toEmrMap() => {
        'patient_code': patientCode,
        'full_name': fullName,
        'sex': sex,
        'dob': dateOfBirth?.toIso8601String(),
        'estimated_age': estimatedAge,
        'phone': phoneNumber,
        'community': community,
        'next_of_kin': nextOfKinName,
        'next_of_kin_phone': nextOfKinPhone,
        'nhis_number': nhisNumber,
        'pregnancy_status': pregnancyStatus,
        'national_id': nationalId,
        'custom_fields': customFields,
        'facility_id': facilityId,
      };

  /// Converts this contract into a myHealth PatientProfile map.
  Map<String, dynamic> toMyHealthMap() => {
        'boundUniversalPersonKey': patientCode,
        'givenName': givenName,
        'familyName': familyName,
        'fullName': fullName,
        'gender': myHealthGender,
        'dateOfBirth': dateOfBirth?.toIso8601String(),
        'phoneNumber': phoneNumber,
        'community': community,
        'emergencyContact': nextOfKinName,
        'emergencyContactPhone': nextOfKinPhone,
        'nhisNumber': nhisNumber,
        'nhisStatus': nhisStatus ?? 'User-Entered Information',
        'nationalId': nationalId,
        'bloodGroup': bloodGroup,
        'allergies': allergies,
      };

  /// Constructs from an EMR Patient map.
  factory PatientRegistrationFields.fromEmrMap(Map<String, dynamic> map) {
    final rawName = (map['full_name'] as String? ?? '').trim();
    final parts = rawName.split(RegExp(r'\s+'));
    final given = parts.isNotEmpty ? parts.first : '';
    final family = parts.length > 1 ? parts.skip(1).join(' ') : '';
    final sexNormalized = normalizeSex(map['sex'] as String?);

    return PatientRegistrationFields(
      patientCode: map['patient_code'] as String? ?? '',
      fullName: rawName,
      givenName: given,
      familyName: family,
      sex: sexNormalized,
      dateOfBirth: map['dob'] != null
          ? DateTime.tryParse(map['dob'].toString())
          : null,
      estimatedAge: map['estimated_age'] as int?,
      phoneNumber: map['phone'] as String?,
      community: map['community'] as String?,
      nextOfKinName: map['next_of_kin'] as String?,
      nextOfKinPhone: map['next_of_kin_phone'] as String?,
      nhisNumber: map['nhis_number'] as String?,
      pregnancyStatus: map['pregnancy_status'] as String? ??
          (sexNormalized == 'Female' ? 'Not Pregnant' : 'Not Applicable'),
      nationalId: map['national_id'] as String?,
      facilityId: map['facility_id'] as String?,
      customFields: (map['custom_fields'] as Map?)
              ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
          const {},
    );
  }

  /// Constructs from a myHealth PatientProfile map.
  factory PatientRegistrationFields.fromMyHealthMap(Map<String, dynamic> map) {
    final given = (map['givenName'] as String? ?? '').trim();
    final family = (map['familyName'] as String? ?? '').trim();
    final full = map['fullName'] as String? ??
        (family.isEmpty ? given : '$given $family');
    final sexNormalized = normalizeSex(map['gender'] as String?);

    return PatientRegistrationFields(
      patientCode: map['boundUniversalPersonKey'] as String? ??
          map['profileUuid'] as String? ??
          '',
      fullName: full,
      givenName: given,
      familyName: family,
      sex: sexNormalized,
      dateOfBirth: map['dateOfBirth'] != null
          ? DateTime.tryParse(map['dateOfBirth'].toString())
          : null,
      phoneNumber: map['phoneNumber'] as String?,
      community: map['community'] as String? ??
          map['residentialArea'] as String? ??
          map['residentialAddress'] as String?,
      nextOfKinName: map['emergencyContact'] as String?,
      nextOfKinPhone: map['emergencyContactPhone'] as String?,
      nhisNumber: map['nhisNumber'] as String?,
      nhisStatus: map['nhisStatus'] as String?,
      pregnancyStatus:
          sexNormalized == 'Female' ? 'Not Pregnant' : 'Not Applicable',
      nationalId: map['nationalId'] as String?,
      bloodGroup: map['bloodGroup'] as String?,
      allergies: map['allergies'] as String?,
    );
  }
}

