import 'package:flutter/material.dart';
import '../data/console_store.dart';
import '../data/models.dart';

class ModuleEntitlementsScreen extends StatefulWidget {
  final Map<String, dynamic> facility;
  final ConsoleStore store;

  const ModuleEntitlementsScreen({
    super.key,
    required this.facility,
    required this.store,
  });

  @override
  State<ModuleEntitlementsScreen> createState() => _ModuleEntitlementsScreenState();
}

class _ModuleEntitlementsScreenState extends State<ModuleEntitlementsScreen> {
  late String _facilityId;
  late String _appId;
  late PortfolioAppDef _appDef;
  late Set<String> _selectedModules;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _facilityId = widget.facility['facility_id']?.toString() ?? '';
    _appId = widget.facility['app_id']?.toString() ?? 'healthos';
    _appDef = PortfolioAppDef.byId(_appId);
    _selectedModules = (widget.facility['modules'] as List? ?? [])
        .map((e) => e.toString())
        .toSet();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.store.updateClientModules(widget.facility, _selectedModules.toList());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved entitlements for ${widget.facility['display_name'] ?? _facilityId}.'),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.store.palette;
    final displayName = widget.facility['display_name']?.toString() ?? _facilityId;

    return Scaffold(
      backgroundColor: p.bgCanvas,
      appBar: AppBar(
        title: Text(
          'Entitlements — $displayName',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Facility & Application Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.cardSurface,
                  borderRadius: BorderRadius.circular(p.cardRadius),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(_appDef.icon, color: p.primary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: p.textMain,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_appDef.name} · Facility ID: $_facilityId',
                            style: TextStyle(fontSize: 13, color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'AUTHORISED MODULES & ENTITLEMENTS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'Toggle the commercial or optional clinical modules authorised for this client. Saving re-signs the cryptographic entitlement certificate.',
                style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.4),
              ),
              const SizedBox(height: 14),

              for (final mod in _appDef.modules)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: p.cardSurface,
                    borderRadius: BorderRadius.circular(p.cardRadius),
                    border: Border.all(
                      color: _selectedModules.contains(mod.id)
                          ? p.accent
                          : p.border,
                      width: _selectedModules.contains(mod.id) ? 1.5 : 1,
                    ),
                  ),
                  child: CheckboxListTile(
                    value: _selectedModules.contains(mod.id),
                    activeColor: p.accent,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: Text(
                      mod.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: p.textMain,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          mod.description,
                          style: TextStyle(fontSize: 12.5, color: p.textMuted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatGhsPesewas(mod.annualPricePesewas)}/yr · ID: ${mod.id}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.primary,
                          ),
                        ),
                      ],
                    ),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedModules.add(mod.id);
                        } else {
                          _selectedModules.remove(mod.id);
                        }
                      });
                    },
                  ),
                ),

              const SizedBox(height: 24),

              // Full length button
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.verified_outlined),
                  label: const Text(
                    'Save & Sign Entitlements',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
