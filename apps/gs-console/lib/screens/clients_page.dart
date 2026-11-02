import 'package:flutter/material.dart';
import '../data/console_store.dart';
import '../data/models.dart';
import '../theme/profile_theme.dart';
import 'crm_dossier_screen.dart';
import 'new_client_screen.dart';
import 'issue_activation_code_screen.dart';
import 'module_entitlements_screen.dart';

class ClientsPage extends StatelessWidget {
  const ClientsPage({super.key, required this.store});

  final ConsoleStore store;

  void _openNewClient(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewClientScreen(store: store),
      ),
    );
  }

  void _openCrmDossier(BuildContext context, Map<String, dynamic> licence) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CrmDossierScreen(licence: licence, store: store),
      ),
    );
  }

  void _openActivationCodes(BuildContext context, Map<String, dynamic> licence) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IssueActivationCodeScreen(facility: licence, store: store),
      ),
    );
  }

  void _openModuleEntitlements(BuildContext context, Map<String, dynamic> licence) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ModuleEntitlementsScreen(facility: licence, store: store),
      ),
    );
  }

  Future<void> _exportLicense(BuildContext context, Map<String, dynamic> licence) async {
    final facilityId = licence['facility_id']?.toString() ?? '';
    await store.exportSignedLicense(licence);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported signed license JSON for $facilityId.')),
      );
    }
  }

  Future<void> _approveAccess(BuildContext context, Map<String, dynamic> licence) async {
    final appId = licence['app_id']?.toString() ?? 'healthos';
    await store.approveClientAccess(licence);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appId == 'healthos'
                ? 'Approved commercial HealthOS license for ${licence['display_name']}.'
                : 'Approved Community/Standard access for ${licence['display_name']}.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final palette = store.palette;
        final clients = store.filteredLicences;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileSectionHeader(
                    palette: palette,
                    eyebrow: 'CRM & CLIENT MANAGEMENT',
                    title: 'Clients, Leads & App Deployments',
                    trailing: FilledButton.icon(
                      key: const Key('crm_new_client_button'),
                      onPressed: () => _openNewClient(context),
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                      label: const Text('New Client / Lead'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildFilterPanel(context, palette),
                  const SizedBox(height: 18),
                  if (clients.isEmpty)
                    ProfileCard(
                      palette: palette,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Icon(Icons.people_outline, size: 40, color: palette.textMuted),
                            const SizedBox(height: 12),
                            Text(
                              'No client or facility records match the current filter.',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Try clearing the search query or onboarding a new client.',
                              style: TextStyle(color: palette.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final client in clients) ...[
                      _buildClientCard(context, palette, client),
                      const SizedBox(height: 14),
                    ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterPanel(BuildContext context, ProfilePalette palette) {
    final selectedApp = store.selectedAppFilter != 'all'
        ? PortfolioAppDef.byId(store.selectedAppFilter)
        : null;

    return ProfileCard(
      palette: palette,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Sleek Search Input with App Filter Button
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('crm_search_input'),
                  onChanged: store.setQuery,
                  decoration: InputDecoration(
                    hintText: 'Search client, facility ID, contact, phone...',
                    hintStyle: TextStyle(fontSize: 14, color: palette.textMuted),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    suffixIcon: store.query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            tooltip: 'Clear search',
                            onPressed: () => store.setQuery(''),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // App Filter Popup Menu
              PopupMenuButton<String>(
                tooltip: 'Filter by Application',
                icon: Badge(
                  isLabelVisible: selectedApp != null,
                  backgroundColor: palette.statusActive,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: selectedApp != null
                          ? palette.accent.withValues(alpha: 0.15)
                          : palette.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedApp != null ? palette.accent : palette.border,
                      ),
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: selectedApp != null ? palette.accent : palette.textPrimary,
                    ),
                  ),
                ),
                onSelected: (appId) => store.setSelectedAppFilter(appId),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'all',
                    child: Row(
                      children: [
                        Icon(Icons.apps_rounded, size: 18, color: palette.textPrimary),
                        const SizedBox(width: 8),
                        const Text('All Applications'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  ...PortfolioAppDef.catalog.map(
                    (app) => PopupMenuItem(
                      value: app.id,
                      child: Row(
                        children: [
                          Icon(app.icon, size: 18, color: palette.textPrimary),
                          const SizedBox(width: 8),
                          Text('${app.name}${app.isCommercialSale ? " ★" : ""}'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // 2. High-Utility Stage Filters (All / Paid / Leads) + Active App Tag
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _stageSegmentPill(
                  palette: palette,
                  id: 'all',
                  label: 'All (${store.licences.length})',
                  selected: store.crmStageFilter == 'all',
                ),
                const SizedBox(width: 8),
                _stageSegmentPill(
                  palette: palette,
                  id: 'active_paid',
                  label: 'Active Paid',
                  selected: store.crmStageFilter == 'active_paid',
                ),
                const SizedBox(width: 8),
                _stageSegmentPill(
                  palette: palette,
                  id: 'leads',
                  label: 'Leads & Trials',
                  selected: store.crmStageFilter == 'leads',
                ),
                if (selectedApp != null) ...[
                  const SizedBox(width: 10),
                  Container(height: 18, width: 1, color: palette.divider),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: () => store.setSelectedAppFilter('all'),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.accent),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(selectedApp.icon, size: 14, color: palette.accent),
                          const SizedBox(width: 6),
                          Text(
                            selectedApp.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.close, size: 14, color: palette.accent),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stageSegmentPill({
    required ProfilePalette palette,
    required String id,
    required String label,
    required bool selected,
  }) {
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : palette.textPrimary,
        ),
      ),
      selectedColor: palette.accent,
      backgroundColor: palette.surfaceMuted,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      side: BorderSide(
        color: selected ? palette.accent : palette.border,
      ),
      onSelected: (_) => store.setCrmStageFilter(id),
    );
  }

  Widget _buildClientCard(
    BuildContext context,
    ProfilePalette palette,
    Map<String, dynamic> licence,
  ) {
    final facilityId = licence['facility_id']?.toString() ?? '';
    final appId = licence['app_id']?.toString() ?? 'healthos';
    final appDef = PortfolioAppDef.byId(appId);
    final entitlements =
        (licence['entitlements'] as Map?)?.cast<String, dynamic>() ?? {};
    final modules = (entitlements['premium_modules'] as List? ?? [])
        .map((e) => e.toString())
        .toList();
    final plan = entitlements['plan']?.toString() ?? 'Standard';
    final status = licence['status']?.toString() ?? 'pending';
    final crmStage = licence['crm_stage']?.toString() ?? status;
    final dealPesewas = (licence['deal_value_pesewas'] as int?) ?? 0;
    final contactPerson = licence['contact_person']?.toString() ?? 'Unassigned';
    final contactPhone = licence['contact_phone']?.toString() ?? '—';
    final interactions = store.clientInteractions[facilityId] ?? const [];

    return ProfileCard(
      palette: palette,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header badges row
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(appDef.icon, color: Colors.white, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      appDef.name.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              ProfileStatusBadge(label: crmStage.replaceAll('_', ' '), palette: palette),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.divider),
                ),
                child: Text(
                  plan,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (dealPesewas > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.statusActive.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: palette.statusActive.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    formatGhsPesewas(dealPesewas),
                    style: TextStyle(
                      color: palette.statusActive,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Client Name & Code
          Text(
            '${licence['display_name'] ?? 'Unnamed Client'}',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'ID: $facilityId · Location: ${licence['region'] ?? '—'} / ${licence['district'] ?? '—'}',
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Contact: $contactPerson · Phone: $contactPhone · Expiry: ${licence['expires_at'] ?? 'no expiry'}',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

          if ((licence['owner_notes']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: palette.divider),
              ),
              child: Text(
                'Notes: ${licence['owner_notes']}',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
          ],

          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.extension_outlined, size: 16, color: palette.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  modules.isEmpty
                      ? 'Active Modules: Core Base Edition'
                      : 'Active Modules (${modules.length}): ${modules.join(', ')}',
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          if (interactions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Latest: [${interactions.first.timestamp}] ${interactions.first.channel}: ${interactions.first.summary}',
              style: TextStyle(
                color: palette.textMuted,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          const SizedBox(height: 16),

          // Primary Full-Length Action Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () => _openCrmDossier(context, licence),
              icon: const Icon(Icons.support_agent_outlined, size: 20),
              label: const Text(
                'CRM Dossier & Log',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Secondary Quick Actions Grid (Equal width, 3 columns)
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: () => _openActivationCodes(context, licence),
                    icon: const Icon(Icons.vpn_key_outlined, size: 16),
                    label: const Text('Codes', overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: () => _openModuleEntitlements(context, licence),
                    icon: const Icon(Icons.tune_outlined, size: 16),
                    label: const Text('Modules', overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: () => _exportLicense(context, licence),
                    icon: const Icon(Icons.download_outlined, size: 16),
                    label: const Text('Export', overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            height: 38,
            child: TextButton.icon(
              key: Key('owner_approve_community_$facilityId'),
              onPressed: () => _approveAccess(context, licence),
              icon: const Icon(Icons.verified_outlined, size: 16),
              label: Text(
                appId == 'healthos'
                    ? 'Approve Commercial License'
                    : 'Approve Community / Standard Access',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
