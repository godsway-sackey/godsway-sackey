import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../services/firebase_auth_client.dart';

/// Reusable optional Cloud Account & Sync settings card powered by Firebase Authentication (`geesackey-2`).
///
/// Offline local usage NEVER depends on signing in here; signing in strictly links an optional
/// authenticated cloud account for encrypted cloud backup/sync across devices.
class GsCloudAccountPanel extends StatefulWidget {
  const GsCloudAccountPanel({
    super.key,
    required this.firebaseAuth,
    this.accentColor = GsColors.teal,
    this.onSyncNow,
    this.lastSyncedSummary,
  });

  final GsFirebaseAuthClient firebaseAuth;
  final Color accentColor;
  final Future<String> Function()? onSyncNow;
  final String? lastSyncedSummary;

  @override
  State<GsCloudAccountPanel> createState() => _GsCloudAccountPanelState();
}

class _GsCloudAccountPanelState extends State<GsCloudAccountPanel> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _createMode = false;
  bool _obscurePassword = true;
  bool _isSyncing = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    setState(() {
      _statusMessage = null;
      _isError = false;
    });
    try {
      if (_createMode) {
        await widget.firebaseAuth.createAccountWithEmailPassword(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      } else {
        await widget.firebaseAuth.signInWithEmailPassword(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }
      _passwordCtrl.clear();
      if (mounted) {
        setState(() {
          _statusMessage =
              'Signed in to Cloud Account (${widget.firebaseAuth.session?.email}). Local records remain stored offline on this device.';
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = e.toString();
          _isError = true;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    setState(() {
      _statusMessage = null;
      _isError = false;
    });
    try {
      await widget.firebaseAuth.sendPasswordResetEmail(_emailCtrl.text);
      if (mounted) {
        setState(() {
          _statusMessage =
              'Password reset instructions sent if an account exists for ${_emailCtrl.text.trim()}.';
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = e.toString();
          _isError = true;
        });
      }
    }
  }

  Future<void> _triggerSync() async {
    if (widget.onSyncNow == null) return;
    setState(() {
      _isSyncing = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final summary = await widget.onSyncNow!();
      if (mounted) {
        setState(() {
          _statusMessage = summary;
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Cloud sync notice: $e';
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.firebaseAuth,
      builder: (context, _) {
        final auth = widget.firebaseAuth;
        final session = auth.session;
        return GsPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_outlined, color: widget.accentColor),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Optional Cloud Account & Sync',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: GsColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'This app works 100% offline using local device storage. Sign in with your Godsway Sackey Firebase account only if you want authenticated cloud backup & sync.',
                style: TextStyle(fontSize: 13.5, color: GsColors.muted),
              ),
              const SizedBox(height: 12),
              if (!auth.isConfigured)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GsColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GsColors.line),
                  ),
                  child: const Text(
                    'Cloud sign-in is disabled in this offline development build. Local encrypted device storage and file backups are active.',
                    style: TextStyle(fontSize: 13, color: GsColors.muted),
                  ),
                )
              else if (auth.isSignedIn && session != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Connected: ${session.email}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF065F46),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        auth.isSyncGraceExpired
                            ? 'Offline grace period expired — reconnect and sign in again to sync.'
                            : (widget.lastSyncedSummary ??
                                'Authenticated via Firebase (${GsFirebaseAuthClient.projectId})'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (widget.onSyncNow != null)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: widget.accentColor,
                        ),
                        onPressed:
                            (_isSyncing || auth.isSyncGraceExpired) ? null : _triggerSync,
                        icon: const Icon(Icons.sync, size: 18),
                        label: Text(_isSyncing ? 'Syncing...' : 'Sync Encrypted Snapshot Now'),
                      ),
                    OutlinedButton.icon(
                      onPressed: auth.isBusy
                          ? null
                          : () async {
                              await auth.signOut();
                              if (mounted) {
                                setState(() {
                                  _statusMessage =
                                      'Signed out of cloud account. Local device records were kept intact.';
                                  _isError = false;
                                });
                              }
                            },
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Sign Out of Cloud'),
                    ),
                  ],
                ),
              ] else ...[
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password (min 8 characters)',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip:
                          _obscurePassword ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: widget.accentColor,
                      ),
                      onPressed: auth.isBusy ? null : _submitAuth,
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: Text(
                        auth.isBusy
                            ? 'Connecting...'
                            : (_createMode
                                ? 'Create Cloud Account'
                                : 'Sign In to Cloud'),
                      ),
                    ),
                    TextButton(
                      onPressed: auth.isBusy
                          ? null
                          : () => setState(() => _createMode = !_createMode),
                      child: Text(
                        _createMode
                            ? 'Already have an account? Sign in'
                            : 'Create new account',
                      ),
                    ),
                    TextButton(
                      onPressed: auth.isBusy ? null : _resetPassword,
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
              ],
              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _isError ? GsColors.navActiveRed : GsColors.emerald,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
