import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all supplied source artifacts are accounted for', () async {
    expect(rchSourceArtifacts.length, 19);
    await const RchSourceCatalog().validateCatalog();
  });
  test('ANC preserved schemas match exact SHA-256 hashes', () async {
    final hashes = await const RchSourceCatalog().verifyAncPreservedHashes();
    expect(hashes.length, 6);
    expect(hashes['ghs_anc_registration_visit1.schema.json'],
        '0f83e296e13774a5b6180799e38e048ff185d37db00f0489123ac9e46f643732');
    expect(hashes['ghs_anc_subsequent_visit.schema.json'],
        'de39f1c01f3521809e6092092324d7fb97606db7fc9eb9cf43a516e6ec17f613');
  });
  test('ANC registration retains original source fields', () async {
    final json = await const RchSourceCatalog().load('anc_register.form.json');
    final fields = extractRchFields(json['initialRegistration']);
    final paths = fields.map((f) => f.path).toSet();
    expect(fields.length, 20);
    expect(paths, containsAll(['bloodPressure', 'edd', 'hbAt36Weeks', 'sicklingStatus', 'vdrlStatus']));
  });
  test('FP register and logbook remain separate from Forms B and B2', () async {
    final catalog = const RchSourceCatalog();
    final log = await catalog.load('fp_daily_logbook.form.json');
    final report = await catalog.load('fp_form_b_monthly_returns.form.json');
    expect(log['artifactClass'], 'LOGBOOK');
    expect(report['artifactClass'], 'MONTHLY REPORT');
    expect(extractRchFields(log['rowFields']).map((f) => f.path), contains('status'));
  });
  test('Form A is a report and retains delivery/PNC reporting sections', () async {
    final schema = await const RchSourceCatalog().load('monthly_midwives_returns.form.json');
    expect(schema['artifactClass'], 'MONTHLY REPORT');
    final names = (schema['sections'] as List).map((s) => s['id']);
    expect(names, containsAll(['deliveries', 'type_delivery_postnatal', 'pmtct', 'referrals']));
  });
}
