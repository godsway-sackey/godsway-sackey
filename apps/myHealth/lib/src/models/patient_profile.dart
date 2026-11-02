import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:gs_mpi/gs_mpi.dart';

/// The single master patient profile stored on this myHealth device.
///
/// The profile is identified by an automatically assigned RFC 4122 v4 UUID
/// ([EntityId.generate]) so it can be linked across ClinicOS/DiagnosticsOS/
/// PharmacyOS without ever being treated as the institutional clinical record.
///
/// Only the fields the patient selects are ever included in a share payload
/// (see [toShareableJson]). Facility-originated identity (if a ClinicOS user
/// later binds this profile via the MPI) is kept separate in
/// [boundUniversalPersonKey].
class PatientProfile {
  /// Shareable detail keys (least-data selection).
  static const String fieldGivenName = 'givenName';
  static const String fieldFamilyName = 'familyName';
  static const String fieldOtherNames = 'otherNames';
  static const String fieldDateOfBirth = 'dateOfBirth';
  static const String fieldGender = 'gender';
  static const String fieldPhoneNumber = 'phoneNumber';
  static const String fieldNationalId = 'nationalId';
  static const String fieldNhisNumber = 'nhisNumber';
  static const String fieldNhisStatus = 'nhisStatus';
  static const String fieldNhisExpiryDate = 'nhisExpiryDate';
  static const String fieldBloodGroup = 'bloodGroup';
  static const String fieldAllergies = 'allergies';
  static const String fieldEmergencyContact = 'emergencyContact';
  static const String fieldEmergencyContactPhone = 'emergencyContactPhone';
  static const String fieldEmergencyRelationship = 'emergencyRelationship';
  static const String fieldResidentialArea = 'residentialArea';
  static const String fieldRegion = 'region';
  static const String fieldDistrict = 'district';
  static const String fieldCommunity = 'community';
  static const String fieldResidentialAddress = 'residentialAddress';
  static const String fieldChronicConditions = 'chronicConditions';
  static const String fieldCurrentMedications = 'currentMedications';
  static const String fieldMaritalStatus = 'maritalStatus';

  /// All shareable profile detail keys a patient may select.
  static final Set<String> shareableFields = {
    fieldGivenName,
    fieldFamilyName,
    fieldOtherNames,
    fieldDateOfBirth,
    fieldGender,
    fieldMaritalStatus,
    fieldPhoneNumber,
    fieldNationalId,
    fieldNhisNumber,
    fieldNhisStatus,
    fieldNhisExpiryDate,
    fieldBloodGroup,
    fieldAllergies,
    fieldEmergencyContact,
    fieldEmergencyContactPhone,
    fieldEmergencyRelationship,
    fieldResidentialArea,
    fieldRegion,
    fieldDistrict,
    fieldCommunity,
    fieldResidentialAddress,
    fieldChronicConditions,
    fieldCurrentMedications,
  };

  /// Gender values displayed to the patient (strictly Male and Female).
  static final Set<String> genders = {'female', 'male'};

  /// Basic blood group values the patient may record.
  static final Set<String> bloodGroups = {
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Unknown',
  };

  /// Automatically assigned master patient profile UUID.
  final EntityId profileUuid;

  /// Optional MPI universal person key once a ClinicOS user has bound/claimed
  /// this profile. Never shared back to a facility in share payloads.
  final EntityId? boundUniversalPersonKey;

  final String givenName;
  final String familyName;
  final String? otherNames;
  final DateTime? dateOfBirth;
  final String gender; // 'female' | 'male'
  final String? maritalStatus;
  final String? phoneNumber;
  final String? nationalId;
  final String? nhisNumber;
  final String? nhisStatus; // 'Verified Active' | 'Verified Inactive/Expired' | 'User-Entered Information' | 'Not Checked'
  final DateTime? nhisExpiryDate;
  final String? bloodGroup;
  final String? allergies;
  final String? emergencyContact;
  final String? emergencyContactPhone;
  final String? emergencyRelationship;
  final String? residentialArea;
  final String? region;
  final String? district;
  final String? community;
  final String? residentialAddress;
  final String? chronicConditions;
  final String? currentMedications;
  final String? pinHash;
  final String? pinSalt;
  final String? avatarPreset;
  final String? avatarBase64;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PatientProfile({
    required this.profileUuid,
    this.boundUniversalPersonKey,
    required this.givenName,
    required this.familyName,
    this.otherNames,
    this.dateOfBirth,
    this.gender = 'female',
    this.maritalStatus,
    this.phoneNumber,
    this.nationalId,
    this.nhisNumber,
    this.nhisStatus,
    this.nhisExpiryDate,
    this.bloodGroup,
    this.allergies,
    this.emergencyContact,
    this.emergencyContactPhone,
    this.emergencyRelationship,
    this.residentialArea,
    this.region,
    this.district,
    this.community,
    this.residentialAddress,
    this.chronicConditions,
    this.currentMedications,
    this.pinHash,
    this.pinSalt,
    this.avatarPreset,
    this.avatarBase64,
    required this.createdAt,
    required this.updatedAt,
  });

