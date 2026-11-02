import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_patient_identity.dart';
import 'package:test/test.dart';

/// Canonical 32-bit FNV-1a reference used to prove the package's
/// web-safe 32-bit arithmetic produces the same short codes on every platform.
String _referenceShortCode(String key) {
  String format(BigInt hash, String source) {
    final digits = StringBuffer();
    var current = hash;
    while (digits.length < MpiIdentityFormat.shortCodeDigits) {
      for (var index = 0;
          index < 8 && digits.length < MpiIdentityFormat.shortCodeDigits;
          index++) {
        final nibble = (current >> (4 * index)) & BigInt.from(0xF);
        digits.write(nibble.toRadixString(16).toUpperCase());
      }
      if (digits.length < MpiIdentityFormat.shortCodeDigits) {
        current = _referenceHash('$source#$current');
      }
    }
    final value = digits.toString();
    return 'UUID-${value.substring(0, 3)}-${value.substring(3, 6)}-'
        '${value.substring(6, 9)}';
  }

  return format(_referenceHash(key), key);
}

BigInt _referenceHash(String input) {
  final prime = BigInt.from(0x01000193);
  final mask = BigInt.from(0xFFFFFFFF);
  var hash = BigInt.from(0x811C9DC5);
  for (final unit in input.codeUnits) {
    hash = (hash ^ BigInt.from(unit & 0xFF)) & mask;
    hash = (hash * prime) & mask;
  }
  return hash;
}

