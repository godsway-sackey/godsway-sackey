/// A public, versioned listing for an app in the SoOS directory.
///
/// This describes metadata only. It does not grant access, authorize an app,
/// verify a publisher, or connect an app to user data.
class AppManifest {
  AppManifest({
    required this.schemaVersion,
    required this.appId,
    required this.displayName,
    required this.category,
    required this.version,
    required this.publisherId,
    required List<AppPlatform> platforms,
    required List<GsPermission> permissions,
    required this.dataPolicy,
    required this.releaseClass,
    required this.openSource,
    this.licenseSpdx,
    this.repositoryUrl,
    required this.ageClassification,
    this.publisherSignatureRef,
  }) : platforms = List.unmodifiable(platforms),
       permissions = List.unmodifiable(permissions);

  static const schemaVersionDraft = '2.0-draft';

  final String schemaVersion;
  final String appId;
  final String displayName;
  final AppCategory category;
  final String version;
  final String publisherId;
  final List<AppPlatform> platforms;
  final List<GsPermission> permissions;
  final AppDataPolicy dataPolicy;
  final ReleaseClass releaseClass;
  final bool openSource;
  final String? licenseSpdx;
  final Uri? repositoryUrl;
  final AgeClassification ageClassification;
  final String? publisherSignatureRef;

  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'app_id': appId,
    'display_name': displayName,
    'category': category.wireValue,
    'version': version,
    'publisher_id': publisherId,
    'platforms': platforms.map((value) => value.wireValue).toList(),
    'permissions': permissions.map((value) => value.wireValue).toList(),
    'data_policy': dataPolicy.toJson(),
    'release_class': releaseClass.wireValue,
    'open_source': openSource,
    if (licenseSpdx != null) 'license_spdx': licenseSpdx,
    if (repositoryUrl != null) 'repository_url': repositoryUrl.toString(),
    'age_classification': ageClassification.wireValue,
    if (publisherSignatureRef != null)
      'publisher_signature_ref': publisherSignatureRef,
  };
}

class AppDataPolicy {
  const AppDataPolicy({
    required this.worksOffline,
    required this.privacyPolicyUrl,
  });

  final bool worksOffline;
  final Uri privacyPolicyUrl;

  /// Private data sharing is intentionally fixed to false for this contract.
  static const privateDataSharedByDefault = false;

  Map<String, Object?> toJson() => {
    'works_offline': worksOffline,
    'private_data_shared_by_default': privateDataSharedByDefault,
    'privacy_policy_url': privacyPolicyUrl.toString(),
  };
}

enum AppCategory {
  business,
  productivity,
  research,
  community,
  environment,
  education,
  game,
  utility;

  String get wireValue => name;
}

enum AppPlatform {
  android,
  ios,
  web,
  desktop;

  String get wireValue => name;
}

enum GsPermission {
  profileBasicRead('profile:basic:read'),
  organizationMembershipRead('organization:membership:read'),
  impactSummaryRead('impact:summary:read'),
  notificationsSend('notifications:send'),
  walletBalanceRead('wallet:balance:read'),
  walletPaymentRequestCreate('wallet:payment_request:create');

  const GsPermission(this.wireValue);

  final String wireValue;

  bool get isWalletPermission => wireValue.startsWith('wallet:');
}

enum ReleaseClass {
  concept('concept'),
  prototype('prototype'),
  pilot('pilot'),
  regulatedSandbox('regulated_sandbox'),
  production('production');

  const ReleaseClass(this.wireValue);

  final String wireValue;
}

enum AgeClassification {
  allAges('all_ages'),
  teen('teen'),
  adult('adult'),
  notRated('not_rated');

  const AgeClassification(this.wireValue);

  final String wireValue;
}

enum AppManifestErrorCode {
  unexpectedField,
  missingField,
  invalidValue,
  duplicateValue,
  privateDataSharingForbidden,
  walletPermissionDisabled,
  walletPermissionReleaseClass,
  openSourceLicenseMissing,
}

class AppManifestError {
  const AppManifestError({
    required this.code,
    required this.field,
    required this.message,
  });

  final AppManifestErrorCode code;
  final String field;
  final String message;
}

class AppManifestValidationResult {
  const AppManifestValidationResult._({this.manifest, required this.errors});

  final AppManifest? manifest;
  final List<AppManifestError> errors;

  bool get isValid => manifest != null && errors.isEmpty;
}

/// Validates the draft v2 public app-manifest contract.
///
/// Wallet scopes are deny-by-default. A registry may only allow them after its
/// separate legal/security gates have been met, and never for concept,
/// prototype, or pilot releases.
class AppManifestValidator {
  const AppManifestValidator({this.walletPermissionsPermitted = false});

  final bool walletPermissionsPermitted;

  static const _requiredFields = {
    'schema_version',
    'app_id',
    'display_name',
    'category',
    'version',
    'publisher_id',
    'platforms',
    'permissions',
    'data_policy',
    'release_class',
  };

