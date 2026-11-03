import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../services/auth_service.dart';
import '../services/telemetry_service.dart';

/// Standard Initial Setup & Lock Screen for all Godsway Sackey applications.
/// Adopts the authentic 6-digit PIN keypad layout with administrator onboarding,
/// Ghana market advisory terms consent, and non-blocking telemetry collection.
class GsPinAuthScreen extends StatefulWidget {
  const GsPinAuthScreen({
    super.key,
    required this.appName,
    required this.appIcon,
    required this.primaryColor,
    required this.hasAdminPin,
    required this.onSetupPin,
    required this.onUnlock,
    this.initialAdminName = 'Administrator',
    this.appId,
    this.telemetryEnabled = true,
    this.marketSpecificSetup = true,
    this.authService,
  });

  final String appName;
  final IconData appIcon;
  final Color primaryColor;
  final bool hasAdminPin;
  final void Function(String pin, String adminName, bool isGhanaUser) onSetupPin;
  final bool Function(String pin) onUnlock;
  final String initialAdminName;
  final String? appId;
  final bool telemetryEnabled;
  /// When false, show neutral EMR preview terms without country selection.
  final bool marketSpecificSetup;
  final GsAuthService? authService;

  @override
  State<GsPinAuthScreen> createState() => _GsPinAuthScreenState();
}

class _GsPinAuthScreenState extends State<GsPinAuthScreen> {
  late final TextEditingController _adminNameController;
  String _currentPin = '';
  String? _setupInitialPin;
  String? _errorMessage;
  bool _termsAccepted = false;
  bool _isGhanaUser = true;

  @override
  void initState() {
    super.initState();
    _adminNameController = TextEditingController(text: widget.initialAdminName);
    _isGhanaUser = widget.marketSpecificSetup;
  }

  @override
  void dispose() {
    _adminNameController.dispose();
    super.dispose();
  }

  bool get _isSetup => !widget.hasAdminPin;
  bool get _isConfirming => _isSetup && _setupInitialPin != null;

  String get _title {
    if (!_isSetup) return 'Enter ${widget.appName} PIN';
    return _isConfirming ? 'Confirm ${widget.appName} PIN' : 'Setup ${widget.appName} PIN';
  }

  String get _subtitle {
    if (!_isSetup) return 'Admin account with 6 digit pin';
    return _isConfirming ? 'Re-enter your 6-digit PIN to confirm' : 'Admin account with 6 digit pin';
  }

  void _onDigitPressed(String digit) {
    if (_isSetup && !_isConfirming && !_termsAccepted) {
      setState(() {
        _errorMessage = 'Please tick the agreement box to accept the Terms & Privacy Notice.';
      });
      return;
    }

    if (_currentPin.length >= 6) return;
    setState(() {
      _errorMessage = null;
      _currentPin += digit;
    });

    if (_currentPin.length == 6) {
      _processPin();
    }
  }

  void _onDeletePressed() {
    if (_currentPin.isEmpty) return;
    setState(() {
      _errorMessage = null;
      _currentPin = _currentPin.substring(0, _currentPin.length - 1);
    });
  }

