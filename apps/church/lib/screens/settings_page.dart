import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/church_demo_store.dart';
import '../widgets/church_logo.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store, this.onClose});
  final ChurchDemoStore store;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final currentUser = store.authService.currentUser;
          final userRole = currentUser != null ? store.authService.getRole(currentUser.roleId) : null;
          final canManageSettings = store.canAccessModule('settings');

          return Scaffold(
            appBar: AppBar(
              leading: onClose == null ? null : IconButton(
                tooltip: 'Back to Church',
                icon: const Icon(Icons.arrow_back),
                onPressed: onClose,
              ),
              title: const Text('Settings & Administration'),
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Active session card
                GsPanel(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: GsColors.softPurple,
                        foregroundColor: GsColors.purple,
                        radius: 24,
                        child: Icon(userRole?.id == GsRole.admin.id ? Icons.shield : Icons.person, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentUser?.name ?? 'Admin Session',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: GsColors.ink),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${userRole?.name ?? "Administrator"} • ${currentUser?.phone ?? "024 478 9900"}',
                              style: const TextStyle(fontSize: 13, color: GsColors.muted),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const Key('church_profile_button'),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GsProfileManagerScreen(
                            authService: store.authService,
                            primaryColor: GsColors.purple,
                            appName: 'Church',
                          ),
                        )),
                        icon: const Icon(Icons.badge_outlined, size: 18),
                        label: const Text('Profile'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          store.lockApp();
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        },
                        icon: const Icon(Icons.lock_outline, size: 18),
                        label: const Text('Lock'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const GsSectionTitle('Access Control & Staff'),
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('church_profile_manager_tile'),
                        leading: const Icon(Icons.account_circle_outlined, color: GsColors.purple),
                        title: const Text('Profile Manager', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('Update name, telephone & change your 6-digit PIN'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GsProfileManagerScreen(
                            authService: store.authService,
                            primaryColor: GsColors.purple,
                            appName: 'Church',
                          ),
                        )),
                      ),
                      if (canManageSettings) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.group_outlined, color: GsColors.purple),
                          title: const Text('User Management', style: TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${store.authService.users.length} accounts configured with 6-digit PINs'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => GsUsersManagementView(authService: store.authService),
                          )),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.admin_panel_settings_outlined, color: GsColors.blue),
                          title: const Text('Role & Module Permissions', style: TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${store.authService.roles.length} roles defining module access'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => GsRolesManagementView(
                              authService: store.authService,
                              availableModules: const {
                                'attendance': 'Attendance Module',
                                'people': 'People (Members & Visitors)',
                                'finance': 'Finance & Cashbook',
                                'settings': 'Settings & Administration',
                              },
                            ),
                          )),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const GsSectionTitle('Data Protection & Recovery'),
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      if (canManageSettings) ...[
                        ListTile(
                          leading: const Icon(Icons.security_outlined, color: GsColors.emerald),
                          title: const Text('Backup & Disaster Recovery', style: TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: const Text('Generate AES-256-GCM encrypted backup archive or preflight restore'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => GsBackupRestoreView(
                              appId: 'gs-church',
                              appDisplayName: 'Church',
                              onGenerateBackupPayload: store.exportBackupPayload,
                              onGetSummaryCounts: store.getSummaryCounts,
                              onApplyRestore: (payload) async {
                                store.restoreBackupPayload(payload);
                              },
                            ),
                          )),
                        ),
                        const Divider(height: 1),
                      ],
                      ListTile(
                        leading: const Icon(Icons.import_export_outlined, color: GsColors.purple),
                        title: const Text('Data Import & Export (CSV)', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('Role-scoped CSV exports and duplicate-checked people import'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GsDataPortabilityView(
                            exportSections: [
                              if (store.canAccessModule('people'))
                                DataExportSection(
                                  title: 'People Directory (CSV)',
                                  description: 'All registered church members and visitors',
                                  filenameSlug: 'church_people',
                                  onExportCsv: store.exportMembersCsv,
                                ),
                              if (store.canAccessModule('attendance'))
                                DataExportSection(
                                  title: 'Attendance Ledger (CSV)',
                                  description: 'Meeting-by-meeting attendance records',
                                  filenameSlug: 'church_attendance',
                                  onExportCsv: store.exportAttendanceCsv,
                                ),
                              if (store.canAccessModule('finance'))
                                DataExportSection(
                                  title: 'Financial Cashbook (CSV)',
                                  description: 'Income and expense entries with categories',
                                  filenameSlug: 'church_finance',
                                  onExportCsv: store.exportFinanceCsv,
                                ),
                            ],
                            onImportMembersCsv: store.canAccessModule('people')
                                ? store.importMembersFromCsv
                                : null,
                            onDetectDuplicates: store.detectDuplicatePeopleCsv,
                          ),
                        )),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const GsSectionTitle('Church Profile'),
                GsPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Congregation Name', style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(store.churchName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          if (canManageSettings) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => RenameChurchPage(store: store),
                              )),
                              icon: const Icon(Icons.edit, size: 18),
                              label: const Text('Rename'),
                            ),
                          ],
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          ChurchLogoDisplay(logoValue: store.churchLogo, size: 52),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Church Logo & Emblem',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  store.churchLogo == null
                                      ? 'No logo uploaded (using default)'
                                      : 'Custom emblem active',
                                  style: const TextStyle(fontSize: 13, color: GsColors.muted),
                                ),
                              ],
                            ),
                          ),
                          if (canManageSettings) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => ChurchLogoUploadPage(store: store),
                              )),
                              icon: const Icon(Icons.upload_outlined, size: 18),
                              label: Text(store.churchLogo == null ? 'Upload' : 'Change'),
                            ),
                          ],
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Active Currency', style: TextStyle(fontSize: 14, color: GsColors.muted)),
                          Flexible(
                            child: Text(
                              '${store.currencyName} (${store.currencySymbol})',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Local Storage Status', style: TextStyle(fontSize: 14, color: GsColors.muted)),
                          Flexible(
                            child: Text(
                              store.storageStatusLabel,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.emerald),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (canManageSettings) ...[
                  const GsSectionTitle('Operating Currency & Cashbook'),
                  GsPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Select Operational Currency',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.ink),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Choose a standard currency or specify a custom currency symbol. Ledger entries are stored in integer minor units.',
                          style: TextStyle(fontSize: 13, color: GsColors.muted),
                        ),
                        const SizedBox(height: 14),
                        CurrencySelector(store: store),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const GsFooter(),
              ],
            ),
          );
        },
      );
}

