import 'package:flutter/material.dart';
import '../data/console_store.dart';

class VerifyPaymentScreen extends StatefulWidget {
  final Map<String, dynamic> renewal;
  final ConsoleStore store;

  const VerifyPaymentScreen({
    super.key,
    required this.renewal,
    required this.store,
  });

  @override
  State<VerifyPaymentScreen> createState() => _VerifyPaymentScreenState();
}

class _VerifyPaymentScreenState extends State<VerifyPaymentScreen> {
  late final TextEditingController _refCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _refCtrl = TextEditingController(
      text: widget.renewal['payment_reference']?.toString() ?? 'MOMO-GH-',
    );
  }

  @override
  void dispose() {
    _refCtrl.dispose();
    super.dispose();
  }

  void _verify() {
    final ref = _refCtrl.text.trim();
    if (ref.isEmpty) return;
    setState(() => _saving = true);
    widget.store.verifyRenewalPayment(
      widget.renewal['id']?.toString() ?? '',
      ref,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment verified successfully.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.store.palette;
    final displayName = widget.renewal['display_name']?.toString() ??
        widget.renewal['facility_id']?.toString() ??
        'Facility';

    return Scaffold(
      backgroundColor: p.bgCanvas,
      appBar: AppBar(
        title: Text(
          'Verify Payment — $displayName',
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
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.cardSurface,
                  borderRadius: BorderRadius.circular(p.cardRadius),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.payment_outlined, color: p.primary, size: 26),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            displayName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: p.textMain,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Renewal Request ID: ${widget.renewal['id']}',
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'TRANSACTION DETAILS & PROOF',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _refCtrl,
                decoration: const InputDecoration(
                  labelText: 'MoMo / Bank Transaction Reference *',
                  hintText: 'e.g. MOMO-GH-9481230',
                  prefixIcon: Icon(Icons.receipt_long_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _verify,
                  icon: const Icon(Icons.verified),
                  label: const Text(
                    'Mark Payment Verified',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
