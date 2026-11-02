import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../domain/exchange_bundle.dart';
import '../../../shared/widgets/responsive_scaffold.dart';

class ExchangeScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const ExchangeScreen({super.key, required this.onNavigate});

  @override
  State<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends State<ExchangeScreen> {
  ClinicOSExchangeBundle? _bundle;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    setState(() => _loading = true);
    final b =
        await HealthCentreLocalStore.instance.exchange.exportClinicOSBundle();
    if (mounted) {
      setState(() {
        _bundle = b;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: 'Data Portability',
      activeWorkspace: HealthCentreWorkspace.exchange,
      onWorkspaceSelected: widget.onNavigate,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : HealthOsExchangeWorkspace(
              facilityName: _bundle?.source['facilityName']?.toString() ??
                  'Health Centre',
              facilityId:
                  _bundle?.source['facilityId']?.toString() ?? 'HC-001',
              district:
                  _bundle?.source['district']?.toString() ?? 'District',
              moduleRecordCounts: {
                'patients': _bundle?.patients.length ?? 0,
                'opd': _bundle?.encounters.length ?? 0,
                'vitals': _bundle?.vitals.length ?? 0,
                'referrals': _bundle?.referrals.length ?? 0,
                'audit': _bundle?.audit.length ?? 0,
              },
              onExportEncrypted: ({required modules, required passcode}) =>
                  HealthCentreLocalStore.instance.exchange.exportEncryptedBundle(
                exchangePassphrase: passcode,
                enabledModules: modules,
              ),
              onImportEncrypted: (
                      {required encryptedPayload, required passcode}) =>
                  HealthCentreLocalStore.instance.exchange.importEncryptedBundle(
                encryptedPayload,
                exchangePassphrase: passcode,
              ),
              onRefresh: _loadMetadata,
            ),
    );
  }
}
