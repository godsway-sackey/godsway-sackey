import 'local_network_diagnostics.dart';

/// Browsers cannot inspect host interfaces or enumerate TCP listeners.
Future<LocalNetworkSnapshot> inspectLocalNetwork() async =>
    const LocalNetworkSnapshot(
      supported: false,
      addresses: [],
      listener: LocalHubListenerStatus.unsupported,
    );
