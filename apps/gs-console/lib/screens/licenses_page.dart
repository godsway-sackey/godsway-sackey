import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/console_store.dart';
import '../data/models.dart';
import '../theme/profile_theme.dart';
import 'verify_payment_screen.dart';
import 'approve_renewal_screen.dart';

class LicensesPage extends StatefulWidget {
  const LicensesPage({super.key, required this.store});

  final ConsoleStore store;

  @override
  State<LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<LicensesPage> {
  String? _selectedFacilityId;
  String? _selectedModuleId;
  Map<String, dynamic>? _lastIssuedCode;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final palette = store.palette;
        final clients = store.filteredLicences.isNotEmpty
            ? store.filteredLicences
            : store.licences;

        if (clients.isNotEmpty &&
            (_selectedFacilityId == null ||
                !clients.any((c) => c['facility_id'] == _selectedFacilityId))) {
          _selectedFacilityId = clients.first['facility_id']?.toString();
        }

        final selectedClient = clients.firstWhere(
          (c) => c['facility_id'] == _selectedFacilityId,
          orElse: () => clients.isNotEmpty ? clients.first : <String, dynamic>{},
        );
        final clientAppId =
            selectedClient['app_id']?.toString() ?? 'healthos';
        final clientAppDef = PortfolioAppDef.byId(clientAppId);

        if (_selectedModuleId == null ||
            !clientAppDef.modules.any((m) => m.id == _selectedModuleId)) {
          _selectedModuleId = clientAppDef.modules.first.id;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileSectionHeader(
                    palette: palette,
                    eyebrow: 'UNIVERSAL LICENSING & ACTIVATION HUB',
                    title: '16-Digit Activation Codes, Renewals & Module Catalogue',
                    subtitle:
                        'Help users activate HealthOS commercial editions and optional modules across all portfolio apps on the go.',
                  ),
                  const SizedBox(height: 16),
                  _buildAppFilterBar(store, palette),
                  const SizedBox(height: 18),
                  _buildQuickGeneratorCard(
                    context,
                    store,
                    palette,
                    clients,
                    selectedClient,
                    clientAppDef,
                  ),
                  const SizedBox(height: 20),
                  _buildRenewalsSection(context, store, palette),
                  const SizedBox(height: 20),
                  _buildIssuedCodesSection(context, store, palette),
                  const SizedBox(height: 20),
                  _buildUniversalCatalogueSection(store, palette),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppFilterBar(ConsoleStore store, ProfilePalette palette) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All Portfolio Apps'),
            selected: store.selectedAppFilter == 'all',
            onSelected: (_) => store.setSelectedAppFilter('all'),
          ),
          const SizedBox(width: 8),
          for (final app in PortfolioAppDef.catalog) ...[
            ChoiceChip(
              label: Text(
                app.commercialModel == 'Full Commercial Sale'
                    ? '${app.name} (FOR SALE)'
                    : app.name,
              ),
              selected: store.selectedAppFilter == app.id,
              onSelected: (_) => store.setSelectedAppFilter(app.id),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickGeneratorCard(
    BuildContext context,
    ConsoleStore store,
    ProfilePalette palette,
    List<Map<String, dynamic>> clients,
    Map<String, dynamic> selectedClient,
    PortfolioAppDef clientAppDef,
  ) {
    return ProfileCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.vpn_key_outlined, color: palette.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instant On-The-Go Activation Code Generator',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Select any client and module to issue a facility-bound 16-digit one-time activation code.',
                      style: TextStyle(color: palette.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (clients.isEmpty)
            Text(
              'No clients available for the current app filter.',
              style: TextStyle(color: palette.textMuted),
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 440,
                  child: DropdownButtonFormField<String>(
                    key: const Key('quick_gen_client_dropdown'),
                    initialValue: _selectedFacilityId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: '1. Select Client / Facility',
                    ),
                    items: [
                      for (final c in clients)
                        DropdownMenuItem(
                          value: c['facility_id']?.toString(),
                          child: Text(
                            '[${(c['app_id'] ?? 'healthos').toString().toUpperCase()}] '
                            '${c['display_name']} (${c['facility_id']})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedFacilityId = val;
                        _selectedModuleId = null;
                      });
                    },
                  ),
                ),
                SizedBox(
                  width: 440,
                  child: DropdownButtonFormField<String>(
                    key: const Key('quick_gen_module_dropdown'),
                    initialValue: _selectedModuleId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText:
                          '2. Select ${clientAppDef.name} License / Module',
                    ),
                    items: [
                      for (final m in clientAppDef.modules)
                        DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            '${m.title} — ${formatGhsPesewas(m.annualPricePesewas)}/yr',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedModuleId = val);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  key: const Key('quick_issue_code_button'),
                  onPressed: () async {
                    if (_selectedFacilityId == null || _selectedModuleId == null) {
                      return;
                    }
                    final record = await store.issueActivationCode(
                      facilityId: _selectedFacilityId!,
                      moduleId: _selectedModuleId!,
                    );
                    setState(() => _lastIssuedCode = record);
                  },
                  icon: const Icon(Icons.bolt_outlined, size: 18),
                  label: const Text('Issue 16-Digit Activation Code'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await store.exportSignedLicense(selectedClient);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Exported signed ${clientAppDef.name} license JSON for ${selectedClient['facility_id']}.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Export Signed License JSON'),
                ),
              ],
            ),
          ],
          if (_lastIssuedCode != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.border, width: 1.2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ISSUED FOR ${(_lastIssuedCode!['facility_name'] ?? _lastIssuedCode!['facility_id']).toString().toUpperCase()} · ${_lastIssuedCode!['module_title']}',
                          style: TextStyle(
                            color: palette.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          _lastIssuedCode!['activation_code']?.toString() ?? '',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Facility ID: ${_lastIssuedCode!['facility_id']} · Expires: ${_lastIssuedCode!['expires_at']}',
                          style: TextStyle(
                            color: palette.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      final code =
                          _lastIssuedCode!['activation_code']?.toString() ?? '';
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('16-digit activation code copied.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_outlined, size: 17),
                    label: const Text('Copy Code'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRenewalsSection(
    BuildContext context,
    ConsoleStore store,
    ProfilePalette palette,
  ) {
    final renewals = store.filteredRenewals;
    return ProfileCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Licence Renewal & Payment Verification Queue',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Verify MoMo or bank transfer references before signing commercial renewals.',
                      style: TextStyle(color: palette.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              ProfileStatusBadge(
                label: '${renewals.length} queued',
                palette: palette,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (renewals.isEmpty)
            Text(
              'No licence renewal requests pending.',
              style: TextStyle(color: palette.textMuted),
            )
          else
            for (final r in renewals) ...[
              _buildRenewalItem(context, store, palette, r),
              const Divider(height: 24),
            ],
        ],
      ),
    );
  }

  Widget _buildRenewalItem(
    BuildContext context,
    ConsoleStore store,
    ProfilePalette palette,
    Map<String, dynamic> r,
  ) {
    final paymentVerified = r['payment_verified'] == true ||
        r['payment_verified'] == 1 ||
        r['payment_verified'] == '1';
    final status = r['status']?.toString() ?? 'requested';
    final canApprove =
        (status == 'requested' || status == 'pending') && paymentVerified;
    final amountPesewas = (r['amount_pesewas'] as int?) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                (r['app_name'] ?? r['app_id'] ?? 'HealthOS')
                    .toString()
                    .toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ProfileStatusBadge(label: status, palette: palette),
            if (amountPesewas > 0)
              Text(
                formatGhsPesewas(amountPesewas),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${r['display_name'] ?? r['facility_id']} — ${r['requested_plan'] ?? 'Standard'}',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Requested expiry: ${r['requested_expires_at'] ?? 'default 1 year'} · '
          '${paymentVerified ? 'Payment verified (${r['payment_reference'] ?? 'confirmed'})' : 'Payment pending verification (${r['payment_reference'] ?? 'no ref'})'}',
          style: TextStyle(color: palette.textMuted, fontSize: 13),
        ),
        if ((r['note']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Note: ${r['note']}',
            style: TextStyle(color: palette.textPrimary, fontSize: 12.5),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!paymentVerified)
              OutlinedButton.icon(
                onPressed: () => _verifyPaymentDialog(context, store, r),
                icon: const Icon(Icons.receipt_long_outlined, size: 17),
                label: const Text('Verify MoMo / Bank Payment'),
              ),
            FilledButton.tonal(
              onPressed: canApprove
                  ? () => _approveRenewalDialog(context, store, r)
                  : null,
              child: const Text('Approve renewal'),
            ),
            if (status == 'requested' || status == 'pending')
              OutlinedButton(
                onPressed: () => store.reviewRenewal(r, 'declined'),
                child: const Text('Decline'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildIssuedCodesSection(
    BuildContext context,
    ConsoleStore store,
    ProfilePalette palette,
  ) {
    final codes = store.filteredActivationCodes;
    return ProfileCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Issued Activation Codes Ledger',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Audit trail of all 16-digit one-time activation codes issued across your portfolio.',
                      style: TextStyle(color: palette.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              ProfileStatusBadge(
                label: '${codes.length} codes',
                palette: palette,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (codes.isEmpty)
            Text(
              'No activation codes recorded for this filter.',
              style: TextStyle(color: palette.textMuted),
            )
          else
            for (final code in codes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.divider),
                      ),
                      child: Text(
                        (code['app_name'] ?? code['app_id'] ?? 'App')
                            .toString(),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${code['activation_code']} · ${code['module_title'] ?? code['module_id']}',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  'Client: ${code['facility_name'] ?? code['facility_id']} (${code['facility_id']}) · '
                  'Issued: ${code['issued_at']} · Expires: ${code['expires_at']} · '
                  '${code['redeemed_at'] != null ? 'Redeemed ${code['redeemed_at']}' : code['revoked_at'] != null ? 'Revoked ${code['revoked_at']}' : 'Unredeemed'}',
                  style: TextStyle(color: palette.textMuted, fontSize: 12.5),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Copy activation code',
                      icon: const Icon(Icons.copy_outlined, size: 18),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: code['activation_code']?.toString() ?? '',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Activation code copied.'),
                          ),
                        );
                      },
                    ),
                    if (code['redeemed_at'] == null &&
                        code['revoked_at'] == null)
                      TextButton(
                        onPressed: () => store.revokeActivationCode(
                          code['facility_id']?.toString() ?? '',
                          code['id']?.toString() ?? '',
                        ),
                        child: const Text('Revoke'),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildUniversalCatalogueSection(
    ConsoleStore store,
    ProfilePalette palette,
  ) {
    final apps = store.selectedAppFilter == 'all'
        ? PortfolioAppDef.catalog
        : PortfolioAppDef.catalog
            .where((a) => a.id == store.selectedAppFilter)
            .toList();

    return ProfileCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Universal App & Module Entitlements Catalogue',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'HealthOS is commercial for sale alongside optional paid modules for EMR, Store, Church, QualiCode, Extract, and Wealth.',
            style: TextStyle(color: palette.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          for (final app in apps) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${app.name} — ${app.tagline}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ProfileStatusBadge(
                        label: app.commercialModel == 'Full Commercial Sale'
                            ? 'FOR SALE'
                            : 'HYBRID',
                        palette: palette,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final mod in app.modules)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_outlined,
                            size: 16,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${mod.title} (${mod.id}) — ${mod.description}',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${formatGhsPesewas(mod.annualPricePesewas)}/yr',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _verifyPaymentDialog(
    BuildContext context,
    ConsoleStore store,
    Map<String, dynamic> renewal,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VerifyPaymentScreen(renewal: renewal, store: store),
      ),
    );
  }

  void _approveRenewalDialog(
    BuildContext context,
    ConsoleStore store,
    Map<String, dynamic> renewal,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ApproveRenewalScreen(renewal: renewal, store: store),
      ),
    );
  }
}

