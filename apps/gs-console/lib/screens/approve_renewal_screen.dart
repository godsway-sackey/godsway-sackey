import 'package:flutter/material.dart';
import '../data/console_store.dart';

class ApproveRenewalScreen extends StatefulWidget {
  final Map<String, dynamic> renewal;
  final ConsoleStore store;

  const ApproveRenewalScreen({
    super.key,
    required this.renewal,
    required this.store,
  });

  @override
  State<ApproveRenewalScreen> createState() => _ApproveRenewalScreenState();
}

class _ApproveRenewalScreenState extends State<ApproveRenewalScreen> {
  late final TextEditingController _expiryCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final defaultDate = DateTime.now()
        .toUtc()
        .add(const Duration(days: 365))
        .toIso8601String()
        .substring(0, 10);
    _expiryCtrl = TextEditingController(
      text: widget.renewal['requested_expires_at']?.toString().isNotEmpty == true
          ? widget.renewal['requested_expires_at'].toString().substring(0, 10)
          : defaultDate,
    );
  }

  @override
  void dispose() {
    _expiryCtrl.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    setState(() => _saving = true);
    await widget.store.reviewRenewal(
      widget.renewal,
      'approved',
      expiryDate: _expiryCtrl.text.trim(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Renewal approved, signed and activated!')),
      );
      Navigator.of(context).pop();
    }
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
          'Approve Renewal — $displayName',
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
                        Icon(Icons.workspace_premium_outlined, color: p.primary, size: 26),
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
                      'Request ID: ${widget.renewal['id']}',
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'NEW EXPIRY DATE & SIGNING',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'Confirm the new licence expiry date before cryptographically signing and activating this renewal.',
                style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.4),
              ),
              const SizedBox(height: 14),

              TextField(
                key: const Key('owner_renewal_expiry'),
                controller: _expiryCtrl,
                decoration: const InputDecoration(
                  labelText: 'New Expiry Date (YYYY-MM-DD) *',
                  prefixIcon: Icon(Icons.event_available_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  key: const Key('owner_confirm_renewal'),
                  onPressed: _saving ? null : _approve,
                  icon: const Icon(Icons.verified),
                  label: const Text(
                    'Sign and Activate Renewal',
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
