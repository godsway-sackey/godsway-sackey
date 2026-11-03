import 'package:uuid/uuid.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

/// Facility setup information.
class Facility {
  final String id;
  final String name;
  final String type; // Facility type configured by the user
  final String? ownership; // Government, CHAG, Private, NGO
  final String region; // Region / Province / State
  final String district; // District / County / Municipality
  final String? subDistrict; // Sub-district / Zone
  final int reportingYear;
  final String? inCharge;
  final String facilityCode; // 2 characters (e.g. AB)
  final String regionCode; // 2 characters (e.g. GA)
  final String currency; // selected local currency
  final String insuranceScheme; // optional coverage scheme

  Facility({
    String? id,
    required this.name,
    required this.type,
    this.ownership = 'Government',
    required this.region,
    required this.district,
    this.subDistrict,
    int? reportingYear,
    this.inCharge,
    required this.facilityCode,
    required this.regionCode,
    this.currency = 'Local',
    this.insuranceScheme = 'General',
  })  : id = id ?? newId(),
        reportingYear = reportingYear ?? DateTime.now().year;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'ownership': ownership,
        'region': region,
        'district': district,
        'sub_district': subDistrict,
        'reporting_year': reportingYear,
        'in_charge': inCharge,
        'facility_code': facilityCode,
        'region_code': regionCode,
        'currency': currency,
        'insurance_scheme': insuranceScheme,
      };

  factory Facility.fromMap(Map<String, dynamic> m) => Facility(
        id: m['id'] as String? ?? 'fac_default',
        name: m['name'] as String? ?? 'Demo Health Centre',
        type: m['type'] as String? ?? 'Health Centre',
        ownership: m['ownership'] as String? ?? 'Government',
        region: m['region'] as String? ?? 'Demo Region',
        district: m['district'] as String? ?? 'Demo District',
        subDistrict: m['sub_district'] as String? ?? 'Demo Area',
        reportingYear: m['reporting_year'] as int? ?? DateTime.now().year,
        inCharge: m['in_charge'] as String? ?? 'Principal CHO',
        facilityCode: m['facility_code'] as String? ?? 'DM',
        regionCode: m['region_code'] as String? ?? 'ZZ',
        currency: m['currency'] as String? ?? 'Local',
        insuranceScheme: m['insurance_scheme'] as String? ?? 'General',
      );

  Facility copyWith({
    String? name,
    String? type,
    String? ownership,
    String? region,
    String? district,
    String? subDistrict,
    int? reportingYear,
    String? inCharge,
    String? facilityCode,
    String? regionCode,
    String? currency,
    String? insuranceScheme,
  }) =>
      Facility(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        ownership: ownership ?? this.ownership,
        region: region ?? this.region,
        district: district ?? this.district,
        subDistrict: subDistrict ?? this.subDistrict,
        reportingYear: reportingYear ?? this.reportingYear,
        inCharge: inCharge ?? this.inCharge,
        facilityCode: facilityCode ?? this.facilityCode,
        regionCode: regionCode ?? this.regionCode,
        currency: currency ?? this.currency,
        insuranceScheme: insuranceScheme ?? this.insuranceScheme,
      );
}

/// Facility staff roles for clinic and health-centre use.
enum UserRole {
  admin, // Administrator (In-Charge / HIO)
  nurseMidwife, // Nurse / Midwife
  cho, // Community Health Officer (CHO)
  diseaseControl, // Disease Control Officer
  pharmacist, // Pharmacist / Dispenser
  supervisor, // Supervisor (read-only)
}

extension UserRoleExtension on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Administrator (In-Charge / HIO)';
      case UserRole.nurseMidwife:
        return 'Nurse / Midwife';
      case UserRole.cho:
        return 'Community Health Officer (CHO)';
      case UserRole.diseaseControl:
        return 'Disease Control Officer';
      case UserRole.pharmacist:
        return 'Pharmacist / Dispenser';
      case UserRole.supervisor:
        return 'Supervisor (Read-only)';
    }
  }

  bool get isReadOnly => this == UserRole.supervisor;

  static UserRole fromCode(String code) {
    return UserRole.values.firstWhere(
      (r) => r.name == code || r.label == code,
      orElse: () => UserRole.cho,
    );
  }
}

