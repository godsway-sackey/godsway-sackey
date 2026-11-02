import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/nhis/domain/claims.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_claim_qr.dart';

void main() {
  group('NhisClaimQrPayload & NhisQrEncoder (Health Centre)', () {
    final testClaim = NhisClaimDraft(
      id: 'CLM-2026-HC-001',
      encounterId: 'ENC-998822',
      patientId: 'PAT-443311',
      patientFullName: 'Kwame Mensah',
      nhisNumber: '88776655',
      cccNumber: '13333',
      visitDate: DateTime(2026, 10, 6),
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
      facilityName: 'Kpedze Health Centre',
      facilityCode: '03-04-00122',
      schemeCode: '1101',
      folderNumber: 'HC/26/041',
      dateOfBirth: '2004-03-01',
      gender: 'Male',
      clinicianName: 'Dr. Mensah K. (MO)',
      clinicianId: 'MO-GH-1092',
    );

    test('buildPayload generates an authorized opaque URL with NO patient PHI', () {
      final payload = NhisClaimQrPayload.buildPayload(testClaim);

      // Verify URL structure
      expect(payload, startsWith('https://claims.nhis.gov.gh/verify?'));
      expect(payload, contains('claimRef=CLM-2026-HC-001'));
      expect(payload, contains('hiCode=03-04-00122'));
      expect(payload, contains('auth='));

      // STRICT PRIVACY CHECK: Verify NO readable patient details in payload
      expect(payload.contains('Kwame'), isFalse, reason: 'Patient name must not be in QR payload');
      expect(payload.contains('Mensah'), isFalse, reason: 'Patient surname must not be in QR payload');
      expect(payload.contains('88776655'), isFalse, reason: 'NHIS number must not be in QR payload');
      expect(payload.contains('HC/26/041'), isFalse, reason: 'Folder number must not be in QR payload');
      expect(payload.contains('2004-03-01'), isFalse, reason: 'DOB must not be in QR payload');
      expect(payload.contains('Malaria'), isFalse, reason: 'Diagnosis must not be in QR payload');
      expect(payload.contains('Paracetamol'), isFalse, reason: 'Medicines must not be in QR payload');

      expect(NhisClaimQrPayload.verifyNoReadablePhi(payload, testClaim), isTrue);
    });

    test('NhisQrEncoder produces a valid 33x33 boolean matrix', () {
      final payload = NhisClaimQrPayload.buildPayload(testClaim);
      final matrix = NhisQrEncoder.encode(payload);

      expect(matrix.length, equals(33));
      for (final row in matrix) {
        expect(row.length, equals(33));
      }

      // Check finder pattern at top-left (7x7 outer square)
      expect(matrix[0][0], isTrue);
      expect(matrix[0][6], isTrue);
      expect(matrix[6][0], isTrue);
      expect(matrix[6][6], isTrue);
      // Center module of finder pattern
      expect(matrix[3][3], isTrue);
    });

    test('NhisQrEncoder.toSvg generates valid SVG markup', () {
      final payload = NhisClaimQrPayload.buildPayload(testClaim);
      final svg = NhisQrEncoder.toSvg(payload, size: 80);

      expect(svg, startsWith('<svg '));
      expect(svg, endsWith('</svg>'));
      expect(svg, contains('viewBox="0 0 33 33"'));
      expect(svg, contains('width="80.0"'));
      expect(svg, contains('<path fill="#000000"'));
    });

    testWidgets('NhisClaimQrWidget builds and paints correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: NhisClaimQrWidget(claim: testClaim, size: 80),
            ),
          ),
        ),
      );

      expect(find.byType(NhisClaimQrWidget), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });
  });
}
