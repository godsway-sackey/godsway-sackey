import 'package:gs_mpi/gs_mpi.dart';

import 'patient_profile.dart';

/// A linked dependant whose health vault this device manages on their behalf
/// (child, elderly parent, or another person giving consent).
///
/// This is a local family profile matching the complete patient registration
/// profile. Facility linking enables verified clinical exchange.
class MyHealthDependant {
  /// Relationship values offered by the app.
  static const List<String> relationships = [
    'Child',
    'Ward',
    'Parent',
    'Spouse',
    'Sibling',
    'Other',
  ];

  final EntityId dependantId;
  final EntityId subUniversalPersonKey;
  final String givenName;
  final String familyName;
  final String? otherNames;
  final DateTime? dateOfBirth;
  final String gender;
  final String relationship;
  final String? nationalId;
  final String? nhisNumber;
  final String? nhisStatus;
  final DateTime? nhisExpiryDate;
  final String? maritalStatus;
  final String? phoneNumber;
  final String? community;
  final String? residentialAddress;
  final String? emergencyContact;
  final String? emergencyContactPhone;
  final String? emergencyRelationship;
  final String? chronicConditions;
  final String? bloodGroup;
  final String? allergies;
  final String? notes;

  /// Local family membership is not access authority. This field is only set
  /// after a future verified guardian/subject-consent workflow completes.
  final String authorizationStatus;
  final DateTime linkedAt;
  final DateTime updatedAt;

  const MyHealthDependant({
    required this.dependantId,
    required this.subUniversalPersonKey,
    required this.givenName,
    required this.familyName,
    this.otherNames,
    this.dateOfBirth,
    this.gender = 'female',
    this.relationship = 'Child',
    this.nationalId,
    this.nhisNumber,
    this.nhisStatus,
    this.nhisExpiryDate,
    this.maritalStatus,
    this.phoneNumber,
    this.community,
    this.residentialAddress,
    this.emergencyContact,
    this.emergencyContactPhone,
    this.emergencyRelationship,
    this.chronicConditions,
    this.bloodGroup,
    this.allergies,
    this.notes,
    this.authorizationStatus = 'not_authorized',
    required this.linkedAt,
    required this.updatedAt,
  });

  /// Creates a local dependant identifier.
  factory MyHealthDependant.create({
    required String givenName,
    required String familyName,
    String? otherNames,
    String relationship = 'Child',
    String gender = 'female',
    DateTime? dateOfBirth,
    String? nationalId,
    String? nhisNumber,
    String? nhisStatus,
    DateTime? nhisExpiryDate,
    String? maritalStatus,
    String? phoneNumber,
    String? community,
    String? residentialAddress,
    String? emergencyContact,
    String? emergencyContactPhone,
    String? emergencyRelationship,
    String? chronicConditions,
    String? bloodGroup,
    String? allergies,
    String? notes,
    String authorizationStatus = 'not_authorized',
    DateTime? now,
  }) {
    final timestamp = (now ?? DateTime.now().toUtc()).toUtc();
    return MyHealthDependant(
      dependantId: EntityId.generate('DEPENDANT'),
      subUniversalPersonKey: EntityId.generate('SUB'),
      givenName: givenName,
      familyName: familyName,
      otherNames: otherNames,
      dateOfBirth: dateOfBirth,
      gender: gender.toLowerCase().startsWith('m') ? 'male' : 'female',
      relationship: relationship,
      nationalId: nationalId,
      nhisNumber: nhisNumber,
      nhisStatus: nhisStatus,
      nhisExpiryDate: nhisExpiryDate,
      maritalStatus: maritalStatus,
      phoneNumber: phoneNumber,
      community: community,
      residentialAddress: residentialAddress,
      emergencyContact: emergencyContact,
      emergencyContactPhone: emergencyContactPhone,
      emergencyRelationship: emergencyRelationship,
      chronicConditions: chronicConditions,
      bloodGroup: bloodGroup,
      allergies: allergies,
      notes: notes,
      authorizationStatus: authorizationStatus,
      linkedAt: timestamp,
      updatedAt: timestamp,
    );
  }

  String get fullName => [
        givenName,
        if (otherNames != null && otherNames!.isNotEmpty) otherNames,
        familyName
      ].whereType<String>().join(' ').trim();

  EntityId get id => dependantId;

  String? get dateOfBirthText =>
      dateOfBirth == null ? null : PatientProfile.formatDateOnly(dateOfBirth!);

  String? get nhisExpiryDateText =>
      nhisExpiryDate == null ? null : PatientProfile.formatDateOnly(nhisExpiryDate!);

  PatientProfile toProfile() {
    return PatientProfile(
      profileUuid: dependantId,
      boundUniversalPersonKey: subUniversalPersonKey,
      givenName: givenName,
      familyName: familyName,
      otherNames: otherNames,
      dateOfBirth: dateOfBirth,
      gender: gender,
      maritalStatus: maritalStatus,
      phoneNumber: phoneNumber,
      nationalId: nationalId,
      nhisNumber: nhisNumber,
      nhisStatus: nhisStatus,
      nhisExpiryDate: nhisExpiryDate,
      bloodGroup: bloodGroup,
      allergies: allergies,
      emergencyContact: emergencyContact,
      emergencyContactPhone: emergencyContactPhone,
      emergencyRelationship: emergencyRelationship,
      community: community,
      residentialAddress: residentialAddress,
      chronicConditions: chronicConditions,
      createdAt: linkedAt,
      updatedAt: updatedAt,
    );
  }

