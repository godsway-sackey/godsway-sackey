import 'package:flutter/material.dart';

import '../services/myhealth_firebase_identity_service.dart';

/// Optional identity connection. Deliberately separate from vault PIN,
/// recovery, family profiles, clinical records, and consent-based sharing.
class MyHealthFirebaseAccountScreen extends StatefulWidget {
  const MyHealthFirebaseAccountScreen({super.key, this.identityService});

  final MyHealthFirebaseIdentityService? identityService;

  @override
  State<MyHealthFirebaseAccountScreen> createState() =>
      _MyHealthFirebaseAccountScreenState();
}

class _MyHealthFirebaseAccountScreenState
    extends State<MyHealthFirebaseAccountScreen> {
  late final MyHealthFirebaseIdentityService _identity;
  late final bool _ownsIdentity;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _message;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _ownsIdentity = widget.identityService == null;
    _identity = widget.identityService ?? MyHealthFirebaseIdentityService();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    if (_ownsIdentity) _identity.dispose();
    super.dispose();
  }

  String _cleanError(Object error) {
    final raw = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('StateError: ', '')
        .replaceFirst('Bad state: ', '')
        .trim();
    if (raw.contains('ClientException') ||
        raw.contains('Failed to fetch') ||
        raw.contains('SocketException') ||
        raw.contains('Connection refused') ||
        raw.contains('NetworkError')) {
      return 'Unable to reach the sign-in server. Please check your network connection and try again.';
    }
    return raw;
  }

  Future<void> _submit() async {
    if (_busy || !_identity.isConfigured) return;
    if (!_email.text.contains('@') || _password.text.length < 8) {
      setState(() {
        _error = true;
        _message = 'Enter a valid email and password of at least 8 characters.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_register) {
        await _identity.register(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (mounted) {
          setState(() {
            _register = false;
            _error = false;
            _message = 'Check your inbox for the email verification link. '
                'After verifying your email, return here and sign in.';
          });
        }
      } else {
        final identity = await _identity.signIn(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (mounted) {
          setState(() {
            _error = false;
            _message = 'Verified account: ${identity.email}';
          });
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = true;
          _message = _cleanError(error);
        });
      }
    } finally {
      _password.clear();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _identity.sendPasswordReset(_email.text.trim());
      if (mounted) {
        setState(() {
          _error = false;
          _message = 'If this email has an account, password reset instructions '
              'have been emailed.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = true;
          _message = _cleanError(error);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final connected = _identity.verifiedIdentity;
    return Scaffold(
      appBar: AppBar(title: const Text('HealthOS Account')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_user_outlined, size: 56),
                    const SizedBox(height: 14),
                    Text(
                      'Connect your HealthOS identity',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Optional. myHealth remains available offline using your '
                      'existing local PIN. Signing in does not upload, merge, '
                      'or grant an EMR access to your health records.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    if (!_identity.isConfigured) ...[
                      const Text(
                        'Online HealthOS identity is not configured in '
                        'this build. Your offline myHealth vault still works.',
                      ),
                    ] else if (connected != null) ...[
                      ListTile(
                        leading: const Icon(Icons.check_circle_outline, color: Color(0xFF027A48)),
                        title: const Text('Email verified', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(connected.email),
                      ),
                      const Text(
                        'Identity connected for this app session only. '
                        'Clinical sharing requires separate patient consent '
                        'and a verified receiving facility.',
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => setState(() {
                          _identity.disconnect();
                          _message = null;
                        }),
                        icon: const Icon(Icons.logout),
                        label: const Text('Disconnect HealthOS account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ] else ...[
                      TextField(
                        key: const Key('myhealth_firebase_email'),
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(fontSize: 16),
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          labelStyle: TextStyle(fontSize: 15),
                          prefixIcon: Icon(Icons.email_outlined, size: 22),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        key: const Key('myhealth_firebase_password'),
                        controller: _password,
                        obscureText: true,
                        style: const TextStyle(fontSize: 16),
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          labelStyle: TextStyle(fontSize: 15),
                          prefixIcon: Icon(Icons.lock_outlined, size: 22),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        key: const Key('myhealth_firebase_submit'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _busy ? null : _submit,
                        icon: const Icon(Icons.login, size: 22),
                        label: Text(
                          _busy
                              ? 'Connecting…'
                              : _register
                                  ? 'Create Account & Verify Email'
                                  : 'Sign In',
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _busy
                            ? null
                            : () => setState(() => _register = !_register),
                        child: Text(
                          _register
                              ? 'Already have an account? Sign In'
                              : 'New here? Create a free account',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _busy ? null : _resetPassword,
                        child: const Text('Forgot password?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ],
                    if (_message != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _error ? const Color(0xFFFFF1F2) : const Color(0xFFECFDF3),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _error ? const Color(0xFFFECDD3) : const Color(0xFFA6F4C5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _error ? Icons.error_outline : Icons.check_circle_outline,
                              color: _error ? const Color(0xFFB42318) : const Color(0xFF027A48),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _message!,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _error ? const Color(0xFFB42318) : const Color(0xFF027A48),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    const Text(
                      'This step authenticates your account only; it does not '
                      'create EMR facility membership or share medical records without explicit permission.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
