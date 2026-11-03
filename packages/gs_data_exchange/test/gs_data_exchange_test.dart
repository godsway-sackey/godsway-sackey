import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gs_data_exchange/gs_data_exchange.dart';

void main() {
  const content = '{"patients":[{"id":"test-patient","name":"Synthetic"}]}';
  Future<String> pack() => GsEncryptedExchange.encrypt(
    json: content,
    passphrase: 'correct-horse-test-key',
    appId: 'gs-emr',
    facilityId: 'facility-a',
    purpose: 'share',
  );

  test('encrypted JSON round-trips without exposing patient content', () async {
    final encrypted = await pack();
    expect(encrypted.contains('Synthetic'), false);
    final clear = await GsEncryptedExchange.decrypt(
      encryptedJson: encrypted,
      passphrase: 'correct-horse-test-key',
      expectedAppId: 'gs-emr',
      expectedFacilityId: 'facility-a',
    );
    expect(clear, content);
  });

  test('wrong passphrase, facility and tampering fail closed', () async {
    final encrypted = await pack();
    await expectLater(
      GsEncryptedExchange.decrypt(
        encryptedJson: encrypted,
        passphrase: 'bad-password',
        expectedAppId: 'gs-emr',
        expectedFacilityId: 'facility-a',
      ),
      throwsA(anything),
    );
    await expectLater(
      GsEncryptedExchange.decrypt(
        encryptedJson: encrypted,
        passphrase: 'correct-horse-test-key',
        expectedAppId: 'gs-emr',
        expectedFacilityId: 'facility-b',
      ),
      throwsFormatException,
    );
    final object = jsonDecode(encrypted) as Map<String, dynamic>;
    (object['cipher'] as Map<String, dynamic>)['ciphertext'] =
        base64Encode([1, 2, 3, 4]);
    await expectLater(
      GsEncryptedExchange.decrypt(
        encryptedJson: jsonEncode(object),
        passphrase: 'correct-horse-test-key',
        expectedAppId: 'gs-emr',
        expectedFacilityId: 'facility-a',
      ),
      throwsA(anything),
    );
  });
}
