import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myhealth/src/models/consent_grant.dart';
import 'package:myhealth/src/models/resource_expense.dart';
import 'package:myhealth/src/models/trial_protocol.dart';
import 'package:myhealth/src/services/myhealth_local_store.dart';
import 'package:myhealth/src/services/myhealth_service.dart';

void main() {
  group('Data Protection, Consent Grants & Independent Permissions (Doc 06)', () {
    late MyHealthLocalStore store;
    late MyHealthService service;

    setUp(() {
      store = MyHealthLocalStore.inMemory();
      service = MyHealthService(store: store);
    });

    tearDown(() {
      store.close();
    });

    test('Independent optional permissions default to OFF (Doc 06 §6.1)', () {
      final prefs = service.getPreferences();
      expect(prefs.researchMatching, isFalse);
      expect(prefs.aiModelTraining, isFalse);
      expect(prefs.routineFacilityUpload, isFalse);
      expect(prefs.anonymisedDataLeasing, isFalse);
      expect(prefs.publicHealthHeatmaps, isFalse);
    });

    test('Updating independent permissions preserves default boundaries', () {
      service.updatePreferences(aiModelTraining: true);
      final updated = service.getPreferences();
      expect(updated.aiModelTraining, isTrue);
      expect(updated.researchMatching, isFalse);
      expect(updated.routineFacilityUpload, isFalse);
    });

    test('ConsentGrant lifecycle: add, query, and revoke (Doc 06 §6.2)', () {
      final grant = ConsentGrant(
        id: EntityId.generate('GRANT'),
        subjectId: 'PAT-SELF-001',
        principalId: 'PAT-SELF-001',
        recipientType: 'research_consortium',
        recipientId: 'RECIP-DCT-01',
        recipientName: 'Decentralized Clinical Trials Consortium',
        purpose: 'Observational hypertension research study #442',
        dataCategories: ['blood_pressure', 'activity', 'sleep'],
        startDate: DateTime.utc(2026, 1, 1),
        endDate: DateTime.utc(2026, 12, 31),
        expiresAt: DateTime.utc(2026, 12, 31),
        status: 'active',
        legalBasis: 'consent',
        affirmativeConsentRecorded: true,
        consentTextVersion: 'v1.0-ghana-dpa',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      service.addConsentGrant(grant);
      final grants = service.getConsentGrants(subjectId: 'PAT-SELF-001');
      expect(grants.length, equals(1));
      expect(grants.first.status, equals('active'));
      expect(grants.first.dataCategories, contains('blood_pressure'));

      // Revocation
      service.revokeConsentGrant(grant.id.value);
      final afterRevocation = service.getConsentGrants(subjectId: 'PAT-SELF-001');
      expect(afterRevocation.length, equals(1));
      expect(afterRevocation.first.status, equals('revoked'));
      expect(afterRevocation.first.revokedAt, isNotNull);
    });
  });

  group('Resource & Financial Expense Science (Doc 05)', () {
    late MyHealthLocalStore store;
    late MyHealthService service;

    setUp(() {
      store = MyHealthLocalStore.inMemory();
      service = MyHealthService(store: store);
    });

    tearDown(() {
      store.close();
    });

    test('ResourceExpense records ISO 4217 minor units, actual/estimate status, and zero handling', () {
      // Direct out-of-pocket expense for 10 test strips in GHS (50 GHS = 5000 pesewas)
      final expensePaid = ResourceExpense(
        id: EntityId.generate('EXP'),
        subjectId: 'SELF',
        activityId: 'CHECKIN-SESSION-001',
        category: 'glucose_test_strip',
        quantity: 10,
        unit: 'strips',
        costStatus: 'actual_paid',
        currency: 'GHS',
        cashOutlayMinor: 5000,
        payer: 'account_owner',
        isEstimate: false,
        isExplicitZero: false,
        recordedAt: DateTime.utc(2026, 10, 20),
        notes: 'Purchased from local pharmacy',
      );

      service.addResourceExpense(expensePaid);

      // Explicit confirmed zero cost
      final expenseZero = ResourceExpense(
        id: EntityId.generate('EXP'),
        subjectId: 'SELF',
        activityId: 'CHECKIN-SESSION-002',
        category: 'general_care',
        quantity: 0,
        unit: 'session',
        costStatus: 'no_cost_declared',
        currency: 'GHS',
        cashOutlayMinor: 0,
        payer: 'account_owner',
        isEstimate: false,
        isExplicitZero: true,
        recordedAt: DateTime.utc(2026, 10, 20),
        notes: 'User explicitly confirmed no supplies or transport cost consumed',
      );

      service.addResourceExpense(expenseZero);

      final expenses = service.getResourceExpenses();
      expect(expenses.length, equals(2));

      final paid = expenses.firstWhere((e) => e.category == 'glucose_test_strip');
      expect(paid.cashOutlayMinor, equals(5000));
      expect(paid.currency, equals('GHS'));
      expect(paid.isExplicitZero, isFalse);

      final zero = expenses.firstWhere((e) => e.isExplicitZero);
      expect(zero.cashOutlayMinor, equals(0));
      expect(zero.costStatus, equals('no_cost_declared'));
    });
  });

  group('N-of-1 Personal Discovery & Protocols (Doc 07)', () {
    late MyHealthLocalStore store;
    late MyHealthService service;

    setUp(() {
      store = MyHealthLocalStore.inMemory();
      service = MyHealthService(store: store);
    });

    tearDown(() {
      store.close();
    });

    test('TrialProtocol stores design type, baseline days, outcome metric, and safety bounds', () {
      final protocol = TrialProtocol(
        id: EntityId.generate('TRIAL'),
        subjectId: 'PAT-SELF-001',
        type: 'a_b_comparison',
        goal: 'Morning Walking vs Resting Blood Pressure',
        interventions: const [
          TrialInterventionArm(arm: 'A', description: 'Usual morning routine (sedentary)'),
          TrialInterventionArm(arm: 'B', description: '30-minute brisk morning walk'),
        ],
        primaryMetric: 'blood_pressure',
        primaryUnit: 'mmHg',
        direction: 'lower_is_better',
        baselineDays: 7,
        periods: const [
          TrialPeriod(arm: 'A', days: 14),
          TrialPeriod(arm: 'B', days: 14),
        ],
        washoutRequired: true,
        washoutDays: 3,
        washoutRationale: 'Allow blood pressure return to pre-exercise baseline',
        safetyReview: 'synthetic_example_not_clinically_approved',
        createdAt: DateTime.utc(2026, 10, 20),
      );

      service.addTrialProtocol(protocol);
      final protocols = service.getTrialProtocols(subjectId: 'PAT-SELF-001');
      expect(protocols.length, equals(1));

      final active = protocols.first;
      expect(active.type, equals('a_b_comparison'));
      expect(active.baselineDays, equals(7));
      expect(active.washoutDays, equals(3));
      expect(active.washoutRequired, isTrue);
      expect(active.totalPlannedDays, equals(7 + 14 + 14 + 3)); // 38 days
      expect(active.direction, equals('lower_is_better'));
    });
  });
}
