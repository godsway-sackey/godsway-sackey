import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/worker.dart';

/// Minimal local admin unlock. Does not initialize the online account portal,
/// issue invitations or authorise other facilities by knowing a PIN.
class LocalAdminLoginPage extends StatefulWidget {
  const LocalAdminLoginPage({
    super.key,
    required this.onAuthenticated,
    required this.onImportAccessFile,
  });

  final Future<void> Function(Worker) onAuthenticated;
  final VoidCallback onImportAccessFile;

  @override
  State<LocalAdminLoginPage> createState() => _LocalAdminLoginPageState();
}

class _LocalAdminLoginPageState extends State<LocalAdminLoginPage> {
  final _username = TextEditingController();
  final _pin = TextEditingController();
  bool _submitting = false;
  bool _hidden = true;
  String? _error;
  int _failures = 0;
  DateTime? _lockUntil;

  @override
  void dispose() {
    _username.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_submitting) return;
    final lockedUntil = _lockUntil;
    if (lockedUntil != null && DateTime.now().isBefore(lockedUntil)) {
      setState(() => _error = 'Too many attempts. Try again shortly.');
      return;
    }
    if (_username.text.trim().isEmpty || _pin.text.trim().isEmpty) {
      setState(() => _error = 'Enter your username and PIN.');
      return;
    }
    setState(() { _submitting = true; _error = null; });
    try {
      final worker = await HealthCentreLocalStore.instance.workers.authenticate(
        _username.text.trim().toLowerCase(),
        _pin.text.trim(),
      );
      if (worker == null || !worker.active) {
        _failures++;
        if (_failures >= 5) {
          _lockUntil = DateTime.now().add(const Duration(minutes: 1));
          _failures = 0;
        }
        if (mounted) {
          setState(() {
            _error = _lockUntil == null
                ? 'Incorrect username or PIN.'
                : 'Too many attempts. Try again in one minute.';
            _submitting = false;
          });
        }
        return;
      }
      _pin.clear();
      await widget.onAuthenticated(worker);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Unable to unlock this device. Try again.';
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
      title: const Text('HealthOS'),
      automaticallyImplyLeading: false,
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24, 32, 24, 32 + MediaQuery.viewInsetsOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.local_hospital_outlined, size: 56,
                  color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 14),
                Text('HealthOS',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('Welcome back · Offline login',
                  textAlign: TextAlign.center),
                const SizedBox(height: 28),
                TextField(
                  key: const Key('healthos_simple_username'),
                  controller: _username,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('healthos_simple_pin'),
                  controller: _pin,
                  obscureText: _hidden,
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _unlock(),
                  decoration: InputDecoration(
                    labelText: 'PIN',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _hidden ? 'Show PIN' : 'Hide PIN',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(_hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, key: const Key('healthos_simple_login_error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 22),
                FilledButton(
                  key: const Key('healthos_simple_unlock'),
                  onPressed: _submitting ? null : _unlock,
                  child: Text(_submitting ? 'Unlocking…' : 'Unlock'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  key: const Key('healthos_simple_import_access'),
                  onPressed: widget.onImportAccessFile,
                  child: const Text('Import access file on this device'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