class User {
  final String id;
  final String username;
  final String fullName;
  final UserRole role;
  final String pinHash;
  final String? facilityId;

  User({
    String? id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.pinHash,
    this.facilityId,
  }) : id = id ?? newId();

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'full_name': fullName,
        'role': role.name,
        'pin_hash': pinHash,
        'facility_id': facilityId,
      };

  factory User.fromMap(Map<String, dynamic> m) => User(
        id: m['id'] as String? ?? newId(),
        username: m['username'] as String? ?? 'admin',
        fullName: m['full_name'] as String? ?? 'Administrator',
        role: UserRoleExtension.fromCode(m['role'] as String? ?? 'admin'),
        pinHash: m['pin_hash'] as String? ?? '123456',
        facilityId: m['facility_id'] as String?,
      );
}

/// Custom patient demographic field definition.
class CustomFieldDef {
  final String key;
  final String label;
  final String type;

  CustomFieldDef({
    required this.key,
    required this.label,
    this.type = 'text',
  });

  Map<String, dynamic> toMap() => {
        'key': key,
        'label': label,
        'type': type,
      };

  factory CustomFieldDef.fromMap(Map<String, dynamic> m) => CustomFieldDef(
        key: m['key'] as String,
        label: m['label'] as String,
        type: m['type'] as String? ?? 'text',
      );
}

/// Patient with an internal 13-character human-readable identifier.
class Patient {
  final String id;
  final String patientCode;
  final String fullName;
  final String sex; // 'Male' or 'Female'
  final DateTime? dob;
  final int? estimatedAge;
  final String? phone;
  final String? community;
  final String? nextOfKinName;
  final String? nextOfKinPhone;
  final String? nhisNumber;
  final String pregnancyStatus; // 'Not Pregnant', 'Pregnant (ANC)', 'Postpartum (PNC)', 'Not Applicable'
  final Map<String, String> customFields;
  final String? facilityId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final int synced;

  Patient({
    String? id,
    required this.patientCode,
    required this.fullName,
    required this.sex,
    this.dob,
    this.estimatedAge,
    this.phone,
    this.community,
    this.nextOfKinName,
    this.nextOfKinPhone,
    this.nhisNumber,
    String? pregnancyStatus,
    this.customFields = const {},
    this.facilityId,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isDeleted = false,
    this.synced = 0,
  })  : id = id ?? newId(),
        pregnancyStatus = pregnancyStatus ?? (sex == 'Female' ? 'Not Pregnant' : 'Not Applicable'),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'patient_code': patientCode,
        'full_name': fullName,
        'sex': sex,
        'dob': dob?.toIso8601String(),
        'estimated_age': estimatedAge,
        'phone': phone,
        'community': community,
        'next_of_kin': nextOfKinName,
        'next_of_kin_phone': nextOfKinPhone,
        'nhis_number': nhisNumber,
        'pregnancy_status': pregnancyStatus,
        'custom_fields': customFields,
        'facility_id': facilityId,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_deleted': isDeleted ? 1 : 0,
        'synced': synced,
      };

  factory Patient.fromMap(Map<String, dynamic> m) {
    final customRaw = m['custom_fields'];
    final Map<String, String> cFields = {};
    if (customRaw is Map) {
      customRaw.forEach((k, v) => cFields[k.toString()] = v?.toString() ?? '');
    }

    return Patient(
      id: m['id'] as String? ?? m['uuid'] as String? ?? newId(),
      patientCode: m['patient_code'] as String? ?? m['patient_id'] as String? ?? 'XX00000000000',
      fullName: m['full_name'] as String? ?? m['fullName'] as String? ?? '',
      sex: m['sex'] as String? ?? 'Female',
      dob: m['dob'] == null ? null : DateTime.tryParse(m['dob'].toString()),
      estimatedAge: m['estimated_age'] as int? ?? (m['estimatedAge'] != null ? int.tryParse(m['estimatedAge'].toString()) : null),
      phone: m['phone'] as String?,
      community: m['community'] as String?,
      nextOfKinName: m['next_of_kin'] as String? ?? m['nextOfKinName'] as String?,
      nextOfKinPhone: m['next_of_kin_phone'] as String? ?? m['nextOfKinContact'] as String?,
      nhisNumber: m['nhis_number'] as String? ?? m['nhis'] as String?,
      pregnancyStatus: m['pregnancy_status'] as String? ?? m['pregnancyStatus'] as String?,
      customFields: cFields,
      facilityId: m['facility_id'] as String?,
      createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(m['updated_at']?.toString() ?? '') ?? DateTime.now(),
      isDeleted: (m['is_deleted'] as int? ?? 0) == 1,
      synced: m['synced'] as int? ?? 0,
    );
  }

  Patient copyWith({
    String? fullName,
    String? sex,
    DateTime? dob,
    int? estimatedAge,
    String? phone,
    String? community,
    String? nextOfKinName,
    String? nextOfKinPhone,
    String? nhisNumber,
    String? pregnancyStatus,
    Map<String, String>? customFields,
    DateTime? updatedAt,
    bool? isDeleted,
    int? synced,
  }) =>
      Patient(
        id: id,
        patientCode: patientCode,
        fullName: fullName ?? this.fullName,
        sex: sex ?? this.sex,
        dob: dob ?? this.dob,
        estimatedAge: estimatedAge ?? this.estimatedAge,
        phone: phone ?? this.phone,
        community: community ?? this.community,
        nextOfKinName: nextOfKinName ?? this.nextOfKinName,
        nextOfKinPhone: nextOfKinPhone ?? this.nextOfKinPhone,
        nhisNumber: nhisNumber ?? this.nhisNumber,
        pregnancyStatus: pregnancyStatus ?? this.pregnancyStatus,
        customFields: customFields ?? this.customFields,
        facilityId: facilityId,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
        isDeleted: isDeleted ?? this.isDeleted,
        synced: synced ?? this.synced,
      );
}

