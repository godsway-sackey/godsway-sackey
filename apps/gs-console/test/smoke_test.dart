import 'package:flutter_test/flutter_test.dart';
import 'package:healthos_owner_console/main.dart';

void main() {
  testWidgets('owner console presents restricted sign in', (tester) async {
    await tester.pumpWidget(const OwnerConsoleApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('GS Console'), findsWidgets);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