  static const _allowedFields = {
    ..._requiredFields,
    'open_source',
    'license_spdx',
    'repository_url',
    'age_classification',
    'publisher_signature_ref',
  };

  AppManifestValidationResult validate(Map<String, Object?> source) {
    final errors = <AppManifestError>[];
    for (final key in source.keys) {
      if (!_allowedFields.contains(key)) {
        errors.add(
          _error(
            AppManifestErrorCode.unexpectedField,
            key,
            'This public manifest does not allow the field "$key".',
          ),
        );
      }
    }
    for (final field in _requiredFields) {
      if (!source.containsKey(field)) {
        errors.add(
          _error(
            AppManifestErrorCode.missingField,
            field,
            'This field is required.',
          ),
        );
      }
    }

    final schemaVersion = _string(source, 'schema_version', errors);
    if (schemaVersion != null &&
        schemaVersion != AppManifest.schemaVersionDraft) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'schema_version',
          'Only ${AppManifest.schemaVersionDraft} is supported.',
        ),
      );
    }
    final appId = _string(source, 'app_id', errors);
    if (appId != null && !RegExp(r'^[a-z][a-z0-9_]{2,63}$').hasMatch(appId)) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'app_id',
          'Use 3–64 lowercase letters, digits, or underscores, starting with a letter.',
        ),
      );
    }
    final displayName = _string(source, 'display_name', errors);
    if (displayName != null &&
        (displayName.trim().isEmpty || displayName.length > 80)) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'display_name',
          'Use 1–80 non-blank characters.',
        ),
      );
    }
    final category = _enumValue(AppCategory.values, source, 'category', errors);
    final version = _string(source, 'version', errors);
    if (version != null && version.trim().isEmpty) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'version',
          'Version cannot be blank.',
        ),
      );
    }
    final publisherId = _string(source, 'publisher_id', errors);
    if (publisherId != null && publisherId.length < 3) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'publisher_id',
          'Publisher ID must contain at least 3 characters.',
        ),
      );
    }
    final platforms = _enumList(
      AppPlatform.values,
      source,
      'platforms',
      errors,
      minimumItems: 1,
    );
    final permissions = _enumList(
      GsPermission.values,
      source,
      'permissions',
      errors,
    );
    final releaseClass = _enumValue(
      ReleaseClass.values,
      source,
      'release_class',
      errors,
    );
    final dataPolicy = _dataPolicy(source['data_policy'], errors);
    final openSource = _optionalBool(source, 'open_source', errors) ?? false;
    final licenseSpdx = _optionalString(source, 'license_spdx', errors);
    final repositoryUrl = _optionalUri(source, 'repository_url', errors);
    final ageClassification =
        _optionalEnumValue(
          AgeClassification.values,
          source,
          'age_classification',
          errors,
        ) ??
        AgeClassification.notRated;
    final publisherSignatureRef = _optionalString(
      source,
      'publisher_signature_ref',
      errors,
    );

    if (openSource && (licenseSpdx == null || licenseSpdx.trim().isEmpty)) {
      errors.add(
        _error(
          AppManifestErrorCode.openSourceLicenseMissing,
          'license_spdx',
          'Open-source listings require an SPDX license identifier.',
        ),
      );
    }
    if (permissions?.any((permission) => permission.isWalletPermission) ??
        false) {
      if (!walletPermissionsPermitted) {
        errors.add(
          _error(
            AppManifestErrorCode.walletPermissionDisabled,
            'permissions',
            'Wallet scopes are disabled until separate release gates are approved.',
          ),
        );
      } else if (releaseClass != ReleaseClass.regulatedSandbox &&
          releaseClass != ReleaseClass.production) {
        errors.add(
          _error(
            AppManifestErrorCode.walletPermissionReleaseClass,
            'release_class',
            'Wallet scopes require a regulated sandbox or production release class.',
          ),
        );
      }
    }

    if (errors.isNotEmpty ||
        schemaVersion == null ||
        appId == null ||
        displayName == null ||
        category == null ||
        version == null ||
        publisherId == null ||
        platforms == null ||
        permissions == null ||
        dataPolicy == null ||
        releaseClass == null) {
      return AppManifestValidationResult._(errors: List.unmodifiable(errors));
    }
    return AppManifestValidationResult._(
      manifest: AppManifest(
        schemaVersion: schemaVersion,
        appId: appId,
        displayName: displayName,
        category: category,
        version: version,
        publisherId: publisherId,
        platforms: platforms,
        permissions: permissions,
        dataPolicy: dataPolicy,
        releaseClass: releaseClass,
        openSource: openSource,
        licenseSpdx: licenseSpdx,
        repositoryUrl: repositoryUrl,
        ageClassification: ageClassification,
        publisherSignatureRef: publisherSignatureRef,
      ),
      errors: const [],
    );
  }

  AppManifestError _error(
    AppManifestErrorCode code,
    String field,
    String message,
  ) => AppManifestError(code: code, field: field, message: message);

  String? _string(
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors,
  ) {
    final value = source[field];
    if (value is String) return value;
    errors.add(
      _error(AppManifestErrorCode.invalidValue, field, 'Expected a string.'),
    );
    return null;
  }

  String? _optionalString(
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors,
  ) {
    if (!source.containsKey(field)) return null;
    return _string(source, field, errors);
  }

  bool? _optionalBool(
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors,
  ) {
    if (!source.containsKey(field)) return null;
    final value = source[field];
    if (value is bool) return value;
    errors.add(
      _error(
        AppManifestErrorCode.invalidValue,
        field,
        'Expected true or false.',
      ),
    );
    return null;
  }

  Uri? _optionalUri(
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors,
  ) {
    final text = _optionalString(source, field, errors);
    if (text == null) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          field,
          'Expected an absolute URL.',
        ),
      );
      return null;
    }
    return uri;
  }

  T? _enumValue<T extends Enum>(
    List<T> values,
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors,
  ) {
    return _optionalEnumValue(values, source, field, errors, required: true);
  }

  T? _optionalEnumValue<T extends Enum>(
    List<T> values,
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors, {
    bool required = false,
  }) {
    if (!source.containsKey(field)) {
      if (required) {
        errors.add(
          _error(
            AppManifestErrorCode.missingField,
            field,
            'This field is required.',
          ),
        );
      }
      return null;
    }
    final value = source[field];
    if (value is String) {
      for (final candidate in values) {
        final wireValue = switch (candidate) {
          AppCategory value => value.wireValue,
          AppPlatform value => value.wireValue,
          GsPermission value => value.wireValue,
          ReleaseClass value => value.wireValue,
          AgeClassification value => value.wireValue,
          _ => candidate.name,
        };
        if (wireValue == value) return candidate;
      }
    }
    errors.add(
      _error(AppManifestErrorCode.invalidValue, field, 'Unsupported value.'),
    );
    return null;
  }

  List<T>? _enumList<T extends Enum>(
    List<T> values,
    Map<String, Object?> source,
    String field,
    List<AppManifestError> errors, {
    int minimumItems = 0,
  }) {
    final value = source[field];
    if (value is! List) {
      errors.add(
        _error(AppManifestErrorCode.invalidValue, field, 'Expected a list.'),
      );
      return null;
    }
    if (value.length < minimumItems) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          field,
          'At least $minimumItems item is required.',
        ),
      );
    }
    final parsed = <T>[];
    for (var index = 0; index < value.length; index++) {
      final item = _optionalEnumValue(
        values,
        {field: value[index]},
        field,
        errors,
      );
      if (item != null) parsed.add(item);
    }
    if (parsed.toSet().length != parsed.length) {
      errors.add(
        _error(
          AppManifestErrorCode.duplicateValue,
          field,
          'Values must not be repeated.',
        ),
      );
    }
    return parsed;
  }

  AppDataPolicy? _dataPolicy(Object? source, List<AppManifestError> errors) {
    if (source is! Map) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'data_policy',
          'Expected an object.',
        ),
      );
      return null;
    }
    final policy = Map<String, Object?>.from(source);
    const allowed = {
      'works_offline',
      'private_data_shared_by_default',
      'privacy_policy_url',
    };
    for (final key in policy.keys) {
      if (!allowed.contains(key)) {
        errors.add(
          _error(
            AppManifestErrorCode.unexpectedField,
            'data_policy.$key',
            'This data policy field is not allowed.',
          ),
        );
      }
    }
    final offline = policy['works_offline'];
    if (offline is! bool) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'data_policy.works_offline',
          'Expected true or false.',
        ),
      );
    }
    if (policy['private_data_shared_by_default'] != false) {
      errors.add(
        _error(
          AppManifestErrorCode.privateDataSharingForbidden,
          'data_policy.private_data_shared_by_default',
          'Private data cannot be shared by default.',
        ),
      );
    }
    final privacyText = policy['privacy_policy_url'];
    final privacyUrl = privacyText is String ? Uri.tryParse(privacyText) : null;
    if (privacyUrl == null ||
        !privacyUrl.hasScheme ||
        privacyUrl.host.isEmpty) {
      errors.add(
        _error(
          AppManifestErrorCode.invalidValue,
          'data_policy.privacy_policy_url',
          'Expected an absolute URL.',
        ),
      );
    }
    if (offline is! bool ||
        privacyUrl == null ||
        !privacyUrl.hasScheme ||
        privacyUrl.host.isEmpty) {
      return null;
    }
    return AppDataPolicy(worksOffline: offline, privacyPolicyUrl: privacyUrl);
  }
}


// Backward compatibility aliases
typedef SoosPermission = GsPermission;
// Deprecated compatibility name retained for existing downstream imports.
// The lowercase spelling predates the GS Dart naming convention.
// ignore: camel_case_types
typedef gsPermission = GsPermission;


// Backward compatibility aliases