/// Legacy types are retained for serialized register compatibility.
/// Other types reflect XLSForm survey, metadata and structural declarations.
/// Support for a type in this enum does not imply a local capture widget.
enum FieldType {
  text, number, date, boolean, select,
  integer, decimal, range, selectMultiple, rank, note,
  geopoint, geotrace, geoshape, time, dateTime,
  image, audio, backgroundAudio, video, file, barcode,
  calculate, acknowledge, hidden, xmlExternal,
  selectOneFromFile, selectMultipleFromFile, trigger,
  beginGroup, endGroup, beginRepeat, endRepeat,
  start, end, today, deviceId, username, email, phoneNumber, audit,
  percentage,
  selectOneExternal, selectMultipleExternal, osm,
  subscriberId, simSerial, serverAudit, lastSaved,
  customXlsForm,
}

class RegisterField {
  final String id;
  final String registerId;
  final String fieldKey;
  final String label;
  final FieldType type;
  final bool required;
  final String? defaultValue;
  final List<String> options;
  final String? validationRule;
  final String? calculatedFormula;
  /// XLSForm list name / external filename carried with the type.
  final String? typeArgument;
  final int sortOrder;

  RegisterField({
    String? id,
    required this.registerId,
    required this.fieldKey,
    required this.label,
    required this.type,
    this.required = false,
    this.defaultValue,
    this.options = const [],
    this.validationRule,
    this.calculatedFormula,
    this.typeArgument,
    this.sortOrder = 0,
  }) : id = id ?? newId();

  Map<String, dynamic> toMap() => {
        'id': id,
        'register_id': registerId,
        'field_key': fieldKey,
        'label': label,
        'type': type.name,
        'required': required ? 1 : 0,
        'default_value': defaultValue,
        'options': options,
        'validation_rule': validationRule,
        'calculated_formula': calculatedFormula,
        'type_argument': typeArgument,
        'sort_order': sortOrder,
      };

