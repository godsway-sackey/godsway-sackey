import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:healthos_owner_console/main.dart';

class ForbiddenOwnerClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(
        Stream.value(utf8.encode('{"error":{"code":"forbidden"}}')),
        403,
        headers: {'content-type': 'application/json'},
      );
}

void main() {
  testWidgets('owner identity stays signed in and explains 403 owner authority',
      (tester) async {
    await tester.pumpWidget(OwnerConsoleApp(
      api: OwnerApi(client: ForbiddenOwnerClient(), origin: 'https://api.example'),
      initiallyAuthenticated: true,
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Authenticated, but this identity does not have Platform Owner access'), findsOneWidget);
    expect(find.text('Sign in as platform owner'), findsNothing);
    expect(find.byIcon(Icons.logout), findsOneWidget);
  });
}
