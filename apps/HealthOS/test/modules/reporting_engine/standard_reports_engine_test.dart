import 'package:health_centre_app/gs_reporting_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StandardReportHtmlEngine GHS Returns', () {
    test('Malaria report header has no Ghana coat of arms or shield SVG', () {
      final template = StandardReportHtmlEngine.getRawTemplate('GHS-NMCP-M01');
      expect(template, isNotNull);
      expect(template, contains('MONTHLY MALARIA DATA RETURNS'));
      // Verify coat of arms svg was removed
      expect(template, isNot(contains('<svg class="w-16 h-14"')));
      expect(template, isNot(contains('fill="#f3f4f6"')));
      expect(template, isNot(contains('Saint George')));
      expect(template, contains('<div class="w-full text-center">'));
    });

    test('Health Promotion return resolves to official GHS-HP-M01 standard report', () {
      final template = StandardReportHtmlEngine.getRawTemplate('GHS-HP-M01');
      expect(template, isNotNull);
      expect(
        template,
        contains(
          'MONTHLY HEALTH WORKER REPORTING FORM FOR HEALTH PROMOTION ACTIVITIES',
        ),
      );
      expect(template, contains('size: A3 landscape;'));
      expect(template, contains('NAME OF HEALTH FACILITY:'));
    });

    test('HTC return resolves to official GHS-HTC-M01 standard report', () {
      final template = StandardReportHtmlEngine.getRawTemplate('GHS-HTC-M01');
      expect(template, isNotNull);
      expect(
        template,
        contains(
          'NATIONAL AIDS/ STI CONTROL PROGRAMME HIV TESTING AND COUNSELLING (HTC)',
        ),
      );
      expect(template, contains('size: A3 landscape;'));
      expect(template, contains('AGE GROUP'));
    });

    test('Metadata population works cleanly for GHS-HP-M01 and GHS-HTC-M01', () {
      const meta = StandardReportMetadata(
        facilityName: 'Kpassa Health Centre',
        subdistrict: 'Kpassa North',
        district: 'Nkwanta North',
        region: 'Oti Region',
        month: 'October',
        year: '2026',
      );

      final hpPopulated = StandardReportHtmlEngine.generateHtml(
        formCodeOrId: 'GHS-HP-M01',
        metadata: meta,
      );
      expect(hpPopulated, contains('Kpassa Health Centre'));
      expect(hpPopulated, contains('Oti Region'));

      final htcPopulated = StandardReportHtmlEngine.generateHtml(
        formCodeOrId: 'GHS-HTC-M01',
        metadata: meta,
      );
      expect(htcPopulated, contains('Kpassa Health Centre'));
      expect(htcPopulated, contains('Nkwanta North'));
    });

    test('All 10 templates populate Region, District, Sub-District and hide .no-print', () {
      const meta = StandardReportMetadata(
        facilityName: 'Godsway CHPS',
        subdistrict: 'Adidome Sub-District',
        district: 'Central Tongu',
        region: 'Volta Region',
        month: 'October',
        year: '2026',
      );
      for (final code in const [
        'GHS-MCH-FORMA',
        'GHS-FP-FORMB',
        'GHS-FP-FORMB2',
        'GHS-EPI-M01',
        'GHS-NCH-M01',
        'GHS-NMCP-M01',
        'GHS-CHO-M01',
        'GHS-NTD-M01',
        'GHS-HTC-M01',
        'GHS-HP-M01',
      ]) {
        final html = StandardReportHtmlEngine.generateHtml(
          formCodeOrId: code,
          metadata: meta,
        );
        expect(html, contains('Volta Region'), reason: 'Region missing in $code');
        expect(html, contains('Central Tongu'), reason: 'District missing in $code');
        expect(html, contains('Adidome Sub-District'), reason: 'Sub-District missing in $code');
        expect(html, contains('.no-print { display: none !important; }'));
      }
    });

    test('GHS-EPI-M01 populates Section 1, Section 2, Section 3 and Section 4 from cellValues', () {
      const meta = StandardReportMetadata(
        facilityName: 'Godsway CHPS',
        subdistrict: 'Adidome Sub-District',
        district: 'Central Tongu',
        region: 'Volta Region',
        month: 'October',
        year: '2026',
      );
      final html = StandardReportHtmlEngine.generateHtml(
        formCodeOrId: 'GHS-EPI-M01',
        metadata: meta,
        cellValues: const {
          'EPI_POP_A': 12000,
          'EPI_INFANTS_ANNUAL_B': 480,
          'EPI_INFANTS_MONTHLY_C': 40,
          'EPI_PREG_ANNUAL_D': 480,
          'EPI_PREG_MONTHLY_E': 40,
          'EPI_CHILDREN_12_23_ANNUAL': 456,
          'EPI_CHILDREN_12_23_MONTHLY': 38,
          'EPI_PERSONS_15_PLUS_ANNUAL': 7200,
          'EPI_FIXED_PLANNED': 4,
          'EPI_FIXED_CONDUCTED': 3,
          'EPI_OUTREACH_PLANNED': 2,
          'EPI_OUTREACH_CONDUCTED': 2,
          'EPI_SCHOOL_PLANNED': 1,
          'EPI_SCHOOL_CONDUCTED': 1,
          'EPI_COV_MONTHLY_BCG': '85.0',
          'EPI_BCG': 34,
          'EPI_BCG_U12': 34,
        },
      );
      expect(html, contains('>12000<'));
      expect(html, contains('>480<'));
      expect(html, contains('>40<'));
      expect(html, contains('>7200<'));
      expect(html, contains('>4<'));
      expect(html, contains('>3<'));
      expect(html, contains('>85.0<'));
      expect(html, contains('>34<'));
    });
  });
}

