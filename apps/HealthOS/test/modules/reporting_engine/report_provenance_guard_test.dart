import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_reporting_engine.dart';

const syntheticMeta = StandardReportMetadata(
  facilityName: 'Synthetic Teaching CHPS',
  subdistrict: 'Fictional Subdistrict',
  district: 'Fictional District',
  region: 'Fictional Region',
  month: 'October',
  year: '2026',
);

Iterable<String> numericReportCells(String html) {
  final matches = RegExp(
    r'<td[^>]*class="[^"]*cell-data[^"]*"[^>]*>\s*([^<]*)\s*</td>',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(html);
  return matches.map((match) => match.group(1)!.trim())
      .where((value) => RegExp(r'^\d+(?:\.\d+)?$').hasMatch(value));
}

void main() {
  test('no report infers zero when a clinical source is absent', () {
    for (final code in const [
      'GHS-MCH-FORMA', 'GHS-FP-FORMB', 'GHS-FP-FORMB2',
      'GHS-EPI-M01', 'GHS-NCH-M01', 'GHS-NMCP-M01', 'GHS-NTD-M01',
      'GHS-HP-M01', 'GHS-HTC-M01',
    ]) {
      final html = StandardReportHtmlEngine.generateHtml(
        formCodeOrId: code,
        metadata: syntheticMeta,
      );
      expect(html, contains('Synthetic Teaching CHPS'));
      expect(numericReportCells(html), isEmpty,
          reason: '$code must leave unsupported numeric cells blank');
    }
  });

  test('one ANC booking total does not manufacture trimester, visit or IPT counts', () {
    final html = StandardReportHtmlEngine.generateHtml(
      formCodeOrId: 'GHS-MCH-FORMA',
      metadata: syntheticMeta,
      cellValues: const {'ANC_REGISTRANTS_TOTAL': 987654},
    );
    final values = numericReportCells(html).toList();
    expect(values, contains('987654'));
    expect(values.where((v) => v != '987654'), isEmpty,
        reason: 'One sourced booking count cannot imply other ANC indicators');
  });

  test('a sourced confirmed zero remains a zero, not an unknown blank', () {
    final html = StandardReportHtmlEngine.generateHtml(
      formCodeOrId: 'GHS-MCH-FORMA',
      metadata: syntheticMeta,
      cellValues: const {'ANC_REGISTRANTS_TOTAL': 0},
    );
    expect(numericReportCells(html), contains('0'));
  });

  test('family planning issue quantity must not be divided into invented sex/visit splits', () {
    final html = StandardReportHtmlEngine.generateHtml(
      formCodeOrId: 'GHS-FP-FORMB',
      metadata: syntheticMeta,
      cellValues: const {'FP_DEPODISP': 987654},
    );
    final values = numericReportCells(html).toList();
    expect(values, contains('987654'));
    expect(values.where((v) => v != '987654'), isEmpty);
  });

  test('HTC total without age/sex provenance creates no distributions', () {
    final html = StandardReportHtmlEngine.generateHtml(
      formCodeOrId: 'GHS-HTC-M01',
      metadata: syntheticMeta,
      cellValues: const {'HTC_TESTED_TOTAL': 987654},
    );
    expect(numericReportCells(html), isEmpty);
  });

  test('explicit blank-to-zero request is rejected as unaudited', () {
    expect(
      () => StandardReportHtmlEngine.generateHtml(
        formCodeOrId: 'GHS-MCH-FORMA',
        metadata: syntheticMeta,
        fillEmptyCellsWithZero: true,
      ),
      throwsArgumentError,
    );
  });
}
