import 'package:flutter_test/flutter_test.dart';
import 'package:myhealth/src/models/monitoring_catalogue_v1.dart';

void main() {
  test('monitoring catalogue exposes all 28 versioned groups without clinical rules', () {
    expect(monitoringCatalogueVersion, '1.0');
    expect(monitoringModulesV1, hasLength(28));
    expect(monitoringModulesV1.map((module) => module.id).toSet(), hasLength(28));
    expect(monitoringModulesV1.first.title, 'Weight, growth and body composition');
    expect(monitoringModulesV1.last.title, 'Social connection, care access and financial burden');
  });
}
