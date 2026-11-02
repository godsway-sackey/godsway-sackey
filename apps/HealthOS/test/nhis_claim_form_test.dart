import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/features/nhis/domain/claims.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_claim_form_screen.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_claim_qr.dart';

void main() {
  group('NhisClaimFormScreen (Health Centre)', () {
    final testClaim = NhisClaimDraft(
      id: 'CLM-2026-HC-001',
      encounterId: 'ENC-998822',
      patientId: 'PAT-443311',
      patientFullName: 'Kwame Mensah',
      nhisNumber: '88776655',
      cccNumber: '13333',
      visitDate: DateTime(2026, 10, 6),
      claimMonth: '2026-10',
      primaryDiagnosisCode: '1F4Z',
      primaryDiagnosisName: 'Malaria uncomplicated',
      gdrgCandidate: 'OPDC06A',
      items: const [
        NhisClaimItem(
          itemCode: 'PARA01A',
          description: 'Paracetamol Tab 500mg',
          category: 'MEDICINE',
          quantity: 20,
          unitPriceGhs: 0.22,
          totalAmountGhs: 4.40,
        ),
      ],
      totalClaimGhs: 29.30,
      validationStatus: 'VALIDATED',
      facilityName: 'Kpedze Health Centre',
      facilityCode: '03-04-00122',
      facilityLevel: 'Level B1 (Health Centre)',
      schemeCode: '1101',
      folderNumber: 'HC/26/041',
      dateOfBirth: '2004-03-01',
      gender: 'Male',
      clinicianName: 'Dr. Mensah K. (MO)',
      clinicianId: 'MO-GH-1092',
    );

    Widget createTestApp({required NhisClaimDraft claim}) {
      return MaterialApp(
        home: Scaffold(
          body: NhisClaimFormScreen(
            initialClaim: claim,
            onNavigate: (_) {},
            onBack: () {},
          ),
        ),
      );
    }

    testWidgets('renders all authentic paper sections and key claims data', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(claim: testClaim));
      await tester.pumpAndSettle();

      // Top App Bar / Actions
      expect(find.text('NHIS Claim Form'), findsOneWidget);
      expect(find.text('Print / Save PDF'), findsOneWidget);
      expect(find.text('Save Draft'), findsOneWidget);
      expect(find.text('Revalidate'), findsOneWidget);

      // Section 1: Facility & Header
      expect(find.text('Kpedze Health Centre'), findsOneWidget);
      expect(find.byType(NhisClaimQrWidget), findsOneWidget);

      // Section 2: Client Info
      expect(find.text('Kwame Mensah'), findsWidgets);
      expect(find.text('88776655'), findsWidgets);
      expect(find.text('HC/26/041'), findsWidgets);

      // Section 3: Services Provided & CCC
      expect(find.text('13333'), findsWidgets);

      // Section 4: Diagnoses
      expect(find.text('Malaria uncomplicated'), findsWidgets);
      expect(find.text('OPDC06A'), findsWidgets);

      // Section 5: Medicines
      expect(find.text('Paracetamol Tab 500mg'), findsWidgets);
      expect(find.text('PARA01A'), findsWidgets);

      // Section 6: Clinician & Signature
      expect(find.text('Dr. Mensah K. (MO)'), findsWidgets);
    });

    testWidgets('displays prominent missing CCC banner when CCC is absent', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final missingCccClaim = testClaim.copyWith(
        cccNumber: '',
        validationStatus: 'QUERY',
        validationMessages: ['Missing authentic Claim Check Code (CCC) from biometric terminal'],
      );

      await tester.pumpWidget(createTestApp(claim: missingCccClaim));
      await tester.pumpAndSettle();

      // Missing CCC alert banner
      expect(find.text('Missing Claim Check Code (CCC)'), findsOneWidget);
      expect(find.text('Update CCC'), findsOneWidget);

      // Tap Update CCC to open modal
      await tester.tap(find.text('Update CCC'));
      await tester.pumpAndSettle();

      expect(find.text('Update Claim Check Code (CCC)'), findsOneWidget);
      expect(find.text('Update & Revalidate'), findsOneWidget);

      // Enter new CCC
      await tester.enterText(find.byType(TextField), '99887766');
      await tester.pumpAndSettle();

      // Submit
      await tester.tap(find.text('Update & Revalidate'));
      await tester.pumpAndSettle();

      // Banner should disappear and new CCC should be shown
      expect(find.text('Missing Claim Check Code (CCC)'), findsNothing);
      expect(find.text('99887766'), findsWidgets);
    });

    testWidgets('allows saving draft and reopening claim', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(claim: testClaim));
      await tester.pumpAndSettle();

      // Tap Save Draft
      await tester.tap(find.text('Save Draft'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // SnackBar confirmation
      expect(find.textContaining('saved successfully'), findsOneWidget);
      await tester.pumpAndSettle();

      // Tap Reopen Claim
      expect(find.text('Reopen Claim'), findsOneWidget);
      await tester.tap(find.text('Reopen Claim'));
      await tester.pumpAndSettle();

      expect(find.textContaining('reopened for review'), findsOneWidget);
    });

    testWidgets('shows print preview dialog when print button is pressed', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(claim: testClaim));
      await tester.pumpAndSettle();

      // Tap Print / Save PDF
      await tester.tap(find.text('Print / Save PDF'));
      await tester.pumpAndSettle();

      // Should open dialog with print instructions
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Official A4 Printable Claim Document'), findsOneWidget);
    });

    testWidgets('renders cleanly without overflow on portrait mobile viewport (360x780)', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(claim: testClaim));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('NHIS Claim Form'), findsOneWidget);
      expect(find.text('Kpedze Health Centre'), findsOneWidget);
    });

    testWidgets('dynamically displays the configured facility name and provider code instead of fallback or demo name', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Save a configured facility
      await HealthCentreLocalStore.instance.facility.saveFacility(
        Facility(
          id: 'fac-godsway-chps-01',
          name: 'GODSWAY CHPS COMPOUND',
          district: 'Adaklu District',
          community: 'Adaklu Waya',
          nhiaProviderCode: '04-02-09911',
          createdAt: DateTime(2026, 1, 1),
        ),
      );

      // Even if the claim had a fallback or old demo facility name
      final demoClaim = testClaim.copyWith(
        facilityName: 'AWISA HEALTH CENTRE',
        facilityCode: '03-04-07139',
      );

      await tester.pumpWidget(createTestApp(claim: demoClaim));
      await tester.pumpAndSettle();

      expect(find.text('GODSWAY CHPS COMPOUND'), findsWidgets);
      expect(find.text('AWISA HEALTH CENTRE'), findsNothing);
    });
  });
}
