import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../services/auth_service.dart';

/// Screen for managing the logged-in administrator / staff profile,
/// contact details, and updating their 6-digit security PIN after initial creation.
class GsProfileManagerScreen extends StatefulWidget {
  const GsProfileManagerScreen({
    super.key,
    required this.authService,
    this.primaryColor,
    this.appName = 'App',
    this.onProfileUpdated,
  });

  final GsAuthService authService;
  final Color? primaryColor;
  final String appName;
  final VoidCallback? onProfileUpdated;

  @override
  State<GsProfileManagerScreen> createState() => _GsProfileManagerScreenState();
}

class _GsProfileManagerScreenState extends State<GsProfileManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _changePin = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final user = widget.authService.currentUser;
    _nameController = TextEditingController(text: user?.name ?? 'Administrator');
    _phoneController = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = widget.authService.currentUser;
    if (user == null) {
      setState(() => _errorMessage = 'No active user session found. Please sign in again.');
      return;
    }

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    String? currentPin;
    String? newPin;

    if (_changePin) {
      currentPin = _currentPinController.text.trim();
      newPin = _newPinController.text.trim();
      final confirmPin = _confirmPinController.text.trim();

      if (!widget.authService.verifyUserPin(user, currentPin)) {
        setState(() => _errorMessage = 'Current PIN is incorrect. Please check and try again.');
        return;
      }
      if (newPin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(newPin)) {
        setState(() => _errorMessage = 'New PIN must be exactly 6 numeric digits.');
        return;
      }
      if (newPin != confirmPin) {
        setState(() => _errorMessage = 'New PIN and confirmation PIN do not match.');
        return;
      }
    }

    try {
      widget.authService.updateCurrentUserProfile(
        name: name,
        phone: phone,
        currentPin: currentPin,
        newPin: newPin,
      );

      widget.onProfileUpdated?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _changePin
                  ? 'Profile and 6-digit PIN updated successfully.'
                  : 'Profile details updated successfully.',
            ),
            backgroundColor: widget.primaryColor ?? GsColors.emerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to update profile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.primaryColor ?? GsColors.purple;
    final currentUser = widget.authService.currentUser;
    final userRole = currentUser != null ? widget.authService.getRole(currentUser.roleId) : null;

    final initial = (currentUser?.name.isNotEmpty ?? false)
        ? currentUser!.name.substring(0, 1).toUpperCase()
        : 'A';

    return Scaffold(
      backgroundColor: GsColors.canvas,
      appBar: AppBar(
        title: Text('${widget.appName} Profile Manager'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            children: [
              // 1. User Header Badge Card
              GsPanel(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: primary.withValues(alpha: 0.12),
                      foregroundColor: primary,
                      child: Text(
                        initial,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentUser?.name ?? 'Administrator',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: GsColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: primary.withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  userRole?.name ?? 'Administrator',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  currentUser?.phone.isNotEmpty == true
                                      ? currentUser!.phone
                                      : 'No phone registered',
                                  style: const TextStyle(fontSize: 12.5, color: GsColors.muted),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GsColors.crimson.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: GsColors.crimson.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: GsColors.crimson, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: GsColors.crimson,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 2. Basic Profile Updates Card
              GsPanel(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.person_outline_rounded, color: primary, size: 22),
                        const SizedBox(width: 10),
                        const Text(
                          'Personal & Contact Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: GsColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Update your display name and telephone number on record.',
                      style: TextStyle(fontSize: 13, color: GsColors.muted),
                    ),
                    const SizedBox(height: 16),

                    // Full Name Field
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        hintText: 'e.g. Samuel Boateng',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter your name.';
                        }
                        if (val.trim().length < 2) {
                          return 'Name must be at least 2 characters.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Telephone Field
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Telephone / WhatsApp *',
                        hintText: 'e.g. 024 478 9900',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                        helperText: 'Ghana phone format (024 ...) or international number',
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter your contact phone number.';
                        }
                        final clean = val.replaceAll(RegExp(r'[^0-9+]'), '');
                        if (clean.length < 9) {
                          return 'Please enter a valid phone number (at least 9 digits).';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 3. Security & 6-Digit PIN Update Card
              GsPanel(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lock_reset_rounded, color: primary, size: 22),
                            const SizedBox(width: 10),
                            const Text(
                              'Security 6-Digit PIN',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: GsColors.ink,
                              ),
                            ),
                          ],
                        ),
                        Switch.adaptive(
                          value: _changePin,
                          activeTrackColor: primary,
                          activeThumbColor: Colors.white,
                          onChanged: (val) {
                            setState(() {
                              _changePin = val;
                              if (!val) {
                                _currentPinController.clear();
                                _newPinController.clear();
                                _confirmPinController.clear();
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _changePin
                          ? 'Enter your current PIN to verify your identity, then provide your new 6-digit PIN.'
                          : 'Toggle switch to change your 6-digit login PIN.',
                      style: const TextStyle(fontSize: 13, color: GsColors.muted),
                    ),

                    if (_changePin) ...[
                      const SizedBox(height: 18),

                      // Current PIN
                      TextFormField(
                        controller: _currentPinController,
                        decoration: InputDecoration(
                          labelText: 'Current 6-Digit PIN *',
                          hintText: '••••••',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureCurrent ? Icons.visibility_off : Icons.visibility,
                            ),
                            onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                          ),
                        ),
                        obscureText: _obscureCurrent,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        validator: (val) {
                          if (!_changePin) return null;
                          if (val == null || val.trim().isEmpty) {
                            return 'Current PIN is required to change PIN.';
                          }
                          if (val.trim().length != 6) {
                            return 'PIN must be 6 digits.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // New PIN
                      TextFormField(
                        controller: _newPinController,
                        decoration: InputDecoration(
                          labelText: 'New 6-Digit PIN *',
                          hintText: '••••••',
                          prefixIcon: const Icon(Icons.vpn_key_outlined),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureNew ? Icons.visibility_off : Icons.visibility,
                            ),
                            onPressed: () => setState(() => _obscureNew = !_obscureNew),
                          ),
                        ),
                        obscureText: _obscureNew,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        validator: (val) {
                          if (!_changePin) return null;
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter your new 6-digit PIN.';
                          }
                          if (val.trim().length != 6) {
                            return 'PIN must be exactly 6 digits.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Confirm New PIN
                      TextFormField(
                        controller: _confirmPinController,
                        decoration: InputDecoration(
                          labelText: 'Confirm New 6-Digit PIN *',
                          hintText: '••••••',
                          prefixIcon: const Icon(Icons.check_circle_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                            ),
                            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                        ),
                        obscureText: _obscureConfirm,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        validator: (val) {
                          if (!_changePin) return null;
                          if (val == null || val.trim().isEmpty) {
                            return 'Please confirm your new PIN.';
                          }
                          if (val.trim() != _newPinController.text.trim()) {
                            return 'Confirmation PIN does not match.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // 4. Primary Save Action Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: _saveProfile,
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.save_outlined, size: 20),
                  label: const Text(
                    'Save Profile Changes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