  String get fullName => [givenName, if (otherNames != null && otherNames!.isNotEmpty) otherNames, familyName].whereType<String>().join(' ').trim();

  /// Profile date-of-birth as a YYYY-MM-DD string (or null when not recorded).
  String? get dateOfBirthText =>
      dateOfBirth == null ? null : PatientProfile.formatDateOnly(dateOfBirth!);

  /// NHIS expiry date as a YYYY-MM-DD string (or null when not recorded).
  String? get nhisExpiryDateText =>
      nhisExpiryDate == null ? null : PatientProfile.formatDateOnly(nhisExpiryDate!);

  /// Hash a 6-digit PIN with salt using SHA-256.
  static String hashPin(String pin, String salt) {
    return sha256.convert(utf8.encode('$salt:$pin')).toString();
  }

  /// Verifies a candidate PIN against this profile's credentials.
  bool verifyPin(String candidatePin) {
    if (pinHash == null || pinSalt == null) return true;
    return pinHash == hashPin(candidatePin, pinSalt!);
  }

  /// Parses a user-entered date (DD-MM-YYYY or legacy YYYY-MM-DD), returning null when unparsable.
  static DateTime? parseDateOnly(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final parts = text.split(RegExp(r'[-/]'));
    if (parts.length != 3) return null;
    if (parts[0].length == 4) {
      // YYYY-MM-DD
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final day = int.tryParse(parts[2]);
      if (year == null || month == null || day == null) return null;
      if (month < 1 || month > 12 || day < 1 || day > 31) return null;
      return DateTime.utc(year, month, day);
    } else {
      // DD-MM-YYYY
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);
      if (year == null || month == null || day == null) return null;
      if (month < 1 || month > 12 || day < 1 || day > 31) return null;
      return DateTime.utc(year, month, day);
    }
  }

  /// Formats a date as DD-MM-YYYY (UTC day value).
  static String formatDateOnly(DateTime date) {
    final d = date.toUtc();
    return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year.toString().padLeft(4, '0')}';
  }

  Map<String, dynamic> toJson() => {
    'profileUuid': profileUuid.value,
    if (boundUniversalPersonKey != null)
      'boundUniversalPersonKey': boundUniversalPersonKey!.value,
    'givenName': givenName,
    'familyName': familyName,
    if (otherNames != null && otherNames!.isNotEmpty) 'otherNames': otherNames,
    if (dateOfBirth != null)
      'dateOfBirth': dateOfBirth!.toUtc().toIso8601String(),
    'gender': gender,
    if (maritalStatus != null) 'maritalStatus': maritalStatus,
    if (phoneNumber != null) 'phoneNumber': phoneNumber,
    if (nationalId != null) 'nationalId': nationalId,
    if (nhisNumber != null) 'nhisNumber': nhisNumber,
    if (nhisStatus != null) 'nhisStatus': nhisStatus,
    if (nhisExpiryDate != null)
      'nhisExpiryDate': nhisExpiryDate!.toUtc().toIso8601String(),
    if (bloodGroup != null) 'bloodGroup': bloodGroup,
    if (allergies != null) 'allergies': allergies,
    if (emergencyContact != null) 'emergencyContact': emergencyContact,
    if (emergencyContactPhone != null)
      'emergencyContactPhone': emergencyContactPhone,
    if (emergencyRelationship != null)
      'emergencyRelationship': emergencyRelationship,
    if (residentialArea != null) 'residentialArea': residentialArea,
    if (region != null) 'region': region,
    if (district != null) 'district': district,
    if (community != null) 'community': community,
    if (residentialAddress != null) 'residentialAddress': residentialAddress,
    if (chronicConditions != null) 'chronicConditions': chronicConditions,
    if (currentMedications != null) 'currentMedications': currentMedications,
    if (pinHash != null) 'pinHash': pinHash,
    if (pinSalt != null) 'pinSalt': pinSalt,
    if (avatarPreset != null) 'avatarPreset': avatarPreset,
    if (avatarBase64 != null) 'avatarBase64': avatarBase64,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory PatientProfile.fromJson(Map<String, dynamic> json) {
    return PatientProfile(
      profileUuid: EntityId(json['profileUuid'] as String),
      boundUniversalPersonKey: json['boundUniversalPersonKey'] != null
          ? EntityId(json['boundUniversalPersonKey'] as String)
          : null,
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
      maritalStatus: json['maritalStatus'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      nationalId: json['nationalId'] as String?,
      nhisNumber: json['nhisNumber'] as String?,
      nhisStatus: json['nhisStatus'] as String?,
      nhisExpiryDate: json['nhisExpiryDate'] != null
          ? DateTime.parse(json['nhisExpiryDate'] as String).toUtc()
          : null,
      bloodGroup: json['bloodGroup'] as String?,
      allergies: json['allergies'] as String?,
      emergencyContact: json['emergencyContact'] as String?,
      emergencyContactPhone: json['emergencyContactPhone'] as String?,
      emergencyRelationship: json['emergencyRelationship'] as String?,
      residentialArea: json['residentialArea'] as String?,
      region: json['region'] as String?,
      district: json['district'] as String?,
      community: json['community'] as String?,
      residentialAddress: json['residentialAddress'] as String?,
      chronicConditions: json['chronicConditions'] as String?,
      currentMedications: json['currentMedications'] as String?,
      pinHash: json['pinHash'] as String?,
      pinSalt: json['pinSalt'] as String?,
      avatarPreset: json['avatarPreset'] as String?,
      avatarBase64: json['avatarBase64'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    );
  }

  /// Least-data projection for sharing with a ClinicOS user.
  Map<String, dynamic> toShareableJson(Set<String> fields) => {
    'profileUuid': profileUuid.value,
    if (fields.contains(fieldGivenName) && givenName.isNotEmpty)
      'givenName': givenName,
    if (fields.contains(fieldFamilyName) && familyName.isNotEmpty)
      'familyName': familyName,
    if (fields.contains(fieldOtherNames) && otherNames != null && otherNames!.isNotEmpty)
      'otherNames': otherNames,
    if (fields.contains(fieldDateOfBirth) && dateOfBirth != null)
      'dateOfBirth': dateOfBirth!.toUtc().toIso8601String(),
    if (fields.contains(fieldGender) && genders.contains(gender))
      'gender': gender,
    if (fields.contains(fieldMaritalStatus) && maritalStatus != null)
      'maritalStatus': maritalStatus,
    if (fields.contains(fieldPhoneNumber) &&
        phoneNumber != null &&
        phoneNumber!.isNotEmpty)
      'phoneNumber': phoneNumber,
    if (fields.contains(fieldNationalId) &&
        nationalId != null &&
        nationalId!.isNotEmpty)
      'nationalId': nationalId,
    if (fields.contains(fieldNhisNumber) &&
        nhisNumber != null &&
        nhisNumber!.isNotEmpty)
      'nhisNumber': nhisNumber,
    if (fields.contains(fieldNhisStatus) &&
        nhisStatus != null &&
        nhisStatus!.isNotEmpty)
      'nhisStatus': nhisStatus,
    if (fields.contains(fieldNhisExpiryDate) && nhisExpiryDate != null)
      'nhisExpiryDate': nhisExpiryDate!.toUtc().toIso8601String(),
    if (fields.contains(fieldBloodGroup) &&
        bloodGroup != null &&
        bloodGroup != 'Unknown')
      'bloodGroup': bloodGroup,
    if (fields.contains(fieldAllergies) &&
        allergies != null &&
        allergies!.isNotEmpty)
      'allergies': allergies,
    if (fields.contains(fieldEmergencyContact) &&
        emergencyContact != null &&
        emergencyContact!.isNotEmpty)
      'emergencyContact': emergencyContact,
    if (fields.contains(fieldEmergencyContactPhone) &&
        emergencyContactPhone != null &&
        emergencyContactPhone!.isNotEmpty)
      'emergencyContactPhone': emergencyContactPhone,
    if (fields.contains(fieldEmergencyRelationship) &&
        emergencyRelationship != null &&
        emergencyRelationship!.isNotEmpty)
      'emergencyRelationship': emergencyRelationship,
    if (fields.contains(fieldResidentialArea) &&
        residentialArea != null &&
        residentialArea!.isNotEmpty)
      'residentialArea': residentialArea,
    if (fields.contains(fieldRegion) &&
        region != null &&
        region!.isNotEmpty)
      'region': region,
    if (fields.contains(fieldDistrict) &&
        district != null &&
        district!.isNotEmpty)
      'district': district,
    if (fields.contains(fieldCommunity) &&
        community != null &&
        community!.isNotEmpty)
      'community': community,
    if (fields.contains(fieldResidentialAddress) &&
        residentialAddress != null &&
        residentialAddress!.isNotEmpty)
      'residentialAddress': residentialAddress,
    if (fields.contains(fieldChronicConditions) &&
        chronicConditions != null &&
        chronicConditions!.isNotEmpty)
      'chronicConditions': chronicConditions,
    if (fields.contains(fieldCurrentMedications) &&
        currentMedications != null &&
        currentMedications!.isNotEmpty)
      'currentMedications': currentMedications,
  };
}
