// Pure diagnostic contracts shared by native and web HealthOS EMR.
import 'local_network_diagnostics_stub.dart'
    if (dart.library.io) 'local_network_diagnostics_io.dart' as platform;

enum LocalHubListenerStatus {
  notListening,
  tcpOpenUnverified,
  unknown,
  unsupported,
}

class LocalDeviceAddress {
  const LocalDeviceAddress({
    required this.interfaceName,
    required this.ipv4,
  });

  final String interfaceName;
  final String ipv4;
}

class LocalNetworkSnapshot {
  const LocalNetworkSnapshot({
    required this.supported,
    required this.addresses,
    required this.listener,
    this.error,
  });

  final bool supported;
  final List<LocalDeviceAddress> addresses;

  /// Only checks for a local TCP listener on 127.0.0.1:8080. An open
  /// port does NOT authenticate a HealthOS service or permit clinical sync.
  final LocalHubListenerStatus listener;
  final String? error;
}

Future<LocalNetworkSnapshot> inspectLocalNetwork() =>
    platform.inspectLocalNetwork();
