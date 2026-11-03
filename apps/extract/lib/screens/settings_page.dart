import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'add_template_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.store, this.onClose});
  final ExtractStore store;
  final VoidCallback? onClose;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  void _showAddProfileDialog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTemplatePage(store: widget.store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final profiles = widget.store.profiles;

        return Scaffold(
          appBar: AppBar(
            leading: widget.onClose == null ? null : IconButton(
              tooltip: 'Back to Extract',
              icon: const Icon(Icons.arrow_back),
              onPressed: widget.onClose,
            ),
            title: const Text('Extract Settings'),
            actions: [
              IconButton(
                tooltip: 'Lock Extract',
                icon: const Icon(Icons.lock_outline),
                onPressed: () {
                  widget.store.lockApp();
                  if (widget.onClose != null) {
                    widget.onClose!();
                  } else if (Navigator.of(context).canPop()) {
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Section 1: Privacy & Security
              const GsSectionTitle('Privacy & Security'),
              const SizedBox(height: 8),
              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lock_clock_outlined, color: GsColors.teal),
                        SizedBox(width: 10),
                        Text('Vault Security: Local Only', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'All captured photos, OCR lines, and records are held in local session memory. Nothing is stored in the public photo gallery or unencrypted device storage.',
                      style: TextStyle(fontSize: 13, color: GsColors.muted),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<SensitivityLevel>(
                      initialValue: widget.store.defaultSensitivity,
                      decoration: const InputDecoration(
                        labelText: 'Default Data Sensitivity',
                        filled: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: [
                        for (final s in SensitivityLevel.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (lvl) {
                        if (lvl != null) widget.store.setDefaultSensitivity(lvl);
                      },
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.lock_outline, color: GsColors.ink),
                      label: const Text('Lock App with PIN Now'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      onPressed: () {
                        widget.store.lockApp();
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Section 2: AI Providers & Remote Agents
              const GsSectionTitle('AI Providers & Remote Agents'),
              const SizedBox(height: 8),
              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Remote AI Status:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: const Text(
                            'OFF / Local Only',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GsColors.navActiveRed),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Extract does not bundle or transmit documents to cloud AI services. On-device Stage A OCR operates without network connectivity.',
                      style: TextStyle(fontSize: 13, color: GsColors.muted),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: GsColors.canvas,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Security Rule: Remote AI can never be invoked silently. Free-tier cloud models that reuse training data are strictly prohibited for medical / sensitive documents.',
                        style: TextStyle(fontSize: 12, color: GsColors.ink),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Section 3: Extraction Profiles / Templates
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const GsSectionTitle('Extraction Templates'),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 18, color: GsColors.teal),
                    label: const Text('New Template', style: TextStyle(color: GsColors.teal, fontWeight: FontWeight.w700)),
                    onPressed: _showAddProfileDialog,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GsPanel(
                padding: EdgeInsets.zero,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: profiles.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
                  itemBuilder: (context, i) {
                    final p = profiles[i];
                    return ListTile(
                      title: Text(p.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(
                        '${p.mode.label} · ${p.outputColumns.length} columns · ${p.sensitivity.label}',
                        style: const TextStyle(fontSize: 12, color: GsColors.muted),
                      ),
                      trailing: p.builtIn
                          ? const Text('Built-in', style: TextStyle(fontSize: 11, color: GsColors.muted))
                          : IconButton(
                              icon: const Icon(Icons.delete_outline, color: GsColors.navActiveRed),
                              onPressed: () => widget.store.deleteProfile(p.id),
                            ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Section 4: Staff & Access Control (shared soos_admin)
              const GsSectionTitle('Staff & Access Control'),
              const SizedBox(height: 8),
              GsPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('extract_profile_manager_tile'),
                      leading: const Icon(Icons.account_circle_outlined, color: GsColors.teal),
                      title: const Text('Profile Manager', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Update name, telephone & change your 6-digit PIN'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => GsProfileManagerScreen(
                          authService: widget.store.authService,
                          primaryColor: GsColors.teal,
                          appName: 'Extract',
                        ),
                      )),
                    ),
                    const Divider(height: 1, color: GsColors.line),
                    ListTile(
                      leading: const Icon(Icons.group_outlined, color: GsColors.teal),
                      title: const Text('User Management', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${widget.store.authService.users.length} staff accounts with 6-digit PINs'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => GsUsersManagementView(authService: widget.store.authService),
                      )),
                    ),
                    const Divider(height: 1, color: GsColors.line),
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings_outlined, color: GsColors.blue),
                      title: const Text('Role & Module Permissions', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${widget.store.authService.roles.length} roles defining module access'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => GsRolesManagementView(
                          authService: widget.store.authService,
                          availableModules: const {
                            'capture': 'Capture & OCR Documents',
                            'records': 'Review & Manage Records',
                            'exports': 'Export Data (CSV/JSON/TXT)',
                          },
                        ),
                      )),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Section 5: Data Portability & About
              const GsSectionTitle('Data Portability'),
              const SizedBox(height: 8),
              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Export Formats Supported:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 6),
                    const Text(
                      '• CSV: RFC 4180 spreadsheet with formula injection defense\n'
                      '• JSON: Typed data schema with review provenance\n'
                      '• TXT: Formatted notes with reviewed line breaks',
                      style: TextStyle(fontSize: 13, color: GsColors.muted),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              const GsFooter(),
            ],
          ),
        );
      },
    );
  }
}