  factory RegisterField.fromMap(Map<String, dynamic> m, [String defaultRegId = '']) {
    List<String> parseOptions(dynamic opts) {
      if (opts is List) return opts.map((e) => e.toString()).toList();
      if (opts is String && opts.isNotEmpty) {
        // Legacy pipe-delimited imports remain readable. New authoring uses commas.
        return opts.split(opts.contains('|') ? '|' : ',')
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toList();
      }
      return [];
    }

    return RegisterField(
      id: m['id'] as String? ?? newId(),
      registerId: m['register_id'] as String? ?? defaultRegId,
      fieldKey: m['field_key'] as String? ?? m['key'] as String? ?? 'field',
      label: m['label'] as String? ?? 'Field',
      type: FieldType.values.firstWhere(
        (e) => e.name.toLowerCase() == (m['type']?.toString().toLowerCase()),
        orElse: () => throw FormatException('Unknown register field type: ${m['type']}'),
      ),
      required: m['required'] == true || m['required'] == 1,
      defaultValue: m['default_value'] as String?,
      options: parseOptions(m['options']),
      validationRule: m['validation_rule'] as String?,
      calculatedFormula: m['calculated_formula'] as String?,
      typeArgument: m['type_argument'] as String?,
      sortOrder: m['sort_order'] as int? ?? 0,
    );
  }
}

class RegisterDef {
  final String id;
  final String name;
  final String? description;
  final bool patientLinked;
  final String programTag; // OPD, MCH, EPI, Nutrition, FP, HTC, ART, TB, Malaria, NTD, Lab, Pharmacy, Coverage, Referrals, CHO, Surveillance, Logistics, CUSTOM
  final int version;
  final String status; // 'Active', 'Archived'
  final List<String> allowedRoles;
  final List<RegisterField> fields;

  RegisterDef({
    String? id,
    required this.name,
    this.description,
    this.patientLinked = true,
    this.programTag = 'CUSTOM',
    this.version = 1,
    this.status = 'Active',
    this.allowedRoles = const [],
    this.fields = const [],
  }) : id = id ?? newId();

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'patient_linked': patientLinked ? 1 : 0,
        'program_tag': programTag,
        'version': version,
        'status': status,
        'allowed_roles': allowedRoles,
        'fields': fields.map((f) => f.toMap()).toList(),
      };

  factory RegisterDef.fromMap(Map<String, dynamic> m) {
    final regId = m['id'] as String? ?? newId();
    final rawFields = m['fields'];
    final List<RegisterField> fList = [];
    if (rawFields is List) {
      for (final f in rawFields) {
        if (f is Map<String, dynamic>) {
          fList.add(RegisterField.fromMap(f, regId));
        } else if (f is Map) {
          fList.add(RegisterField.fromMap(f.cast<String, dynamic>(), regId));
        }
      }
    }

    List<String> parseRoles(dynamic roles) {
      if (roles is List) return roles.map((e) => e.toString()).toList();
      if (roles is String && roles.isNotEmpty) {
        return roles.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      }
      return [];
    }

    return RegisterDef(
      id: regId,
      name: m['name'] as String? ?? 'Custom Register',
      description: m['description'] as String?,
      patientLinked: m['patient_linked'] == 1 || m['patientLinked'] == true,
      programTag: m['program_tag'] as String? ?? m['programTag'] as String? ?? 'CUSTOM',
      version: m['version'] as int? ?? 1,
      status: m['status'] as String? ?? 'Active',
      allowedRoles: parseRoles(m['allowed_roles'] ?? m['allowedRoles']),
      fields: fList,
    );
  }

  RegisterDef copyWith({
    String? name,
    String? description,
    bool? patientLinked,
    String? programTag,
    int? version,
    String? status,
    List<String>? allowedRoles,
    List<RegisterField>? fields,
  }) =>
      RegisterDef(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        patientLinked: patientLinked ?? this.patientLinked,
        programTag: programTag ?? this.programTag,
        version: version ?? this.version,
        status: status ?? this.status,
        allowedRoles: allowedRoles ?? this.allowedRoles,
        fields: fields ?? this.fields,
      );
}

class RegisterEntry {
  final String id;
  final String registerId;
  final String registerName;
  final String programTag;
  final String? patientId; // Patient code or UUID
  final String? facilityId;
  final String? createdBy;
  final DateTime timestamp;
  final int synced;
  final bool isDeleted;
  final Map<String, dynamic> values;

