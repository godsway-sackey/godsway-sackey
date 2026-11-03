import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/console_store.dart';
import '../data/models.dart';
import '../services/owner_api.dart';
import '../theme/profile_theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store, this.onClose});

  final ConsoleStore store;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final palette = store.palette;

        return Scaffold(
          backgroundColor: palette.canvas,
          appBar: AppBar(
            leading: onClose == null ? null : IconButton(
              tooltip: 'Back to GS Console',
              icon: const Icon(Icons.arrow_back),
              onPressed: onClose,
            ),
            title: const Text('GS Console — Settings & Profile Theme'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileSectionHeader(
                      palette: palette,
                      eyebrow: 'ORIGINAL PROFILE DESIGN SYSTEM',
                      title: 'Visual Theme & Palette',
                      subtitle:
                          'Defaulted to your original /profile Studio Minimal palette (#F5F5F7 canvas, #FFFFFF cards, #1D1D1F graphite ink, #B7B9BD metallic silver border).',
                    ),
                    const SizedBox(height: 16),
                    ProfileCard(
                      palette: palette,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final mode in ProfileThemeMode.values)
                            RadioListTile<ProfileThemeMode>(
                              value: mode,
                              groupValue: store.themeMode,
                              title: Text(
                                mode.label,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                _themeDescription(mode),
                                style: TextStyle(color: palette.textMuted),
                              ),
                              secondary: _buildSwatches(ProfilePalette.of(mode)),
                              onChanged: (val) {
                                if (val != null) store.setThemeMode(val);
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ProfileSectionHeader(
                      palette: palette,
                      eyebrow: 'OWNER AUTHORITY & SYNCHRONISATION',
                      title: 'Cloudflare Worker / D1 & On-The-Go Workspace',
                      subtitle:
                          'Manage live API synchronisation or work offline on the go when visiting clinics and clients.',
                    ),
                    const SizedBox(height: 16),
                    ProfileCard(
                      palette: palette,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              store.isOfflineWorkspace
                                  ? Icons.cloud_off_outlined
                                  : Icons.cloud_done_outlined,
                              color: palette.accent,
                            ),
                            title: Text(
                              store.isOfflineWorkspace
                                  ? 'Mode: On-The-Go CRM & Licensing Workspace'
                                  : 'Mode: Connected to Live Owner Authority API',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              'API Origin: ${store.api.origin}',
                              style: TextStyle(color: palette.textMuted),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () async {
                                  try {
                                    await store.refreshFromApi();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Synchronised with Owner Authority API.',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Continuing in On-The-Go Workspace mode ($e).',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.sync, size: 18),
                                label: const Text('Sync with Cloud D1 API'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  store.signOut();
                                  Navigator.of(context).pop();
                                },
                                icon: const Icon(Icons.logout, size: 18),
                                label: const Text('Sign Out of Owner Session'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ProfileSectionHeader(
                      palette: palette,
                      eyebrow: 'FIREBASE EMAIL-ONLY AUTHENTICATION',
                      title: 'Firebase Project: ${GsFirebaseAuthConfig.projectName} (${GsFirebaseAuthConfig.projectId})',
                      subtitle:
                          'Project Number: ${GsFirebaseAuthConfig.projectNumber} · Auth Domain: ${GsFirebaseAuthConfig.authDomain} · Provider: Email/Password Only (No Firebase Hosting).',
                    ),
                    const SizedBox(height: 14),
                    ProfileCard(
                      palette: palette,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final entry in GsFirebaseAuthConfig.appIds.entries)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.verified_user_outlined,
                                size: 18,
                                color: palette.accent,
                              ),
                              title: Text(
                                entry.key,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: SelectableText(
                                'App ID: ${entry.value}',
                                style: TextStyle(
                                  color: palette.textMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: 'Copy Firebase App ID',
                                icon: const Icon(Icons.copy_outlined, size: 18),
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: entry.value),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Copied ${entry.key} App ID (${entry.value}).',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ProfileSectionHeader(
                      palette: palette,
                      eyebrow: 'UNIVERSAL LICENSING COVERAGE',
                      title: 'Managed Applications in Portfolio',
                    ),
                    const SizedBox(height: 14),
                    ProfileCard(
                      palette: palette,
                      child: Column(
                        children: [
                          for (final app in PortfolioAppDef.catalog)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${app.name} — ${app.tagline}',
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                '${app.commercialModel} · ${app.modules.length} licensable modules · Base ${formatGhsPesewas(app.baseAnnualPesewas)}/yr',
                                style: TextStyle(color: palette.textMuted),
                              ),
                              trailing: ProfileStatusBadge(
                                label: app.commercialModel == 'Full Commercial Sale'
                                    ? 'FOR SALE'
                                    : 'HYBRID',
                                palette: palette,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _themeDescription(ProfileThemeMode mode) {
    switch (mode) {
      case ProfileThemeMode.studioMinimal:
        return 'Canvas #F5F5F7 · Pure White Cards #FFFFFF · Graphite Ink #1D1D1F · Silver Border #B7B9BD';
      case ProfileThemeMode.civicTeal:
        return 'Warm Paper #F4F1E8 · Deep Teal Accent #0A7C75 · Warm Rule #D8D1C2';
      case ProfileThemeMode.commonsWarm:
        return 'Aged Paper #F4F1EA · Editorial Emerald #10B981 · Charcoal Ink #18181B';
    }
  }

  Widget _buildSwatches(ProfilePalette p) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(p.canvas, p.border),
        const SizedBox(width: 4),
        _dot(p.surface, p.border),
        const SizedBox(width: 4),
        _dot(p.accent, p.border),
      ],
    );
  }

  Widget _dot(Color fill, Color stroke) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: stroke),
      ),
    );
  }
}

