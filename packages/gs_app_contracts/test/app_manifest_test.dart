import 'package:flutter_test/flutter_test.dart';
import 'package:gs_app_contracts/gs_app_contracts.dart';

Map<String, Object?> validManifest({
  List<String> permissions = const ['profile:basic:read'],
  String releaseClass = 'prototype',
}) => {
  'schema_version': '2.0-draft',
  'app_id': 'snap_pos',
  'display_name': 'SoOS SnapPOS / openShop',
  'category': 'business',
  'version': '0.1.0-prototype',
  'publisher_id': 'soos_official',
  'platforms': ['android'],
  'permissions': permissions,
  'data_policy': {
    'works_offline': true,
    'private_data_shared_by_default': false,
    'privacy_policy_url': 'https://example.org/privacy',
  },
  'release_class': releaseClass,
  'open_source': false,
  'age_classification': 'not_rated',
};

void main() {
  const validator = AppManifestValidator();

  test('accepts the documented public metadata shape', () {
    final result = validator.validate(validManifest());

    expect(result.isValid, isTrue);
    expect(result.manifest!.appId, 'snap_pos');
    expect(AppDataPolicy.privateDataSharedByDefault, isFalse);
    expect(result.manifest!.toJson()['permissions'], ['profile:basic:read']);
  });

  test('rejects unknown fields and private data sharing by default', () {
    final manifest = validManifest();
    manifest['private_customer_export'] = true;
    (manifest['data_policy']!
            as Map<String, Object?>)['private_data_shared_by_default'] =
        true;

    final result = validator.validate(manifest);

    expect(result.isValid, isFalse);
    expect(
      result.errors.map((error) => error.code),
      contains(AppManifestErrorCode.unexpectedField),
    );
    expect(
      result.errors.map((error) => error.code),
      contains(AppManifestErrorCode.privateDataSharingForbidden),
    );
  });

  test('rejects malformed IDs and repeated permissions', () {
    final manifest = validManifest(
      permissions: ['profile:basic:read', 'profile:basic:read'],
    );
    manifest['app_id'] = 'Not allowed';

    final result = validator.validate(manifest);

    expect(result.isValid, isFalse);
    expect(
      result.errors.map((error) => error.code),
      contains(AppManifestErrorCode.invalidValue),
    );
    expect(
      result.errors.map((error) => error.code),
      contains(AppManifestErrorCode.duplicateValue),
    );
  });

  test('denies wallet scopes by default', () {
    final result = validator.validate(
      validManifest(permissions: ['wallet:balance:read']),
    );

    expect(result.isValid, isFalse);
    expect(
      result.errors.single.code,
      AppManifestErrorCode.walletPermissionDisabled,
    );
  });

  test('allows a wallet scope only for an enabled regulated registry', () {
    const enabledValidator = AppManifestValidator(
      walletPermissionsPermitted: true,
    );
    final result = enabledValidator.validate(
      validManifest(
        permissions: ['wallet:balance:read'],
        releaseClass: 'regulated_sandbox',
      ),
    );

    expect(result.isValid, isTrue);
    expect(result.manifest!.permissions, [GsPermission.walletBalanceRead]);
  });

  test('requires a license identifier for open-source listings', () {
    final manifest = validManifest();
    manifest['open_source'] = true;

    final result = validator.validate(manifest);

    expect(result.isValid, isFalse);
    expect(
      result.errors.single.code,
      AppManifestErrorCode.openSourceLicenseMissing,
    );
  });
}