void main() {
  group('MpiIdentityFormat', () {
    test('derives a stable, well-formed short code', () {
      const key = 'c0ffee00-1234-4abc-9def-0123456789ab';
      final code = MpiIdentityFormat.shortCodeForValue(key);

      expect(MpiIdentityFormat.isValidShortCode(code), isTrue);
      expect(code, startsWith('UUID-'));
      expect(code.length, equals('UUID-84A-92F-11C'.length));
      expect(MpiIdentityFormat.shortCodeForValue(key), equals(code));
      expect(MpiIdentityFormat.shortCode(const EntityId(key)), equals(code));
    });

    test('matches a BigInt reference implementation of FNV-1a', () {
      const keys = [
        'PER-GH-555',
        'OFFLINE-PERSON-1b2f',
        'c0ffee00-1234-4abc-9def-0123456789ab',
        '9f8e7d6c-5b4a-4938-8271-0a1b2c3d4e5f',
        'person-with-ünicode-ẞ',
      ];
      for (final key in keys) {
        expect(
          MpiIdentityFormat.shortCodeForValue(key),
          equals(_referenceShortCode(key)),
          reason: 'short code must match the canonical hash for $key',
        );
      }
    });

    test('distinct keys produce distinct short codes', () {
      final codes = <String>{
        for (final key in ['PER-1', 'PER-2', 'PER-3', 'PER-4', 'PER-5'])
          MpiIdentityFormat.shortCodeForValue(key),
      };
      expect(codes.length, equals(5));
    });

    test('masks all but the final group', () {
      expect(
        MpiIdentityFormat.maskShortCode('UUID-84A-92F-11C'),
        equals('UUID-***-***-11C'),
      );
      expect(
          MpiIdentityFormat.maskShortCode('not-a-code'), equals('not-a-code'));
    });

    test('normalises and validates user-entered short codes', () {
      expect(
        MpiIdentityFormat.normaliseShortCode('uuid-84a-92f-11c'),
        equals('UUID-84A-92F-11C'),
      );
      expect(MpiIdentityFormat.normaliseShortCode('UUID-84A-92F'), isNull);
      expect(MpiIdentityFormat.normaliseShortCode('uuid-84a-92f-11g'), isNull);
      expect(MpiIdentityFormat.isValidShortCode('UUID-84A-92F-11C'), isTrue);
    });

    test('rejects an empty key', () {
      expect(
        () => MpiIdentityFormat.shortCodeForValue('   '),
        throwsArgumentError,
      );
    });
  });

  group('MpiIdentityQrPayload', () {
    final issuedAt = DateTime.utc(2026, 9, 20, 8, 30);

    test('round-trips through encode/decode without an emergency block', () {
      final payload = MpiIdentityQrPayload(
        universalPersonKey: const EntityId('PER-GH-777'),
        issuedAt: issuedAt,
        displayName: 'Kofi Mensah',
        isProvisional: true,
      );

      final decoded = MpiIdentityQrPayload.tryDecode(payload.encode());

      expect(decoded, isNotNull);
      expect(decoded!.universalPersonKey.value, equals('PER-GH-777'));
      expect(decoded.shortCode, equals(payload.resolvedShortCode));
      expect(
        decoded.shortCode,
        equals(MpiIdentityFormat.shortCodeForValue('PER-GH-777')),
      );
      expect(decoded.displayName, equals('Kofi Mensah'));
      expect(decoded.isProvisional, isTrue);
      expect(decoded.hasEmergency, isFalse);
      expect(decoded.issuedAt, equals(issuedAt));
    });

    test('includes the emergency subset only when it carries data', () {
      final withoutEmergency = MpiIdentityQrPayload(
        universalPersonKey: const EntityId('PER-GH-778'),
        issuedAt: issuedAt,
        emergency: const MpiEmergencySummary(),
      );
      expect(withoutEmergency.toJson().containsKey('emergency'), isFalse);

      final withEmergency = MpiIdentityQrPayload(
        universalPersonKey: const EntityId('PER-GH-778'),
        issuedAt: issuedAt,
        emergency: const MpiEmergencySummary(
          bloodGroup: 'O+',
          allergies: 'Penicillin',
        ),
      );

      final decoded = MpiIdentityQrPayload.tryDecode(withEmergency.encode())!;
      expect(decoded.hasEmergency, isTrue);
      expect(decoded.emergency!.bloodGroup, equals('O+'));
      expect(decoded.emergency!.allergies, equals('Penicillin'));
      expect(decoded.emergency!.emergencyContact, isNull);
      expect(decoded.emergency!.bloodGroupDisplay, equals('O+'));
    });

    test('rejects foreign or malformed documents', () {
      expect(MpiIdentityQrPayload.tryDecode('MYHEALTH:RAW-PASS-1234'), isNull);
      expect(
        MpiIdentityQrPayload.tryDecode('{"contract":"gs-mpi-identity/v9"}'),
        isNull,
      );
      expect(
        MpiIdentityQrPayload.tryDecode(
          '{"contract":"gs-mpi-identity/v1","version":1}',
        ),
        isNull,
      );
      expect(
        MpiIdentityQrPayload.looksLike('{"contract":"gs-mpi-identity/v1"}'),
        isTrue,
      );
    });

    test('builds directly from a registered identity', () {
      final identity = const MpiPatientIdentity(
        universalPersonKey: EntityId('PER-GH-779'),
        givenName: 'Ama',
        familyName: 'Serwaa',
        gender: 'female',
        isTemporaryOffline: true,
      );

      final payload = MpiIdentityQrPayload.fromIdentity(
        identity,
        issuedAt: issuedAt,
      );

      expect(payload.universalPersonKey, equals(identity.universalPersonKey));
      expect(payload.shortCode, equals(identity.shortCode));
      expect(payload.isProvisional, isTrue);
      expect(MpiIdentityFormat.isValidShortCode(payload.shortCode), isTrue);
    });
  });

  group('MPI short-code corroboration and facility linking', () {
    test('finds identities by short code without exposing full keys', () async {
      final client = MockMpiClient();
      final identity = const MpiPatientIdentity(
        universalPersonKey: EntityId('PER-GH-880'),
        givenName: 'Yaw',
        familyName: 'Boateng',
        gender: 'male',
      );
      await client.registerIdentity(identity);

      final found = await client.findByShortCode(identity.shortCode);
      expect(found.isSuccess, isTrue);
      expect(found.valueOrNull!.single.universalPersonKey.value, 'PER-GH-880');

      final masked = await client.findByShortCode(identity.maskedShortCode);
      expect(masked.isSuccess, isFalse);

      final missing = await client.findByShortCode('UUID-000-000-000');
      expect(missing.isSuccess, isTrue);
      expect(missing.valueOrNull, isEmpty);
      expect(client.identityCount, equals(1));
      expect(client.allIdentities.single.fullName, equals('Yaw Boateng'));
    });

    test('links facility-local identifiers to a universal person key',
        () async {
      final client = MockMpiClient();
      final identity = client.createTemporaryOfflineIdentity(
        givenName: 'Esi',
        familyName: 'Owusu',
        gender: 'female',
      );
      await client.registerIdentity(identity);

      final linked = await client.linkFacilityIdentifier(
        universalPersonKey: identity.universalPersonKey,
        facilityId: 'FAC-RIDGE-01',
        localIdentifier: 'OPD-4471',
      );

      expect(linked.isSuccess, isTrue);
      expect(
        linked.valueOrNull!.localFacilityIdentifiers['FAC-RIDGE-01'],
        equals('OPD-4471'),
      );

      final unknown = await client.linkFacilityIdentifier(
        universalPersonKey: const EntityId('PER-UNKNOWN'),
        facilityId: 'FAC-RIDGE-01',
        localIdentifier: 'OPD-1',
      );
      expect(unknown.isSuccess, isFalse);
    });
  });
}
