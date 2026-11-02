import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/nhis/domain/claims.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_claim_print_layout.dart';

void main() {
  group('NhisClaimPrintLayout (Health Centre)', () {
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
        NhisClaimItem(
          itemCode: 'AMOX01A',
          description: 'Amoxicillin Cap 500mg',
          category: 'MEDICINE',
          quantity: 15,
          unitPriceGhs: 0.50,
          totalAmountGhs: 7.50,
        ),
      ],
      totalClaimGhs: 36.80,
      facilityName: 'Kpedze Health Centre',
      facilityCode: '03-04-00122',
      schemeCode: '1101',
      folderNumber: 'HC/26/041',
      dateOfBirth: '2004-03-01',
      gender: 'Male',
      clinicianName: 'Dr. Mensah K. (MO)',
      clinicianId: 'MO-GH-1092',
    );

    test('generateA4Html generates valid, well-structured A4 printable HTML', () {
      final html = NhisClaimPrintLayout.generateA4Html(testClaim);

      // Structure checks
      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('<html lang="en">'));
      expect(html, contains('</html>'));
      expect(html, contains('@page {'));
      expect(html, contains('size: A4 portrait;'));

      // Header checks
      expect(html, contains('NATIONAL HEALTH INSURANCE SCHEME'));
      expect(html, contains('PRIMARY CARE CLAIM FORM'));
      expect(html, contains('National Health Insurance Authority'));

      // Facility details & HI Code boxes
      expect(html, contains('Kpedze Health Centre'));
      expect(html, contains('HI Code'));
      expect(html, contains('<span class="char-box">0</span><span class="char-box">3</span>'));
      expect(html, contains('<span class="char-box">0</span><span class="char-box">4</span>'));
      expect(html, contains('<span class="char-box">0</span><span class="char-box">0</span><span class="char-box">1</span><span class="char-box">2</span><span class="char-box">2</span>'));

      // Client info & segmented boxes
      expect(html, contains('<span class="char-box">M</span><span class="char-box">E</span><span class="char-box">N</span><span class="char-box">S</span><span class="char-box">A</span><span class="char-box">H</span>'));
      expect(html, contains('<span class="char-box">K</span><span class="char-box">W</span><span class="char-box">A</span><span class="char-box">M</span><span class="char-box">E</span>'));
      expect(html, contains('<span class="char-box">8</span><span class="char-box">8</span><span class="char-box">7</span><span class="char-box">7</span><span class="char-box">6</span><span class="char-box">6</span><span class="char-box">5</span><span class="char-box">5</span>'));
      expect(html, contains('<span class="char-box">H</span><span class="char-box">C</span><span class="char-box">/</span><span class="char-box">2</span><span class="char-box">6</span><span class="char-box">/</span><span class="char-box">0</span><span class="char-box">4</span>'));
      expect(html, contains('char-box'));
      expect(html, contains('check-box'));

      // Services / Attendance / CCC
      expect(html, contains('<span class="char-box">1</span><span class="char-box">3</span><span class="char-box">3</span><span class="char-box">3</span><span class="char-box">3</span>')); // CCC number

      // Diagnoses table
      expect(html, contains('<span class="char-box">O</span><span class="char-box">P</span><span class="char-box">D</span><span class="char-box">C</span><span class="char-box">0</span><span class="char-box">6</span><span class="char-box">A</span>'));
      expect(html, contains('<span class="char-box">1</span><span class="char-box">F</span><span class="char-box">4</span><span class="char-box">Z</span>'));
      expect(html, contains('Malaria uncomplicated'));

      // Medicines table
      expect(html, contains('Paracetamol Tab 500mg'));
      expect(html, contains('PARA01A'));
      expect(html, contains('4.40'));
      expect(html, contains('Amoxicillin Cap 500mg'));
      expect(html, contains('AMOX01A'));
      expect(html, contains('7.50'));

      // Financial summary
      expect(html, contains('TOTAL'));
      expect(html, contains('<span class="char-box">3</span><span class="char-box">6</span><span style="font-weight: bold; margin: 0 1px;">.</span><span class="char-box">8</span><span class="char-box">0</span>'));

      // Clinician signature
      expect(html, contains('Dr. Mensah K. (MO)'));
      expect(html, contains('MO-GH-1092'));

      // Embedded QR Code SVG
      expect(html, contains('<svg '));
      expect(html, contains('shape-rendering="crispEdges"'));
    });

    test('generateA4Html warns when CCC is missing without breaking layout', () {
      final missingCccClaim = testClaim.copyWith(cccNumber: '');
      final html = NhisClaimPrintLayout.generateA4Html(missingCccClaim);

      expect(html, contains('MISSING CCC'));
      expect(html, contains('border: 1.5px dashed #b91c1c'));
      expect(html, contains('<!DOCTYPE html>'));
    });
  });
}
