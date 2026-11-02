import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/patient_profile.dart';
import '../services/myhealth_cloud_backup_service.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';

enum MyHealthAuthMode { register, login }

class MyHealthAuthScreen extends StatefulWidget {
  final MyHealthService service;
  final VoidCallback onAuthenticated;

  const MyHealthAuthScreen({
    super.key,
    required this.service,
    required this.onAuthenticated,
  });

  @override
  State<MyHealthAuthScreen> createState() => _MyHealthAuthScreenState();
}

class _MyHealthAuthScreenState extends State<MyHealthAuthScreen> {
  late MyHealthAuthMode _mode;
  final _formKey = GlobalKey<FormState>();

  final _firstNameCtrl = TextEditingController();
  final _surnameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();

  bool _enableCloudBackup = false;
  bool _termsAccepted = true;
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.service.getMasterPatientProfile();
    _mode = (profile != null)
        ? MyHealthAuthMode.login
        : MyHealthAuthMode.register;
    if (profile != null) {
      final digits = (profile.phoneNumber ?? '').replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );
      _phoneCtrl.text = digits.length > 10
          ? digits.substring(digits.length - 10)
          : digits;
    }
    _enableCloudBackup = true;
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _surnameCtrl.dispose();
    _phoneCtrl.dispose();
    _pinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = _phoneCtrl.text.trim();
    final pin = _pinCtrl.text.trim();

    if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
      setState(() {
        _errorMessage =
            'Phone number must be exactly 10 digits (e.g. 0244123456).';
      });
      return;
    }

    if (pin.length != 6) {
      setState(() {
        _errorMessage = 'PIN must be exactly 6 numeric digits.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    if (_mode == MyHealthAuthMode.register) {
      if (!_termsAccepted) {
        setState(() {
          _errorMessage = 'Please tick the agreement box to accept the Terms & Privacy Notice.';
          _isLoading = false;
        });
        return;
      }
      if (pin != _confirmPinCtrl.text.trim()) {
        setState(() {
          _errorMessage = 'PINs do not match. Please verify.';
          _isLoading = false;
        });
        return;
      }

      final isRegistered = await MyHealthCloudBackupService.isAccountRegistered(
        phoneNumber: phone,
        service: widget.service,
      );
      if (isRegistered) {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'An account is already registered for $phone. Details are linked and locked to prevent duplicates. Please switch to "Sign In / Restore Account" below.';
          _isLoading = false;
        });
        return;
      }

      // PRESERVE EXISTING LOCAL DATA: Do not call resetVault()!
      // If a local profile exists, update it or create without deleting existing records/observations.
      final existingProfile = widget.service.getMasterPatientProfile();
      final Result<PatientProfile, String> result;
      if (existingProfile != null) {
        result = widget.service.updateMasterPatientProfile(
          givenName: _firstNameCtrl.text.trim(),
          familyName: _surnameCtrl.text.trim(),
          phoneNumber: phone,
          newPin: pin,
        );
      } else {
        result = widget.service.createMasterPatientProfile(
          givenName: _firstNameCtrl.text.trim(),
          familyName: _surnameCtrl.text.trim(),
          phoneNumber: phone,
          pin: pin,
        );
      }

      if (result.isSuccess) {
        widget.service.updatePreferences(
          cloudBackupEnabled: _enableCloudBackup,
        );
        if (_enableCloudBackup) {
          // Note: Insecure XOR push is disabled; user should use Settings -> Backup & Restore -> Export Encrypted Backup
          await MyHealthCloudBackupService.pushEncryptedBackup(
            service: widget.service,
            phoneNumber: phone,
            pin: pin,
          );
        }
        if (!mounted) return;
        setState(() => _isLoading = false);
        // After account creation, users go directly to Home.
        // Full profile completion is done progressively via More -> My Profile -> Edit Details.
        widget.onAuthenticated();
      } else {
        setState(() {
          _errorMessage = result.errorOrNull ?? 'Registration failed';
          _isLoading = false;
        });
      }
    } else {
      // Login / Multi-device Restore mode
      final localProfile = widget.service.getMasterPatientProfile();
      final localPhoneDigits = (localProfile?.phoneNumber ?? '').replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );

      // 1. If local profile matches the entered 10-digit phone number, verify local PIN
      if (localProfile != null &&
          (localPhoneDigits.isEmpty || localPhoneDigits == phone)) {
        if (widget.service.verifyMasterPin(pin)) {
          if (widget.service.getPreferences().cloudBackupEnabled) {
            MyHealthCloudBackupService.pushEncryptedBackup(
              service: widget.service,
              phoneNumber: phone,
              pin: pin,
            ).ignore();
          }
          if (!mounted) return;
          setState(() => _isLoading = false);
          widget.onAuthenticated();
          return;
        } else {
          setState(() {
            _errorMessage = 'Incorrect 6-digit PIN. Please try again.';
            _isLoading = false;
          });
          return;
        }
      }

      // 2. Otherwise restore encrypted account & vault from KV using 10-digit phone + 6-digit PIN
      final restored = await MyHealthCloudBackupService.restoreEncryptedBackup(
        service: widget.service,
        phoneNumber: phone,
        pin: pin,
      );
      if (!mounted) return;
      if (restored.isSuccess) {
        setState(() => _isLoading = false);
        widget.onAuthenticated();
      } else {
        setState(() {
          _errorMessage =
              restored.errorOrNull ??
              'Could not sign in or restore account. Check your 10-digit phone number and 6-digit PIN.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final hasProfile = widget.service.getMasterPatientProfile() != null;

    return Scaffold(
      backgroundColor: brand.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: GSSpacing.phonePagePadding,
              vertical: GSSpacing.md,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 4,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  side: BorderSide(color: brand.border, width: 1.5),
                ),
                color: brand.cardSolid,
                child: Padding(
                  padding: const EdgeInsets.all(GSSpacing.base),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Header badge. Theme selection is available only after
                        // sign-in under Settings → Appearance.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(width: 40),
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: brand.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: brand.accent.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.favorite_rounded,
                                size: 30,
                                color: brand.accent,
                              ),
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                        const SizedBox(height: GSSpacing.sm),
                        Text(
                          'myHealth',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: brand.primary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _mode == MyHealthAuthMode.register
                              ? 'Create your personal health companion account'
                              : (hasProfile
                                    ? 'Unlock your private health vault with your 6-digit PIN'
                                    : 'Sign in with your 10-digit phone & 6-digit PIN to restore your account'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: brand.muted,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: GSSpacing.md),

                        // Mode Selector Tab (Always shown so users can Sign In / Restore on another device)
                        Container(
                          margin: const EdgeInsets.only(bottom: GSSpacing.md),
                          decoration: BoxDecoration(
                            color: brand.background,
                            borderRadius: BorderRadius.circular(
                              brand.buttonRadius,
                            ),
                            border: Border.all(color: brand.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      _mode = MyHealthAuthMode.register;
                                      _errorMessage = null;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(
                                    brand.buttonRadius,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _mode == MyHealthAuthMode.register
                                          ? brand.accent
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(
                                        brand.buttonRadius,
                                      ),
                                    ),
                                    child: Text(
                                      'Create Account',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color:
                                            _mode == MyHealthAuthMode.register
                                            ? Colors.white
                                            : brand.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      _mode = MyHealthAuthMode.login;
                                      _errorMessage = null;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(
                                    brand.buttonRadius,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _mode == MyHealthAuthMode.login
                                          ? brand.accent
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(
                                        brand.buttonRadius,
                                      ),
                                    ),
                                    child: Text(
                                      hasProfile
                                          ? 'Unlock Vault'
                                          : 'Sign In / Restore',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: _mode == MyHealthAuthMode.login
                                            ? Colors.white
                                            : brand.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (_errorMessage != null)
                          Container(
                            padding: const EdgeInsets.all(GSSpacing.sm),
                            margin: const EdgeInsets.only(bottom: GSSpacing.md),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(
                                brand.buttonRadius,
                              ),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 18,
                                  color: Colors.red.shade700,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      color: Colors.red.shade800,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (_mode == MyHealthAuthMode.register) ...[
                          TextFormField(
                            controller: _firstNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'First Name *',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your first name'
                                : null,
                          ),
                          const SizedBox(height: GSSpacing.sm),
                          TextFormField(
                            controller: _surnameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Surname *',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your surname'
                                : null,
                          ),
                          const SizedBox(height: GSSpacing.sm),
                        ],

                        // 10-Digit Phone Number Only
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Phone Number (10 digits) *',
                            hintText: '0244123456',
                            counterText: '',
                            prefixIcon: Icon(Icons.phone_android_rounded),
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final digits = (v ?? '').trim();
                            if (!RegExp(r'^\d{10}$').hasMatch(digits)) {
                              return 'Enter a valid 10-digit phone number (e.g. 0244123456)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: GSSpacing.sm),

                        TextFormField(
                          controller: _pinCtrl,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          maxLength: 6,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          decoration: const InputDecoration(
                            labelText: '6-Digit Security PIN *',
                            prefixIcon: Icon(Icons.lock_outline),
                            counterText: '',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().length != 6) {
                              return 'PIN must be exactly 6 digits';
                            }
                            return null;
                          },
                        ),

                        if (_mode == MyHealthAuthMode.register) ...[
                          const SizedBox(height: GSSpacing.sm),
                          TextFormField(
                            controller: _confirmPinCtrl,
                            keyboardType: TextInputType.number,
                            obscureText: true,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Confirm 6-Digit PIN *',
                              prefixIcon: Icon(Icons.lock_clock_outlined),
                              counterText: '',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              if (v == null ||
                                  v.trim() != _pinCtrl.text.trim()) {
                                return 'PINs must match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: GSSpacing.md),

                          // Encrypted KV Multi-Device Backup Checkbox Card
                          InkWell(
                            borderRadius: BorderRadius.circular(
                              brand.buttonRadius,
                            ),
                            onTap: () {
                              setState(
                                () => _enableCloudBackup = !_enableCloudBackup,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _enableCloudBackup
                                    ? brand.accentGlow
                                    : brand.background,
                                borderRadius: BorderRadius.circular(
                                  brand.buttonRadius,
                                ),
                                border: Border.all(
                                  color: _enableCloudBackup
                                      ? brand.accent
                                      : brand.border,
                                  width: _enableCloudBackup ? 1.8 : 1.2,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: _enableCloudBackup,
                                    activeColor: brand.accent,
                                    onChanged: (val) {
                                      setState(
                                        () => _enableCloudBackup = val ?? true,
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Back up account for another device',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: brand.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Secured with your 6-digit PIN in encrypted KV storage so you can sign in and restore your health records on another phone or browser.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: brand.muted,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Risk warning banner if user unchecks backup
                          if (!_enableCloudBackup) ...[
                            const SizedBox(height: GSSpacing.sm),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(
                                  brand.buttonRadius,
                                ),
                                border: Border.all(
                                  color: Colors.amber.shade600,
                                  width: 1.4,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.amber.shade900,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Risk of No Backup: Without encrypted backup enabled, your account and health records stay only on this device. If you lose this phone, clear browser data, or switch devices, your records cannot be recovered.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.brown.shade900,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: GSSpacing.sm),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: brand.background,
                              borderRadius: BorderRadius.circular(brand.buttonRadius),
                              border: Border.all(color: brand.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Checkbox(
                                      key: const Key('terms_agreement_checkbox'),
                                      value: _termsAccepted,
                                      activeColor: brand.accent,
                                      onChanged: (val) {
                                        setState(() => _termsAccepted = val ?? false);
                                      },
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() => _termsAccepted = !_termsAccepted);
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text(
                                            'I agree to the Terms of Service & Privacy Notice. I consent to product improvement and follow-up data collection.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: brand.text,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(left: 48, bottom: 4),
                                  child: Text(
                                    'Applies to Ghana only. Other jurisdictions test at their own discretion.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: brand.muted,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: GSSpacing.md),

                        FilledButton(
                          onPressed: _isLoading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: brand.accent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                brand.buttonRadius,
                              ),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _mode == MyHealthAuthMode.register
                                      ? 'Create Account & Enter'
                                      : (hasProfile
                                            ? 'Unlock myHealth'
                                            : 'Sign In & Restore Vault'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),

                        const SizedBox(height: GSSpacing.sm),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: brand.accent,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Protected by your app PIN • Works offline',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: brand.muted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
