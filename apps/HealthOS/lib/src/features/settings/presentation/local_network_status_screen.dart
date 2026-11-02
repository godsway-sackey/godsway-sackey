import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/local_network_diagnostics.dart';

/// Read-only diagnostics. This screen NEVER starts an unprovisioned hub,
/// creates a pairing code or authorises patient data transfer.
class LocalNetworkStatusScreen extends StatefulWidget {
  const LocalNetworkStatusScreen({super.key, this.inspector});

  /// Allows deterministic, offline widget tests on every platform.
  final Future<LocalNetworkSnapshot> Function()? inspector;

  @override
  State<LocalNetworkStatusScreen> createState() =>
      _LocalNetworkStatusScreenState();
}

class _LocalNetworkStatusScreenState extends State<LocalNetworkStatusScreen> {
  late Future<LocalNetworkSnapshot> _snapshot;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _snapshot = (widget.inspector ?? inspectLocalNetwork)();
    });
  }

  Widget _section(String title, Widget child) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      );

  Widget _content(LocalNetworkSnapshot snapshot) {
    final listener = snapshot.listener;
    final isOpen = listener == LocalHubListenerStatus.tcpOpenUnverified;
    final statusText = switch (listener) {
      LocalHubListenerStatus.notListening => 'Hub not running',
      LocalHubListenerStatus.tcpOpenUnverified =>
        'TCP port 8080 open — hub not verified',
      LocalHubListenerStatus.unknown => 'Hub status unavailable',
      LocalHubListenerStatus.unsupported => 'Cannot inspect hub from browser',
    };
    final statusIcon = isOpen ? Icons.info_outline : Icons.warning_amber_rounded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(
          'This device’s local IP addresses',
          !snapshot.supported
              ? const Text(
                  'Network interface inspection is available in the installed '
                  'Windows, macOS and Android applications, not in the browser.',
                )
              : snapshot.addresses.isEmpty
                  ? Text(
                      snapshot.error ??
                          'No private Wi-Fi/LAN IPv4 address found. Connect this '
                              'device to the facility router or a compatible hotspot.',
                    )
                  : Column(
                      children: [
                        for (final address in snapshot.addresses)
                          ListTile(
                            key: Key('lan_ip_${address.ipv4}'),
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.wifi_outlined),
                            title: SelectableText(
                              address.ipv4,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 18),
                            ),
                            subtitle: Text('Network interface: ${address.interfaceName}'),
                            trailing: IconButton(
                              key: Key('copy_lan_ip_${address.ipv4}'),
                              tooltip: 'Copy IP address',
                              icon: const Icon(Icons.copy_outlined),
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: address.ipv4),
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('IP address copied'),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        const Text(
                          'If several addresses appear, use the one belonging '
                          'to the same Wi-Fi/router network as staff phones. '
                          'An IP address alone does not provide staff access.',
                        ),
                      ],
                    ),
        ),
        _section(
          'HealthOS local hub service',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(statusIcon,
                      color: isOpen ? Colors.orange.shade800 : Colors.red.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      statusText,
                      key: const Key('local_hub_status'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Diagnostic checks this device’s local TCP port 8080 only. '
                'It does not verify a HealthOS TLS certificate, server identity, '
                'facility membership or patient-record synchronisation.',
              ),
              const SizedBox(height: 8),
              if (listener == LocalHubListenerStatus.notListening)
                const Text(
                  'The EMR is installed, but no hub service is listening on '
                  'this computer. Staff phones cannot connect to it as a hub. '
                  'An authorised administrator must separately provision and '
                  'start the facility hub with its approved token and TLS keys.',
                ),
              if (isOpen && snapshot.addresses.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Possible local endpoint (UNVERIFIED):'),
                const SizedBox(height: 4),
                for (final address in snapshot.addresses)
                  SelectableText('https://${address.ipv4}:8080'),
                const SizedBox(height: 8),
                const Text(
                  'Do not pair devices or share clinical data until the '
                  'facility certificate and service identity are verified.',
                ),
              ],
            ],
          ),
        ),
        _section(
          'Connecting staff devices',
          const Text(
            '1. Choose one approved facility hub computer.\n'
            '2. Connect the hub and staff phones to the same Wi-Fi/router '
            'or a hotspot that permits device-to-device traffic.\n'
            '3. Provision and start the separate secured HealthOS hub service.\n'
            '4. Enrol each worker with an approved invitation and device identity.\n'
            '5. Verify the hub certificate and test sync with synthetic records '
            'before using clinical data.',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Local Network & Hub')),
        body: FutureBuilder<LocalNetworkSnapshot>(
          future: _snapshot,
          builder: (context, state) {
            if (state.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.hasError) {
              return Center(
                child: Text('Network check failed: ${state.error}'),
              );
            }
            return ListView(
              key: const Key('local_network_diagnostics'),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Live device network diagnostics',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('refresh_local_network'),
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _content(state.data!),
              ],
            );
          },
        ),
      );
}