  RegisterEntry({
    String? id,
    required this.registerId,
    this.registerName = '',
    this.programTag = 'General',
    this.patientId,
    this.facilityId,
    this.createdBy,
    DateTime? timestamp,
    this.synced = 0,
    this.isDeleted = false,
    this.values = const {},
  })  : id = id ?? newId(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'register_id': registerId,
        'register_name': registerName,
        'program_tag': programTag,
        'patient_id': patientId,
        'facility_id': facilityId,
        'created_by': createdBy,
        'timestamp': timestamp.toIso8601String(),
        'synced': synced,
        'is_deleted': isDeleted ? 1 : 0,
        'values': values,
      };

  factory RegisterEntry.fromMap(Map<String, dynamic> m) {
    final rawVals = m['values'] ?? m['data'];
    final Map<String, dynamic> vMap = {};
    if (rawVals is Map) {
      rawVals.forEach((k, v) => vMap[k.toString()] = v);
    }

    return RegisterEntry(
      id: m['id'] as String? ?? newId(),
      registerId: m['register_id'] as String? ?? '',
      registerName: m['register_name'] as String? ?? '',
      programTag: m['program_tag'] as String? ?? 'General',
      patientId: m['patient_id'] as String? ?? m['patient_uuid'] as String?,
      facilityId: m['facility_id'] as String?,
      createdBy: m['created_by'] as String?,
      timestamp: DateTime.tryParse(m['timestamp']?.toString() ?? '') ?? DateTime.now(),
      synced: m['synced'] as int? ?? 0,
      isDeleted: m['is_deleted'] == 1 || m['is_deleted'] == true,
      values: vMap,
    );
  }
}

class AuditLog {
  final String id;
  final DateTime timestamp;
  final String userId;
  final String action; // CREATE, UPDATE, DELETE, EXPORT, IMPORT
  final String entityType;
  final String entityId;
  final String details;

  AuditLog({
    String? id,
    DateTime? timestamp,
    required this.userId,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.details,
  })  : id = id ?? newId(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'user_id': userId,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'details': details,
      };

  factory AuditLog.fromMap(Map<String, dynamic> m) => AuditLog(
        id: m['id'] as String? ?? newId(),
        timestamp: DateTime.tryParse(m['timestamp']?.toString() ?? '') ?? DateTime.now(),
        userId: m['user_id'] as String? ?? 'user',
        action: m['action'] as String? ?? 'ACTION',
        entityType: m['entity_type'] as String? ?? 'ENTITY',
        entityId: m['entity_id'] as String? ?? '',
        details: m['details'] as String? ?? '',
      );
}

class ReportMetric {
  final String label;
  final String filterKey;
  final String filterVal;

  const ReportMetric({
    required this.label,
    required this.filterKey,
    required this.filterVal,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'filterKey': filterKey,
        'filterVal': filterVal,
      };

  factory ReportMetric.fromMap(Map<String, dynamic> m) => ReportMetric(
        label: m['label'] as String? ?? '',
        filterKey: m['filterKey'] as String? ?? '',
        filterVal: m['filterVal'] as String? ?? '',
      );
}

class StandardReport {
  final String id;
  final String title;
  final String registerId;
  final String frequency;
  final List<ReportMetric> metrics;

  const StandardReport({
    required this.id,
    required this.title,
    required this.registerId,
    this.frequency = 'Monthly',
    required this.metrics,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'registerId': registerId,
        'frequency': frequency,
        'metrics': metrics.map((m) => m.toMap()).toList(),
      };

  factory StandardReport.fromMap(Map<String, dynamic> m) {
    final rawMetrics = m['metrics'];
    final List<ReportMetric> mList = [];
    if (rawMetrics is List) {
      for (final item in rawMetrics) {
        if (item is Map<String, dynamic>) {
          mList.add(ReportMetric.fromMap(item));
        } else if (item is Map) {
          mList.add(ReportMetric.fromMap(item.cast<String, dynamic>()));
        }
      }
    }

    return StandardReport(
      id: m['id'] as String,
      title: m['title'] as String,
      registerId: m['registerId'] as String,
      frequency: m['frequency'] as String? ?? 'Monthly',
      metrics: mList,
    );
  }
}

