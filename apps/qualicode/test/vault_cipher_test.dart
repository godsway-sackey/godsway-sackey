import 'package:flutter_test/flutter_test.dart';
import 'package:soos_openqual/data/vault/vault_cipher.dart';

void main() {
  test('vault envelope round-trips JSON with a fresh AES-256 key', () async {
    final cipher = VaultCipher();
    final key = await cipher.newKey();
    final envelope = await cipher.encryptJson({
      'schema_version': '1',
      'projects': [],
    }, key);

    expect(envelope.version, VaultEnvelope.currentVersion);
    expect(envelope.nonce, hasLength(12));
    expect(await cipher.decryptJson(envelope, key), {
      'schema_version': '1',
      'projects': [],
    });
  });

  test('tampered ciphertext is rejected rather than read as data', () async {
    final cipher = VaultCipher();
    final key = await cipher.newKey();
    final envelope = await cipher.encryptJson({'projects': []}, key);
    final tampered = VaultEnvelope(
      version: envelope.version,
      nonce: envelope.nonce,
      cipherText: [...envelope.cipherText]..[0] ^= 1,
      mac: envelope.mac,
    );

    expect(
      () => cipher.decryptJson(tampered, key),
      throwsA(isA<VaultIntegrityException>()),
    );
  });

  test(
    'serialised envelope preserves the authenticated payload fields',
    () async {
      final cipher = VaultCipher();
      final key = await cipher.newKey();
      final envelope = await cipher.encryptJson({'projects': []}, key);
      final restored = VaultEnvelope.fromJson(envelope.toJson());

      expect(await cipher.decryptJson(restored, key), {'projects': []});
    },
  );
}
