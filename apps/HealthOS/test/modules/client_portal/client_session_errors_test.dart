import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:health_centre_app/src/modules/client_portal/main.dart';

class FailedFacilityClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(
        Stream.value(utf8.encode('{"error":{"code":"temporary_failure"}}')),
        503,
        headers: {'content-type': 'application/json'},
      );
}

void main() {
  testWidgets('client keeps a valid session after a facility data error',
      (tester) async {
    await tester.pumpWidget(ClientPortalApp(
      api: PortalApi(client: FailedFacilityClient(), origin: 'https://api.example'),
      initiallyAuthenticated: true,
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Signed in, but facility data could not load: temporary_failure'), findsOneWidget);
    expect(find.text('Sign in with HealthOS identity'), findsNothing);
    expect(find.text('HealthOS Overview'), findsOneWidget);
  });
}
