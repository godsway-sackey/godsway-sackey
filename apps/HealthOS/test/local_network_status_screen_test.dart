import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/settings/domain/local_network_diagnostics.dart';
import 'package:health_centre_app/src/features/settings/presentation/local_network_status_screen.dart';

void main() {
  testWidgets('shows real IP and clear no-listener state', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LocalNetworkStatusScreen(
        inspector: () async => const LocalNetworkSnapshot(
          supported: true,
          addresses: [
            LocalDeviceAddress(interfaceName: 'Wi-Fi', ipv4: '192.168.50.21'),
          ],
          listener: LocalHubListenerStatus.notListening,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('192.168.50.21'), findsOneWidget);
    expect(find.text('Hub not running'), findsOneWidget);
    expect(find.textContaining('Staff phones cannot connect'), findsOneWidget);
    expect(find.byKey(const Key('refresh_local_network')), findsOneWidget);
    expect(find.textContaining('Pairing Code'), findsNothing);
  });

  testWidgets('open port is not falsely called a verified hub', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LocalNetworkStatusScreen(
        inspector: () async => const LocalNetworkSnapshot(
          supported: true,
          addresses: [
            LocalDeviceAddress(interfaceName: 'en0', ipv4: '10.5.6.7'),
          ],
          listener: LocalHubListenerStatus.tcpOpenUnverified,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('TCP port 8080 open — hub not verified'), findsOneWidget);
    expect(find.text('https://10.5.6.7:8080'), findsOneWidget);
    expect(find.textContaining('Do not pair devices'), findsOneWidget);
  });

  testWidgets('browser cannot invent native interface addresses',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LocalNetworkStatusScreen(
        inspector: () async => const LocalNetworkSnapshot(
          supported: false,
          addresses: [],
          listener: LocalHubListenerStatus.unsupported,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('available in the installed'), findsOneWidget);
    expect(find.text('Cannot inspect hub from browser'), findsOneWidget);
    expect(find.byKey(const Key('lan_ip_192.168.1.10')), findsNothing);
  });
}
