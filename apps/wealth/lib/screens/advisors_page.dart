import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/wealth_store.dart';
import '../data/models.dart';

class AdvisorsPage extends StatefulWidget {
  const AdvisorsPage({super.key, required this.store});

  final WealthStore store;

  @override
  State<AdvisorsPage> createState() => _AdvisorsPageState();
}

class _AdvisorsPageState extends State<AdvisorsPage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _consentChecked = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, dynamic>? _submissionResult;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onFieldChanged);
    _phoneCtrl.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onFieldChanged);
    _phoneCtrl.removeListener(_onFieldChanged);
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _isFormValid {
    final name = _nameCtrl.text.trim();
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9+]'), '');
    return name.length >= 2 && digits.length >= 9 && _consentChecked;
  }

  Future<void> _handleSubmit() async {
    if (!_isFormValid || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final res = await widget.store.submitSupportRequest(
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        consentGiven: true,
      );

      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submissionResult = res;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _openWhatsApp() async {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    if (!_consentChecked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please agree to the contact consent checkbox before opening WhatsApp.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please enter your Name and Phone before opening WhatsApp.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final message =
        'Hello, my name is $name ($phone). I would like to seek support regarding ${widget.store.activeMode == WealthMode.susu ? 'SmartSusu' : 'Wealth pension planning'}.';
    // International WhatsApp number for 0269609634 without exposing recipient in visible UI
    final url =
        'https://wa.me/233269609634?text=${Uri.encodeComponent(message)}';
    final uri = Uri.parse(url);

    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Could not launch WhatsApp. Please ensure WhatsApp is installed or use Submit Request.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Could not launch WhatsApp. Please use Submit Request below.'),
          ),
        );
      }
    }
  }

  void _resetForm() {
    setState(() {
      _submissionResult = null;
      _errorMessage = null;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _consentChecked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GsColors.canvas,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Seek Support Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: GsColors.line, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _submissionResult != null
                  ? _buildSuccessView(_submissionResult!)
                  : _buildSupportForm(),
            ),
            const SizedBox(height: 24),

            // Additional context & help info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: GsColors.line),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined,
                      size: 22, color: Color(0xFF0D9488)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your contact information is stored securely on the Cloudflare backend for the sole purpose of responding to your inquiry. We never share your details with third parties.',
                      style: TextStyle(
                        fontSize: 12,
                        color: GsColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title and WhatsApp action header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seek Support',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: GsColors.ink,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    widget.store.activeMode == WealthMode.susu
                        ? 'Need help with SmartSusu? Leave your contact details and we will get in touch.'
                        : 'Need help with Wealth planning? Leave your contact details and we will get in touch.',
                    style: TextStyle(
                      fontSize: 13,
                      color: GsColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // WhatsApp Share icon button
            Tooltip(
              message: 'Share request on WhatsApp',
              child: InkWell(
                key: const Key('whatsapp_share_button'),
                onTap: _openWhatsApp,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF25D366),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF25D366).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 1. Full Name
        TextField(
          key: const Key('support_name_field'),
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Full Name *',
            hintText: 'e.g. Kwame Mensah',
            filled: true,
            fillColor: GsColors.canvas,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
        const SizedBox(height: 14),

        // 2. Phone / WhatsApp
        TextField(
          key: const Key('support_phone_field'),
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Phone / WhatsApp *',
            hintText: '024 400 0000',
            filled: true,
            fillColor: GsColors.canvas,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Consent Checkbox
        InkWell(
          onTap: () {
            setState(() {
              _consentChecked = !_consentChecked;
            });
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  key: const Key('support_consent_checkbox'),
                  value: _consentChecked,
                  activeColor: const Color(0xFF059669),
                  onChanged: (val) {
                    setState(() {
                      _consentChecked = val ?? false;
                    });
                  },
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'I agree to be contacted by phone or WhatsApp regarding my support request.',
                    style: TextStyle(
                        fontSize: 12, color: GsColors.ink, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Error message if any
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline,
                    color: Color(0xFFDC2626), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFFDC2626)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // 4. Submit Request button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            key: const Key('support_submit_button'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isFormValid && !_isSubmitting ? _handleSubmit : null,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(
              _isSubmitting ? 'Submitting...' : 'Submit Request',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(Map<String, dynamic> result) {
    final ref = result['referralRef']?.toString() ?? 'GS-WLT-RECEIVED';
    return Column(
      children: [
        const CircleAvatar(
          radius: 28,
          backgroundColor: Color(0xFFD1FAE5),
          child: Icon(Icons.check_circle_rounded,
              size: 38, color: Color(0xFF059669)),
        ),
        const SizedBox(height: 14),
        const Text(
          'Support Request Received',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: GsColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Thank you for reaching out. We have received your request and will get in touch with you shortly.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: GsColors.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: Text(
            'Reference: $ref',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF047857),
            ),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: _resetForm,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF047857),
            side: const BorderSide(color: Color(0xFF10B981)),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Submit Another Request'),
        ),
      ],
    );
  }
}
