import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/console_store.dart';
import '../data/models.dart';
import '../theme/profile_theme.dart';
import 'review_request_screen.dart';

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key, required this.store});

  final ConsoleStore store;

  void _openReviewRequest(BuildContext context, Map<String, dynamic> request) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewRequestScreen(request: request, store: store),
      ),
    );
  }

  Future<void> _issueCodeAndComplete(
    BuildContext context,
    Map<String, dynamic> req,
    String facilityId,
    String moduleId,
    PortfolioAppDef appDef,
  ) async {
    final codeRecord = await store.issueActivationCode(
      facilityId: facilityId,
      moduleId: moduleId,
    );
    final code = codeRecord['activation_code']?.toString() ?? '';
    await store.updateServiceRequest(
      requestId: req['id']?.toString() ?? '',
      status: 'completed',
      ownerNotes: 'Issued one-time activation code $code for $moduleId.',
      ownerResponse:
          'Your ${appDef.name} module ($moduleId) is approved. Enter one-time activation code $code in Settings → Licence & Modules.',
    );
    Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Issued activation code $code (copied to clipboard) and marked request completed.',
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
        final requests = store.filteredServiceRequests;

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
                    eyebrow: 'CLIENT ACTIVATION & SUPPORT INBOX',
                    title: 'License Purchase, Module Activation & Customisation Requests',
                  ),
                  const SizedBox(height: 14),
                  _buildFilterBar(palette),
                  const SizedBox(height: 18),
                  if (store.serviceRequestError != null) ...[
                    ProfileCard(
                      palette: palette,
                      child: Text(
                        'Service request sync notice: ${store.serviceRequestError}',
                        style: TextStyle(color: palette.statusWarning),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (requests.isEmpty)
                    ProfileCard(
                      palette: palette,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            Icon(Icons.inbox_outlined, size: 40, color: palette.textMuted),
                            const SizedBox(height: 12),
                            Text(
                              'No client requests match the selected filter.',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final req in requests) ...[
                      _buildRequestCard(context, palette, req),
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

  Widget _buildFilterBar(ProfilePalette palette) {
    const filters = [
      ('all', 'All Requests'),
      ('new', 'New'),
      ('commercial', 'Commercial / HealthOS'),
      ('module', 'Module Activation'),
      ('custom', 'Customisation'),
      ('assessing', 'Assessing'),
      ('quoted', 'Quoted'),
      ('in_progress', 'In Progress'),
      ('completed', 'Completed'),
    ];

    return ProfileCard(
      palette: palette,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: store.setQuery,
            decoration: InputDecoration(
              labelText: 'Search requests by title, client, or details',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: store.query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear search',
                      onPressed: () => store.setQuery(''),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'FILTER BY REQUEST TYPE & STATUS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: palette.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in filters)
                ChoiceChip(
                  label: Text(
                    f.$2,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: store.requestFilter == f.$1 ? Colors.white : palette.textMain,
                    ),
                  ),
                  selected: store.requestFilter == f.$1,
                  selectedColor: palette.accent,
                  onSelected: (_) => store.setRequestFilter(f.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(
    BuildContext context,
    ProfilePalette palette,
    Map<String, dynamic> req,
  ) {
    final facilityId = req['facility_id']?.toString() ?? '';
    final appId = req['app_id']?.toString() ?? 'healthos';
    final appDef = PortfolioAppDef.byId(appId);
    final status = req['status']?.toString() ?? 'new';
    final serviceType = req['service_type']?.toString() ?? 'customisation';
    final moduleId = req['module_id']?.toString();

    return ProfileCard(
      palette: palette,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              ProfileStatusBadge(label: status, palette: palette),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.divider),
                ),
                child: Text(
                  serviceType.toUpperCase(),
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            req['title']?.toString() ?? 'Service Request',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Client: ${req['facility_name'] ?? facilityId} · Contact: ${req['requester_contact'] ?? '—'} · Submitted: ${req['created_at'] ?? 'recent'}',
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          if ((req['details']?.toString() ?? '').isNotEmpty) ...[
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
                '${req['details']}',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if ((req['owner_response']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Response: ${req['owner_response']}',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () => _openReviewRequest(context, req),
              icon: const Icon(Icons.reply_outlined, size: 20),
              label: const Text(
                'Review & Respond',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
          if (moduleId != null && facilityId.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton.icon(
                onPressed: () => _issueCodeAndComplete(context, req, facilityId, moduleId, appDef),
                icon: const Icon(Icons.vpn_key_outlined, size: 17),
                label: const Text('Issue 16-Digit Code & Complete'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
