import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  group('WealthStore Tests', () {
    test('initializes with susu mode, 13% default yield, and default goals', () {
      final store = WealthStore();
      expect(store.activeMode, WealthMode.susu);
      expect(store.annualReturnRate, 0.13);
      expect(store.susuYears, 10);
      expect(store.susuDropPesewas, 2000);
      expect(store.savedGoals.length, 2);
    });

    test('toggles mode and recalculates outputs', () {
      final store = WealthStore();
      store.setActiveMode(WealthMode.pension);
      expect(store.activeMode, WealthMode.pension);

      store.setPensionBasicSalary(500000); // GH₵ 5,000
      expect(store.pensionResult.basicSalaryPesewas, 500000);
      expect(store.pensionResult.monthlyTaxSavingsPesewas, greaterThan(0));
    });

    test('saves and deletes wealth goals', () {
      final store = WealthStore();
      final initialCount = store.savedGoals.length;
      store.saveCurrentGoal('New Accra Warehouse');
      expect(store.savedGoals.length, initialCount + 1);
      expect(store.savedGoals.first.title, 'New Accra Warehouse');

      final savedId = store.savedGoals.first.id;
      store.deleteGoal(savedId);
      expect(store.savedGoals.length, initialCount);
    });

    test('yield rate stepper updates recalculate outputs immediately', () {
      final store = WealthStore();
      final prevFutureVal = store.susuResult.futureValuePesewas;

      // Increase yield from 13.0% to 15.0%
      store.setAnnualReturnRate(0.15);
      expect(store.annualReturnRate, 0.15);
      expect(store.susuResult.futureValuePesewas, greaterThan(prevFutureVal));

      // Decrease yield to 10.0%
      store.setAnnualReturnRate(0.10);
      expect(store.annualReturnRate, 0.10);
      expect(store.susuResult.futureValuePesewas, lessThan(prevFutureVal));
    });

    test('savings duration updates between 1 and 50 years and recalculates', () {
      final store = WealthStore();
      final prevFutureVal = store.susuResult.futureValuePesewas;

      // Step duration up to 20 years
      store.setSusuYears(20);
      expect(store.susuYears, 20);
      expect(store.susuResult.futureValuePesewas, greaterThan(prevFutureVal));

      // Upper bound clamp
      store.setSusuYears(60);
      expect(store.susuYears, 50);

      // Lower bound clamp
      store.setSusuYears(0);
      expect(store.susuYears, 1);
    });

    test('monthly frequency selection sets monthly default and recalculates', () {
      final store = WealthStore();
      store.setSusuFrequency(SusuFrequency.monthly);
      expect(store.susuFrequency, SusuFrequency.monthly);
      expect(store.susuDropPesewas, 50000); // Default GH₵ 500
      expect(store.susuResult.monthlyEquivalentPesewas, 50000);
    });

    test('submitSupportRequest enforces validation and consent', () async {
      final store = WealthStore();

      // Missing consent throws
      expect(
        () => store.submitSupportRequest(
          fullName: 'Kwame Mensah',
          phone: '0244123456',
          consentGiven: false,
        ),
        throwsA(isA<Exception>()),
      );

      // Short name throws
      expect(
        () => store.submitSupportRequest(
          fullName: 'K',
          phone: '0244123456',
          consentGiven: true,
        ),
        throwsA(isA<Exception>()),
      );

      // Invalid phone throws
      expect(
        () => store.submitSupportRequest(
          fullName: 'Kwame Mensah',
          phone: '123',
          consentGiven: true,
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('submitSupportRequest successfully posts to backend and stores inquiry', () async {
      final store = WealthStore();

      final mockClient = MockClient((request) async {
        expect(request.url.path, '/v1/wealth/support');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['fullName'], 'Kwame Mensah');
        expect(body['phone'], '0244123456');
        expect(body['consentGiven'], true);

        return http.Response(
          jsonEncode({
            'ok': true,
            'referralRef': 'GS-WLT-20261102-TEST1234',
            'status': 'received',
            'storedAt': '2026-11-02T10:00:00.000Z',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final result = await store.submitSupportRequest(
        fullName: 'Kwame Mensah',
        phone: '0244123456',
        consentGiven: true,
        apiOrigin: 'https://mock.test',
        client: mockClient,
      );

      expect(result['referralRef'], 'GS-WLT-20261102-TEST1234');
      expect(store.inquiries.length, 1);
      expect(store.inquiries.first['fullName'], 'Kwame Mensah');
    });
  });
}