class RenameChurchPage extends StatefulWidget {
  const RenameChurchPage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<RenameChurchPage> createState() => _RenameChurchPageState();
}

class _RenameChurchPageState extends State<RenameChurchPage> {
  final form = GlobalKey<FormState>();
  late final ctrl = TextEditingController(text: widget.store.churchName);

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Rename Church')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: ctrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Church Name *'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a valid church name' : null,
              ),
              const SizedBox(height: 24),
              GsLargeAction(
                label: 'Save Church Name',
                icon: Icons.check_circle_outline,
                onPressed: () {
                  if (!(form.currentState?.validate() ?? false)) return;
                  widget.store.renameChurch(ctrl.text);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}

class CurrencyPreset {
  const CurrencyPreset({
    required this.code,
    required this.symbol,
    required this.name,
    required this.minorName,
  });

  final String code;
  final String symbol;
  final String name;
  final String minorName;
}

const List<CurrencyPreset> kStandardCurrencies = [
  CurrencyPreset(
    code: 'GHS',
    symbol: 'GH₵',
    name: 'Ghana Cedis',
    minorName: 'Pesewas',
  ),
  CurrencyPreset(
    code: 'USD',
    symbol: r'$',
    name: 'US Dollars',
    minorName: 'Cents',
  ),
  CurrencyPreset(
    code: 'EUR',
    symbol: '€',
    name: 'Euros',
    minorName: 'Cents',
  ),
  CurrencyPreset(
    code: 'GBP',
    symbol: '£',
    name: 'British Pounds',
    minorName: 'Pence',
  ),
  CurrencyPreset(
    code: 'NGN',
    symbol: '₦',
    name: 'Nigerian Naira',
    minorName: 'Kobo',
  ),
];

class CurrencySelector extends StatefulWidget {
  const CurrencySelector({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<CurrencySelector> createState() => _CurrencySelectorState();
}

class _CurrencySelectorState extends State<CurrencySelector> {
  bool _isCustomMode = false;
  late final TextEditingController _symbolCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    final isPreset = kStandardCurrencies.any((c) => c.code == widget.store.currencyCode);
    _isCustomMode = !isPreset;
    _symbolCtrl = TextEditingController(text: widget.store.currencySymbol);
    _codeCtrl = TextEditingController(text: widget.store.currencyCode);
    _nameCtrl = TextEditingController(text: widget.store.currencyName);
  }

  @override
  void dispose() {
    _symbolCtrl.dispose();
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentCode = widget.store.currencyCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 5 standard preset buttons + custom chip
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...kStandardCurrencies.map((preset) {
              final isSelected = !_isCustomMode && currentCode == preset.code;
              return ChoiceChip(
                label: Text(
                  '${preset.symbol} ${preset.code}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : GsColors.ink,
                  ),
                ),
                selected: isSelected,
                selectedColor: GsColors.purple,
                backgroundColor: GsColors.canvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isSelected ? GsColors.purple : GsColors.line,
                  ),
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _isCustomMode = false);
                    widget.store.setCurrency(
                      code: preset.code,
                      symbol: preset.symbol,
                      name: preset.name,
                      minorName: preset.minorName,
                    );
                    _symbolCtrl.text = preset.symbol;
                    _codeCtrl.text = preset.code;
                    _nameCtrl.text = preset.name;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Operating currency set to ${preset.name} (${preset.symbol})')),
                    );
                  }
                },
              );
            }),
            ChoiceChip(
              label: Text(
                'Custom Symbol',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: _isCustomMode ? FontWeight.w700 : FontWeight.w600,
                  color: _isCustomMode ? Colors.white : GsColors.ink,
                ),
              ),
              selected: _isCustomMode,
              selectedColor: GsColors.purple,
              backgroundColor: GsColors.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: _isCustomMode ? GsColors.purple : GsColors.line,
                ),
              ),
              onSelected: (selected) {
                if (selected) {
                  setState(() => _isCustomMode = true);
                }
              },
            ),
          ],
        ),

        // Custom currency input fields
        if (_isCustomMode) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GsColors.softPurple,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: GsColors.purple.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Define Custom Currency',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _symbolCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Currency Symbol *',
                    hintText: 'e.g. KSh, R, CFA',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'ISO / Currency Code *',
                    hintText: 'e.g. KES, ZAR',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Currency Name',
                    hintText: 'e.g. Kenyan Shillings',
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: GsColors.purple,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      final sym = _symbolCtrl.text.trim();
                      final code = _codeCtrl.text.trim();
                      final name = _nameCtrl.text.trim();
                      if (sym.isEmpty || code.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter both currency symbol and code.')),
                        );
                        return;
                      }
                      widget.store.setCurrency(
                        code: code,
                        symbol: sym,
                        name: name.isNotEmpty ? name : code,
                        minorName: 'cents',
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Custom currency applied: $sym ($code)')),
                      );
                    },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Apply Custom Currency'),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.info_outline, size: 16, color: GsColors.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Active: ${widget.store.currencyName} (${widget.store.currencySymbol}) · Minor: Integer ${widget.store.minorUnitName}',
                style: const TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
