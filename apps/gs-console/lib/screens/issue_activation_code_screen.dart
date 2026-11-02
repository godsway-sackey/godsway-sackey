import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/console_store.dart';
import '../data/models.dart';

class IssueActivationCodeScreen extends StatefulWidget {
  final Map<String, dynamic> facility;
  final ConsoleStore store;

  const IssueActivationCodeScreen({
    super.key,
    required this.facility,
    required this.store,
  });

  @override
  State<IssueActivationCodeScreen> createState() => _IssueActivationCodeScreenState();
}

class _IssueActivationCodeScreenState extends State<IssueActivationCodeScreen> {
  late String _facilityId;
  late String _appId;
  late PortfolioAppDef _appDef;
  late String _selectedModuleId;
  String? _newlyIssuedCode;
  String? _newlyIssuedExpiry;

  @override
  void initState() {
    super.initState();
    _facilityId = widget.facility['facility_id']?.toString() ?? '';
    _appId = widget.facility['app_id']?.toString() ?? 'healthos';
    _appDef = PortfolioAppDef.byId(_appId);
    _selectedModuleId = _appDef.modules.first.id;
  }

  Future<void> _generateCode() async {
    final issued = await widget.store.issueActivationCode(
      facilityId: _facilityId,
      moduleId: _selectedModuleId,
    );
    setState(() {
      _newlyIssuedCode = issued['activation_code']?.toString();
      _newlyIssuedExpiry = issued['expires_at']?.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.store.palette;
    final displayName = widget.facility['display_name']?.toString() ?? _facilityId;
    final clientCodes = widget.store.activationCodes
        .where((c) => c['facility_id'] == _facilityId)
        .toList();

    return Scaffold(
      backgroundColor: p.bgCanvas,
      appBar: AppBar(
        title: Text(
          'Issue Code — $displayName',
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
              // Client Header Card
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
                            '${_appDef.name} · Target ID: $_facilityId',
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
                'SELECT MODULE OR COMMERCIAL SUITE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: _selectedModuleId,
                decoration: const InputDecoration(
                  labelText: 'Target Module / License to Unlock *',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final m in _appDef.modules)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text(
                        '${m.title} (${formatGhsPesewas(m.annualPricePesewas)}/yr)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedModuleId = val);
                },
              ),

              const SizedBox(height: 20),

              // Full length button
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  key: const Key('issue_activation_code_modal_btn'),
                  onPressed: _generateCode,
                  icon: const Icon(Icons.key_rounded),
                  label: const Text(
                    'Generate 16-Digit One-Time Code',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              if (_newlyIssuedCode != null) ...[
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.teal.shade800, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'NEW 16-DIGIT CODE GENERATED',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.teal.shade900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        _newlyIssuedCode!,
                        style: TextStyle(
                          fontSize: 24,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w900,
                          color: Colors.teal.shade900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Valid until $_newlyIssuedExpiry. Give this 16-digit code to the facility administrator to redeem directly on device.',
                        style: TextStyle(fontSize: 12.5, color: Colors.teal.shade900),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _newlyIssuedCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied 16-digit code to clipboard!')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy 16-Digit Code'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 28),

              Text(
                'PREVIOUSLY ISSUED CODES (${clientCodes.length})',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              if (clientCodes.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.cardSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.border),
                  ),
                  child: Center(
                    child: Text(
                      'No activation codes issued to this client yet.',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  ),
                )
              else
                for (final code in clientCodes)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.cardSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                code['activation_code']?.toString() ?? '',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: p.textMain,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${code['module_title'] ?? code['module_id']} · Expires: ${code['expires_at']}',
                                style: TextStyle(fontSize: 11.5, color: p.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 18),
                          tooltip: 'Copy',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(
                              text: code['activation_code']?.toString() ?? '',
                            ));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied code to clipboard.')),
                            );
                          },
                        ),
                      ],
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
