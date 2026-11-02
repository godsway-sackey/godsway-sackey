import 'dart:async';
import 'dart:io';

import 'local_network_diagnostics.dart';

bool _isPrivateIpv4(String value) {
  final octets = value.split('.').map(int.tryParse).toList(growable: false);
  if (octets.length != 4 || octets.any((o) => o == null || o < 0 || o > 255)) {
    return false;
  }
  final a = octets[0]!;
  final b = octets[1]!;
  return a == 10 ||
      (a == 172 && b >= 16 && b <= 31) ||
      (a == 192 && b == 168);
}

Future<LocalHubListenerStatus> _checkLocalPort() async {
  Socket? socket;
  try {
    socket = await Socket.connect(
      InternetAddress.loopbackIPv4,
      8080,
      timeout: const Duration(seconds: 2),
    );
    // Listening alone never proves this is our TLS hub. Do not grant access
    // or claim the endpoint is ready without certificate/identity checks.
    return LocalHubListenerStatus.tcpOpenUnverified;
  } on SocketException {
    return LocalHubListenerStatus.notListening;
  } on TimeoutException {
    return LocalHubListenerStatus.unknown;
  } catch (_) {
    return LocalHubListenerStatus.unknown;
  } finally {
    socket?.destroy();
  }
}

Future<LocalNetworkSnapshot> inspectLocalNetwork() async {
  try {
    final interfaces = await NetworkInterface.list(
      includeLoopback: false,
      includeLinkLocal: false,
      type: InternetAddressType.IPv4,
    );
    final seen = <String>{};
    final addresses = <LocalDeviceAddress>[];
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (!_isPrivateIpv4(address.address)) continue;
        if (seen.add('${interface.name}:${address.address}')) {
          addresses.add(LocalDeviceAddress(
            interfaceName: interface.name,
            ipv4: address.address,
          ));
        }
      }
    }
    addresses.sort((a, b) => a.interfaceName.compareTo(b.interfaceName));
    return LocalNetworkSnapshot(
      supported: true,
      addresses: addresses,
      listener: await _checkLocalPort(),
    );
  } catch (_) {
    // Never manufacture a LAN IP, pairing code or a healthy hub status.
    return const LocalNetworkSnapshot(
      supported: true,
      addresses: [],
      listener: LocalHubListenerStatus.unknown,
      error: 'Unable to inspect this device’s network interfaces.',
    );
  }
}
