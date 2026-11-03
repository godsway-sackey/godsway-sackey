import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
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
    final raw = widget.renewal['requested_expires_at']?.toString() ?? '';
    final parsed = DateTime.tryParse(raw);
    final date = parsed ?? DateTime.now().add(const Duration(days: 365));
    _expiryCtrl = TextEditingController(text: GsDate.format(date));
  }

  @override
  void dispose() {
    _expiryCtrl.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    final expiry = GsDate.parse(_expiryCtrl.text);
    if (expiry == null || !expiry.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Choose a valid future expiry date (DD-MM-YYYY).'),
      ));
      return;
    }
    setState(() => _saving = true);
    try {
      final isoDate = '${expiry.year.toString().padLeft(4, '0')}-'
          '${expiry.month.toString().padLeft(2, '0')}-'
          '${expiry.day.toString().padLeft(2, '0')}';
      await widget.store.reviewRenewal(widget.renewal, 'approved',
          expiryDate: isoDate);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Renewal approved and recorded.'),
      ));
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Renewal approval failed: $error'),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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

              GsDateField(
                key: const Key('owner_renewal_expiry'),
                controller: _expiryCtrl,
                label: 'New expiry date',
                required: true,
                firstDate: DateTime.now(),
                lastDate: DateTime(2100, 12, 31),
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
