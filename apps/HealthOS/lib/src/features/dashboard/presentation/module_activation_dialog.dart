import 'package:flutter/material.dart';
import '../../../core/security/clinical_licence_access.dart';

/// Clean dialog for entering a 16-digit one-time activation code issued from GS Console.
class ModuleActivationDialog extends StatefulWidget {
  final String? initialGroupId;
  final VoidCallback? onActivated;

  const ModuleActivationDialog({
    super.key,
    this.initialGroupId,
    this.onActivated,
  });

  static Future<void> show(
    BuildContext context, {
    String? initialGroupId,
    VoidCallback? onActivated,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => ModuleActivationDialog(
        initialGroupId: initialGroupId,
        onActivated: onActivated,
      ),
    );
  }

  @override
  State<ModuleActivationDialog> createState() => _ModuleActivationDialogState();
}

class _ModuleActivationDialogState extends State<ModuleActivationDialog> {
  final TextEditingController _codeController = TextEditingController();
  late String _selectedGroupId;
  bool _activating = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _selectedGroupId = widget.initialGroupId ?? 'healthos_all';
    if (!healthOsModuleGroups.any((g) => g.id == _selectedGroupId) && _selectedGroupId != 'healthos_all') {
      _selectedGroupId = 'healthos_all';
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _redeemCode() async {
    final raw = _codeController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your 16-digit activation code.';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _activating = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final success = await ClinicalLicenceAccess.instance.redeemActivationCode(
        raw,
        targetGroupId: _selectedGroupId == 'healthos_all' ? null : _selectedGroupId,
      );

      if (mounted) {
        if (success) {
          setState(() {
            _activating = false;
            _successMessage = 'Module group successfully activated! Standard Register & Reports are now unlocked.';
          });
          widget.onActivated?.call();
          Future.delayed(const Duration(milliseconds: 1200), () {
            if (mounted) Navigator.of(context).pop();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _activating = false;
          _errorMessage = e.toString().replaceFirst('FormatException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.key_rounded, color: Color(0xFF6366F1), size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Activate Clinical Module Group',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'Activation requires verified online redemption and a signed facility licence',
                          style: TextStyle(color: theme.hintColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFC7D2FE)),
                ),
                child: const Text(
                  'The code must be redeemed online through the authorised facility portal. Installing a verified signed grant then allows the corresponding Standard Register '
                  'and DHIMS2/Statutory reports for free. The Core Facility Suite remains free forever.',
                  style: TextStyle(color: Color(0xFF312E81), fontSize: 12),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedGroupId,
                decoration: const InputDecoration(
                  labelText: 'Target Clinical Group',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'healthos_all',
                    child: Text('Full Commercial Suite (All 8 Groups)'),
                  ),
                  ...healthOsModuleGroups.where((g) => !g.isCoreFree).map((g) {
                    return DropdownMenuItem(
                      value: g.id,
                      child: Text(g.title),
                    );
                  }),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedGroupId = val);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
                decoration: InputDecoration(
                  labelText: '16-Digit Activation Code',
                  hintText: 'XXXX-XXXX-XXXX-XXXX',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.pin_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => _codeController.clear(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_successMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _successMessage!,
                          style: const TextStyle(color: Color(0xFF065F46), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _activating ? null : _redeemCode,
                icon: _activating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.verified_rounded),
                label: Text(_activating ? 'Verifying Code...' : 'Check Code Requirements'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
