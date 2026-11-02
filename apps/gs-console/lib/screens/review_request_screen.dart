import 'package:flutter/material.dart';
import '../data/console_store.dart';

class ReviewRequestScreen extends StatefulWidget {
  final Map<String, dynamic> request;
  final ConsoleStore store;

  const ReviewRequestScreen({
    super.key,
    required this.request,
    required this.store,
  });

  @override
  State<ReviewRequestScreen> createState() => _ReviewRequestScreenState();
}

class _ReviewRequestScreenState extends State<ReviewRequestScreen> {
  late String _status;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _responseCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.request['status']?.toString() ?? 'new';
    if (![
      'new',
      'assessing',
      'quoted',
      'in_progress',
      'completed',
      'declined',
    ].contains(_status)) {
      _status = 'assessing';
    }
    _notesCtrl = TextEditingController(
      text: widget.request['owner_notes']?.toString() ?? '',
    );
    _responseCtrl = TextEditingController(
      text: widget.request['owner_response']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _responseCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.store.updateServiceRequest(
      requestId: widget.request['id']?.toString() ?? '',
      status: _status,
      ownerNotes: _notesCtrl.text.trim(),
      ownerResponse: _responseCtrl.text.trim(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Service request updated successfully.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.store.palette;
    final title = widget.request['title']?.toString() ?? 'Service Request';
    final facilityName = widget.request['facility_name']?.toString() ??
        widget.request['facility_id']?.toString() ??
        'Facility';
    final serviceType = widget.request['service_type']?.toString() ?? 'Inquiry';
    final details = widget.request['details']?.toString() ?? '';

    return Scaffold(
      backgroundColor: p.bgCanvas,
      appBar: AppBar(
        title: Text(
          'Review Request — $title',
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
              // Request Header Card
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
                        Icon(Icons.inbox_outlined, color: p.primary, size: 26),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: p.textMain,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$facilityName · Service: $serviceType',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.primary,
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        details,
                        style: TextStyle(fontSize: 14, color: p.textMain, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'REQUEST STATUS & TRIAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: _status,
                decoration: const InputDecoration(
                  labelText: 'Current Status *',
                  prefixIcon: Icon(Icons.rule_outlined),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'new', child: Text('New')),
                  DropdownMenuItem(value: 'assessing', child: Text('Assessing / In Review')),
                  DropdownMenuItem(value: 'quoted', child: Text('Quoted / Awaiting Payment')),
                  DropdownMenuItem(value: 'in_progress', child: Text('In Progress / Activating')),
                  DropdownMenuItem(value: 'completed', child: Text('Completed & Activated')),
                  DropdownMenuItem(value: 'declined', child: Text('Declined')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),

              const SizedBox(height: 18),

              Text(
                'NOTES & CLIENT CORRESPONDENCE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Private Owner Notes',
                  hintText: 'Internal deal notes, discount granted, or follow-up schedule...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _responseCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Response Visible to Client / Facility',
                  hintText: 'Message explaining approval, 16-digit code instructions, etc...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 28),

              // Full length button
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: const Text(
                    'Update & Save Request',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