  String get ageLabel {
    final dob = dateOfBirth;
    if (dob == null) return 'Date of birth not recorded';
    final now = DateTime.now().toUtc();
    var years = now.year - dob.year;
    final hadBirthday =
        now.month > dob.month || (now.month == dob.month && now.day >= dob.day);
    if (!hadBirthday) years -= 1;
    return years <= 0 ? 'Under 1 year' : '$years years';
  }

  Map<String, dynamic> toJson() => {
    'dependantId': dependantId.value,
    'subUniversalPersonKey': subUniversalPersonKey.value,
    'givenName': givenName,
    'familyName': familyName,
    if (otherNames != null && otherNames!.isNotEmpty) 'otherNames': otherNames,
    if (dateOfBirth != null)
      'dateOfBirth': dateOfBirth!.toUtc().toIso8601String(),
    'gender': gender,
    'relationship': relationship,
    if (nationalId != null) 'nationalId': nationalId,
    if (nhisNumber != null) 'nhisNumber': nhisNumber,
    if (nhisStatus != null) 'nhisStatus': nhisStatus,
    if (nhisExpiryDate != null)
      'nhisExpiryDate': nhisExpiryDate!.toUtc().toIso8601String(),
    if (maritalStatus != null) 'maritalStatus': maritalStatus,
    if (phoneNumber != null) 'phoneNumber': phoneNumber,
    if (community != null) 'community': community,
    if (residentialAddress != null) 'residentialAddress': residentialAddress,
    if (emergencyContact != null) 'emergencyContact': emergencyContact,
    if (emergencyContactPhone != null)
      'emergencyContactPhone': emergencyContactPhone,
    if (emergencyRelationship != null)
      'emergencyRelationship': emergencyRelationship,
    if (chronicConditions != null) 'chronicConditions': chronicConditions,
    if (bloodGroup != null) 'bloodGroup': bloodGroup,
    if (allergies != null) 'allergies': allergies,
    if (notes != null) 'notes': notes,
    'authorizationStatus': authorizationStatus,
    'linkedAt': linkedAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory MyHealthDependant.fromJson(Map<String, dynamic> json) {
    return MyHealthDependant(
      dependantId: EntityId(json['dependantId'] as String),
      subUniversalPersonKey: EntityId(json['subUniversalPersonKey'] as String),
      givenName: json['givenName'] as String? ?? '',
      familyName: json['familyName'] as String? ?? '',
      otherNames: json['otherNames'] as String?,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'] as String).toUtc()
          : null,
      gender: (json['gender'] as String? ?? 'female')
              .toLowerCase()
              .startsWith('m')
          ? 'male'
          : 'female',
      relationship: json['relationship'] as String? ?? 'Child',
      nationalId: json['nationalId'] as String?,
      nhisNumber: json['nhisNumber'] as String?,
      nhisStatus: json['nhisStatus'] as String?,
      nhisExpiryDate: json['nhisExpiryDate'] != null
          ? DateTime.parse(json['nhisExpiryDate'] as String).toUtc()
          : null,
      maritalStatus: json['maritalStatus'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      community: json['community'] as String?,
      residentialAddress: json['residentialAddress'] as String?,
      emergencyContact: json['emergencyContact'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      emergencyRelationship: json['emergencyRelationship'] as String?,
      chronicConditions: json['chronicConditions'] as String?,
      bloodGroup: json['bloodGroup'] as String?,
      allergies: json['allergies'] as String?,
      notes: json['notes'] as String?,
      authorizationStatus:
          json['authorizationStatus'] as String? ?? 'not_authorized',
      linkedAt: DateTime.parse(json['linkedAt'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    );
  }
}

/// A trusted person myHealth may contact (or who may be shown to a responder)
/// in an emergency.
class EmergencyContact {
  final EntityId id;
  final String name;
  final String relationship;
  final String phoneNumber;
  final bool isPrimary;
  final DateTime createdAt;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    this.isPrimary = false,
    required this.createdAt,
  });

  factory EmergencyContact.create({
    required String name,
    required String relationship,
    required String phoneNumber,
    bool isPrimary = false,
    DateTime? now,
  }) {
    return EmergencyContact(
      id: EntityId.generate('EMERGENCY-CONTACT'),
      name: name,
      relationship: relationship,
      phoneNumber: phoneNumber,
      isPrimary: isPrimary,
      createdAt: (now ?? DateTime.now().toUtc()).toUtc(),
    );
  }

  /// Single-line summary used on the emergency card and in SMS payloads.
  String get smsLine => '$name ($relationship) $phoneNumber';

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'name': name,
    'relationship': relationship,
    'phoneNumber': phoneNumber,
    'isPrimary': isPrimary,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: EntityId(json['id'] as String),
      name: json['name'] as String? ?? '',
      relationship: json['relationship'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      isPrimary: json['isPrimary'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
    );
  }
}