  void _processPin() {
    if (_isSetup) {
      final adminName = _adminNameController.text.trim();
      if (adminName.isEmpty) {
        setState(() {
          _errorMessage = 'Please enter an administrator username';
          _currentPin = '';
        });
        return;
      }

      if (_setupInitialPin == null) {
        setState(() {
          _setupInitialPin = _currentPin;
          _currentPin = '';
        });
      } else {
        if (_currentPin == _setupInitialPin) {
          if (widget.telemetryEnabled) {
            // Record non-blocking onboarding intake & explicit Ghana advisory consent
            GsTelemetryService.instance.recordOnboarding(
              appId: widget.appId ?? widget.appName.toLowerCase(),
              username: adminName,
              isGhanaUser: _isGhanaUser,
              marketingConsent: _termsAccepted && _isGhanaUser,
            );
          }

          widget.onSetupPin(_currentPin, adminName, _isGhanaUser);
        } else {
          setState(() {
            _errorMessage = 'PIN mismatch. Please set up your 6-digit PIN again.';
            _setupInitialPin = null;
            _currentPin = '';
          });
        }
      }
    } else {
      final auth = widget.authService;
      if (auth != null && auth.isLockedOut) {
        setState(() {
          _errorMessage =
              'Too many failed PIN attempts. Please wait ${auth.lockoutRemainingSeconds}s and try again.';
          _currentPin = '';
        });
        return;
      }
      final success = widget.onUnlock(_currentPin);
      if (!success) {
        final locked = auth != null && auth.isLockedOut;
        setState(() {
          _errorMessage = locked
              ? 'Too many failed PIN attempts. Locked for ${auth.lockoutRemainingSeconds}s.'
              : 'Wrong PIN. Please try again.';
          _currentPin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GsColors.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                    // App Icon Badge
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: widget.primaryColor,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: widget.primaryColor.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.appIcon,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      _title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: GsColors.ink,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: GsColors.muted,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),

                  // Admin Name Input (Step 1 of Setup)
                  if (_isSetup && !_isConfirming) ...[
                    TextFormField(
                      controller: _adminNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Administrator Username *',
                        hintText: 'e.g. Administrator',
                        prefixIcon: Icon(Icons.person_outline, color: widget.primaryColor),
                        filled: true,
                        fillColor: GsColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: GsColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: widget.primaryColor, width: 2),
                        ),
                      ),
                      onChanged: (_) {
                        if (_errorMessage != null) {
                          setState(() => _errorMessage = null);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // Terms of Service, Privacy & Data Collection Consent Box
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _termsAccepted ? widget.primaryColor.withValues(alpha: 0.35) : GsColors.line,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                key: const Key('terms_agreement_checkbox'),
                                value: _termsAccepted,
                                activeColor: widget.primaryColor,
                                onChanged: (val) {
                                  setState(() {
                                    _termsAccepted = val ?? false;
                                    if (_termsAccepted) _errorMessage = null;
                                  });
                                },
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _termsAccepted = !_termsAccepted;
                                      if (_termsAccepted) _errorMessage = null;
                                    });
                                  },
                                  child: const Text(
                                    'I accept the Terms & Privacy Policy *',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: GsColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              !widget.marketSpecificSetup
                                  ? 'EMR preview only. Records are not yet reliably preserved across restarts. Do not enter real patient information; use demonstration data until security and persistence are verified.'
                                  : widget.telemetryEnabled
                                      ? 'Local records remain stored on this device. Setup records basic onboarding details; for users in Ghana, ticking this box authorizes optional advisory follow-up and referral support. International users evaluate under "as-is" terms.'
                                      : 'Offline setup: data stays on the device unless an available export or sync action is used.',
                              style: const TextStyle(fontSize: 11, color: GsColors.muted, height: 1.35),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (widget.marketSpecificSetup) Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _isGhanaUser ? 'Region: Ghana (Active Market)' : 'Region: International (Evaluation)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _isGhanaUser ? const Color(0xFF047857) : GsColors.muted,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(50, 24),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () => setState(() => _isGhanaUser = !_isGhanaUser),
                                  child: Text(
                                    _isGhanaUser ? 'Switch' : 'Set Ghana',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_isConfirming) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: widget.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Admin: ${_adminNameController.text.trim().isEmpty ? "Administrator" : _adminNameController.text.trim()}${widget.marketSpecificSetup ? (_isGhanaUser ? ' • Ghana' : ' • Global') : ''}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: widget.primaryColor,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: GsColors.navActiveRed,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                  const SizedBox(height: 14),

                  // 6 PIN Dots Indicator
                  Semantics(
                    label: '${_currentPin.length} of 6 digits entered',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (index) {
                        final filled = index < _currentPin.length;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled ? widget.primaryColor : Colors.transparent,
                            border: Border.all(
                              color: widget.primaryColor,
                              width: 2,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Keypad
                  _buildKeypad(),

                  if (_isConfirming) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _setupInitialPin = null;
                          _currentPin = '';
                          _errorMessage = null;
                        });
                      },
                      child: const Text(
                        'Start over',
                        style: TextStyle(
                          color: GsColors.muted,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        _buildKeypadRow(['1', '2', '3']),
        const SizedBox(height: 12),
        _buildKeypadRow(['4', '5', '6']),
        const SizedBox(height: 12),
        _buildKeypadRow(['7', '8', '9']),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 68, height: 58),
            const SizedBox(width: 20),
            _buildKeypadButton('0'),
            const SizedBox(width: 20),
            _buildDeleteButton(),
          ],
        ),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildKeypadButton(digits[0]),
        const SizedBox(width: 20),
        _buildKeypadButton(digits[1]),
        const SizedBox(width: 20),
        _buildKeypadButton(digits[2]),
      ],
    );
  }

  Widget _buildKeypadButton(String digit) {
    return SizedBox(
      width: 68,
      height: 58,
      child: Semantics(
        button: true,
        label: digit,
        child: Material(
          color: GsColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: GsColors.line, width: 1),
          ),
          elevation: 1,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _onDigitPressed(digit),
            child: Center(
              child: Text(
                digit,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: GsColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButton() {
    return SizedBox(
      width: 68,
      height: 58,
      child: Semantics(
        button: true,
        label: 'Delete digit',
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _onDeletePressed,
            child: const Center(
              child: Icon(
                Icons.backspace_outlined,
                size: 24,
                color: GsColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}


// Backward compatibility aliases
typedef SoosPinAuthScreen = GsPinAuthScreen;
typedef gsPinAuthScreen = GsPinAuthScreen;
