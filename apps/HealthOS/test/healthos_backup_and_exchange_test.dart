import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/healthos_backup_manager.dart';
import 'package:health_centre_app/src/features/settings/presentation/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('HealthOsBackupManager Tests', () {
    test('exportVault contains snapshot data across all domains', () async {
      final vault = await HealthOsBackupManager.exportVault();
      expect(vault.facilityId, isNotEmpty);
      expect(vault.facilityName, isNotEmpty);
      expect(vault.data.containsKey('patients'), isTrue);
      expect(vault.data.containsKey('stockItems'), isTrue);
      expect(vault.data.containsKey('claimDrafts'), isTrue);
      expect(vault.summary['patients'], greaterThan(0));
    });

    test('exportEncryptedBackupJson and importAndRestoreEncryptedBackup roundtrip', () async {
      const passphrase = 'Admin@SafePassword2026';

      final encryptedJson = await HealthOsBackupManager.exportEncryptedBackupJson(
        passphrase: passphrase,
      );

      expect(HealthOsEncryptedEnvelope.looksLike(encryptedJson), isTrue);

      // Verify wrong passphrase is rejected
      expect(
        () => HealthOsBackupManager.importAndRestoreEncryptedBackup(
          encryptedJson,
          passphrase: 'WrongPassword',
        ),
        throwsA(isA<StateError>()),
      );

      // Verify correct passphrase restores report successfully
      final report = await HealthOsBackupManager.importAndRestoreEncryptedBackup(
        encryptedJson,
        passphrase: passphrase,
      );

      expect(report.totalRecords, greaterThan(0));
      expect(report.patients, greaterThan(0));
      expect(report.stockItems, greaterThan(0));
    });

    test('exportPatientExchangeBundle and importPatientExchangeBundle roundtrip', () async {
      final patients = await HealthCentreLocalStore.instance.patients.getPatients();
      expect(patients, isNotEmpty);

      final patient = patients.first;
      final bundle = await HealthOsBackupManager.exportPatientExchangeBundle(patient.id);

      expect(bundle.patient['id'], equals(patient.id));
      expect(bundle.patient['fullName'], equals(patient.fullName));

      final jsonStr = bundle.encode();
      expect(HealthOsExchangeBundle.looksLike(jsonStr), isTrue);

      // Test importing into store
      final resultMsg = await HealthOsBackupManager.importPatientExchangeBundle(jsonStr);
      expect(resultMsg, contains('Imported clinical exchange record'));
    });
  });

  group('SettingsScreen Backup & Restore UI', () {
    testWidgets('renders Backup, Restore and Exchange action cards', (tester) async {
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(
            onNavigate: (_) {},
            onResetData: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find Data Backup, Restore & Clinical Exchange navigation card on Settings home
      expect(find.byKey(const Key('settings_data_management')), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_cloud_backup')), findsNothing);

      // Navigate into Data Backup, Restore & Clinical Exchange screen
      await tester.tap(find.byKey(const Key('settings_data_management')));
      await tester.pumpAndSettle();

      expect(find.text('DATA BACKUP, RESTORE & CLINICAL EXCHANGE'), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_cloud_backup')), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_cloud_restore')), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_export_backup')), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_import_backup')), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_export_bundle')), findsOneWidget);
      expect(find.byKey(const Key('btn_settings_import_bundle')), findsOneWidget);
    });
  });
}
