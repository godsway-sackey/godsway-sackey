import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/shared/widgets/update_banner.dart';

void main() {
  test('isNewerVersion compares semantic versions', () {
    expect(isNewerVersion('1.0.17', '1.0.16'), isTrue);
    expect(isNewerVersion('1.1.0', '1.0.99'), isTrue);
    expect(isNewerVersion('1.0.16', '1.0.16'), isFalse);
    expect(isNewerVersion('1.0.15', '1.0.16'), isFalse);
  });

  testWidgets('shows banner only when a newer release exists', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: UpdateBanner(
                fetchLatest: () async => '9.9.9', child: const Text('app')))));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('update_banner')), findsOneWidget);

    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: UpdateBanner(
                key: UniqueKey(),
                fetchLatest: () async => healthOsEmrVersion,
                child: const Text('app')))));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('update_banner')), findsNothing);
  });
}
