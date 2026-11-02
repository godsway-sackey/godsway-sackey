import 'package:test/test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

void main() {
  test('shared identity, folder, date and phone utilities', () {
    final id = uuidV7(now: DateTime.utc(2026, 10, 9));
    expect(id[14], '7');
    expect(const FolderNumber(123, 2026).display, '123/26');
    expect(formatGhanaDate(DateTime.utc(2026, 10, 9)), '09-10-2026');
    expect(parseGhanaDate('09-10-2026'), DateTime(2026, 10, 9));
    expect(normalisePhone('024 123 4567', countryCode: 'GH')!.e164,
        '+233241234567');
    expect(normalisePhone('0803 123 4567', countryCode: 'NG')!.e164,
        '+2348031234567');
  });
}
