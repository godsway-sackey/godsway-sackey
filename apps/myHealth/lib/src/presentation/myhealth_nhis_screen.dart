import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';

/// Digital NHIS membership workspace.
///
/// Features:
/// - Digital membership card with member name, masked number (tap to reveal),
///   verification status badge, and validity dates.
/// - Scannable QR code for clinic registration counters.
/// - Edit/update NHIS details.
/// - Renewal reminder toggle.
class MyHealthNhisScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthNhisScreen({super.key, required this.service});

  @override
  State<MyHealthNhisScreen> createState() => _MyHealthNhisScreenState();
}

class _MyHealthNhisScreenState extends State<MyHealthNhisScreen> {
  PatientProfile? _profile;
  bool _revealNumber = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _profile = widget.service.getMasterPatientProfile();
    });
  }

  String _maskNhisNumber(String raw) {
    if (raw.length <= 4) return raw;
    final lastFour = raw.substring(raw.length - 4);
    final maskedPrefix = '•' * (raw.length - 4);
    // Group in chunks of 4 for readability
    final full = '$maskedPrefix$lastFour';
    final buffer = StringBuffer();
    for (int i = 0; i < full.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(full[i]);
    }
    return buffer.toString();
  }

  void _showEditNhisDialog() {
    final profile = _profile;
    final numberCtrl = TextEditingController(text: profile?.nhisNumber ?? '');
    DateTime? selectedExpiry = profile?.nhisExpiryDate;
    String status = profile?.nhisStatus ?? 'User-Entered Information';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        final theme = Theme.of(ctx);

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shield_outlined, color: brand.accent, size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Edit NHIS Membership',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: numberCtrl,
                      keyboardType: TextInputType.text,
                      decoration: const InputDecoration(
                        labelText: 'NHIS Membership Number',
                        hintText: 'e.g. 12345678',
                        prefixIcon: Icon(Icons.credit_card),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(
                        labelText: 'Membership Status',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'User-Entered Information',
                          child: Text('User-Entered Information'),
                        ),
                        DropdownMenuItem(
                          value: 'Verified Active',
                          child: Text('Verified Active'),
                        ),
                        DropdownMenuItem(
                          value: 'Verified Inactive/Expired',
                          child: Text('Verified Inactive/Expired'),
                        ),
                        DropdownMenuItem(
                          value: 'Not Checked',
                          child: Text('Not Checked'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => status = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: brand.border),
                      ),
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: Text(
                        selectedExpiry == null
                            ? 'Select Expiry Date'
                            : 'Expires: ${selectedExpiry!.day}/${selectedExpiry!.month}/${selectedExpiry!.year}',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedExpiry ?? DateTime.now().add(const Duration(days: 365)),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2040),
                          );
                          if (picked != null) {
                            setModalState(() => selectedExpiry = picked);
                          }
                        },
                        child: const Text('Change'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () {
                        final rawNumber = numberCtrl.text.trim();
                        widget.service.updateMasterPatientProfile(
                          nhisNumber: rawNumber.isNotEmpty ? rawNumber : null,
                          nhisStatus: status,
                          nhisExpiryDate: selectedExpiry,
                        );
                        Navigator.of(ctx).pop();
                        _refresh();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('NHIS membership details updated.')),
                        );
                      },
                      child: const Text('Save Membership Details'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'Verified Active':
        return Colors.green.shade700;
      case 'Verified Inactive/Expired':
        return Colors.red.shade700;
      case 'User-Entered Information':
        return Colors.amber.shade800;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final profile = _profile;

    final nhisNumber = profile?.nhisNumber ?? '';
    final nhisStatus = profile?.nhisStatus ?? (nhisNumber.isNotEmpty ? 'User-Entered Information' : 'Not Checked');
    final nhisExpiry = profile?.nhisExpiryDate;
    final memberName = profile?.fullName.isNotEmpty == true ? profile!.fullName : 'Patient Name Not Set';

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('My NHIS'),
        backgroundColor: brand.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit details',
            onPressed: _showEditNhisDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
        children: [
          // Digital NHIS Card
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00695C), Color(0xFF004D40)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'NATIONAL HEALTH INSURANCE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _statusColor(nhisStatus),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        nhisStatus,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  memberName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      nhisNumber.isNotEmpty
                          ? (_revealNumber ? nhisNumber : _maskNhisNumber(nhisNumber))
                          : 'No Card Number Recorded',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 16,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    if (nhisNumber.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _revealNumber = !_revealNumber),
                        child: Icon(
                          _revealNumber ? Icons.visibility_off : Icons.visibility,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'VALID THRU',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nhisExpiry != null
                              ? '${nhisExpiry.day.toString().padLeft(2, '0')}/${nhisExpiry.month.toString().padLeft(2, '0')}/${nhisExpiry.year}'
                              : 'Not recorded',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white60),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                      ),
                      onPressed: _showEditNhisDialog,
                      icon: const Icon(Icons.edit, size: 14),
                      label: const Text('Update', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // QR Code for counter check-in
          if (nhisNumber.isNotEmpty)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.qr_code_2_rounded, color: brand.accent, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Facility Check-in QR',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: 'NHIS:$nhisNumber|NAME:$memberName',
                          version: QrVersions.auto,
                          size: 160.0,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Present this QR code at any HealthOS clinic counter for rapid membership lookup without physical cards.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: brand.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Information Notice
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: brand.accent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'About NHIS Integration',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Recording your NHIS number allows health facilities to verify your claims status, link medications covered under the scheme, and avoid out-of-pocket charges for eligible services.',
                    style: TextStyle(color: brand.muted, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
