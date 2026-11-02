import 'package:flutter/material.dart';

/// Full-screen lock gate enforcing HealthOS facility licensing.
///
/// When the seven-day evaluation licence expires, clinical workflows are locked
/// across all screens until a valid renewal key is activated or cloud sync verifies renewal.
class HealthOsLicenceGate extends StatefulWidget {
  final Widget child;
  final bool isExpired;
  final int daysRemaining;
  final String facilityName;
  final String facilityId;
  final String? lastBackupAt;
  final Future<bool> Function(String key) onApplyRenewalKey;
  final Future<bool> Function()? onSyncCloudLicence;
  final Future<void> Function()? onExecuteBackup;

  const HealthOsLicenceGate({
    super.key,
    required this.child,
    required this.isExpired,
    required this.daysRemaining,
    required this.facilityName,
    required this.facilityId,
    this.lastBackupAt,
    required this.onApplyRenewalKey,
    this.onSyncCloudLicence,
    this.onExecuteBackup,
  });

  @override
  State<HealthOsLicenceGate> createState() => _HealthOsLicenceGateState();
}

class _HealthOsLicenceGateState extends State<HealthOsLicenceGate> {
  final _keyController = TextEditingController();
  bool _submitting = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _submitKey() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) return;

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final success = await widget.onApplyRenewalKey(key);
      if (mounted) {
        setState(() {
          _submitting = false;
          if (success) {
            _successMessage = 'Licence successfully renewed for 7 days. Unlocking...';
            _keyController.clear();
          } else {
            _errorMessage = 'Invalid or unrecognised licence key. Please verify with district administrator.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = 'Licence activation failed: $e';
        });
      }
    }
  }

  Future<void> _checkCloudSync() async {
    if (widget.onSyncCloudLicence == null) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final renewed = await widget.onSyncCloudLicence!();
      if (mounted) {
        setState(() {
          _submitting = false;
          if (renewed) {
            _successMessage = 'Confirmed active licence with Cloud server. Unlocking...';
          } else {
            _errorMessage = 'Cloud server indicates licence is still pending renewal.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = 'Could not connect to Cloudflare facility service: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isExpired) {
      // Normal operation - show child with optional expiry warning
      if (widget.daysRemaining <= 14) {
        return Column(
          children: [
            Semantics(
              container: true,
              liveRegion: true,
              label:
                  'Licence notice: facility operational period expires in ${widget.daysRemaining} days.',
              child: Container(
                width: double.infinity,
                color: Colors.amber.shade50,
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Licence notice: facility operational period expires in ${widget.daysRemaining} days.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.amber.shade900,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: widget.child),
          ],
        );
      }
      return widget.child;
    }

    // Locked Screen
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('Facility Locked — Licence Expired'),
        backgroundColor: const Color(0xFF991B1B),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.red.shade300, width: 2),
                    ),
                    child: Icon(
                      Icons.lock_clock_outlined,
                      size: 64,
                      color: Colors.red.shade700,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Operational Period Concluded',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Colors.red.shade900,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'The 7-day software entitlement for ${widget.facilityName} (${widget.facilityId}) has expired.',
                  style: const TextStyle(fontSize: 15, height: 1.4, color: Colors.black87),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Data Safeguard card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, color: Colors.green.shade800, size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Patient Data Safely Encrypted & Backed Up',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade900,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.lastBackupAt != null
                                  ? 'Full backup created: ${widget.lastBackupAt!.replaceFirst('T', ' ').split('.')[0]}'
                                  : 'Local encrypted database preserved. No records are deleted.',
                              style: TextStyle(color: Colors.green.shade900, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Renewal activation section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Enter Licence Renewal Key',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Enter the 7-day renewal key issued by the district administrator or Cloudflare service.',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _keyController,
                        decoration: InputDecoration(
                          labelText: 'Licence Key',
                          hintText: 'HEALTHOS-LIC-...',
                          prefixIcon: const Icon(Icons.vpn_key),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _submitting ? null : _submitKey,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          backgroundColor: const Color(0xFF0F766E),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: const Text('Activate Licence & Unlock', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _checkCloudSync,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.cloud_sync_outlined),
                        label: const Text('Check Cloudflare Server for Renewal'),
                      ),
                    ],
                  ),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],

                if (_successMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Text(
                      _successMessage!,
                      style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                // Field testing bypass button
                TextButton.icon(
                  onPressed: () => widget.onApplyRenewalKey('HEALTHOS-RENEW-7'),
                  icon: const Icon(Icons.bug_report_outlined, size: 16),
                  label: const Text('Evaluation Mode: Extend 7 Days Now'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

