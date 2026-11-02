import 'package:flutter/material.dart';

import '../models/paired_destination.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'myhealth_pairing_screen.dart';

/// My Facilities Screen.
///
/// Displays connected healthcare facilities (CHPS, Health Centres, Hospitals),
/// connection status, received records summary, and allows pairing new facilities
/// via QR code scan or numeric pairing code.
class MyHealthFacilitiesScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthFacilitiesScreen({super.key, required this.service});

  @override
  State<MyHealthFacilitiesScreen> createState() => _MyHealthFacilitiesScreenState();
}

class _MyHealthFacilitiesScreenState extends State<MyHealthFacilitiesScreen> {
  List<PairedDestination> _destinations = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _destinations = widget.service.getPairedDestinations();
    });
  }

  void _openPairingScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthPairingScreen(service: widget.service),
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final allRecords = widget.service.getRecords();

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('My Facilities'),
        backgroundColor: brand.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_link_rounded),
            tooltip: 'Connect facility',
            onPressed: _openPairingScreen,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: brand.border),
            ),
            child: Row(
              children: [
                Icon(Icons.local_hospital_outlined, color: brand.accent, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Connected Healthcare Facilities',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Connect with HealthOS EMR facilities to receive official clinical encounters, prescriptions, and lab tests directly to your device.',
                        style: TextStyle(color: brand.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Facilities List Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Paired Centres',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              FilledButton.tonalIcon(
                onPressed: _openPairingScreen,
                icon: const Icon(Icons.qr_code_scanner, size: 16),
                label: const Text('Connect Facility', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_destinations.isEmpty)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.apartment_outlined, size: 40, color: brand.muted),
                    const SizedBox(height: 12),
                    const Text(
                      'No facilities connected yet',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'When you visit a clinic or hospital using HealthOS EMR, ask for their QR pairing code or scan your personal ID to connect.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: brand.muted, fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan Facility QR'),
                      onPressed: _openPairingScreen,
                    ),
                  ],
                ),
              ),
            )
          else
            ..._destinations.map((dest) {
              final count = allRecords.where((r) {
                if (dest.facilityId != null && dest.facilityId!.isNotEmpty) {
                  return r.provenance.sourceFacilityId == dest.facilityId;
                }
                return r.provenance.sourceFacilityId.contains(dest.facilityName) ||
                    r.summary.contains(dest.facilityName);
              }).length;

              final pairedDate = dest.pairedAt.toLocal();
              final dateStr = '${pairedDate.day.toString().padLeft(2, '0')}/${pairedDate.month.toString().padLeft(2, '0')}/${pairedDate.year}';

              return Card(
                key: ValueKey(dest.id.value),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.teal.withValues(alpha: 0.15),
                            child: const Icon(Icons.local_hospital_rounded, color: Colors.teal, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dest.facilityName,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dest.specialistName != null
                                      ? 'Care team: ${dest.specialistName}'
                                      : 'HealthOS EMR Connected Facility',
                                  style: TextStyle(color: brand.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'Connected',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(height: 1, color: brand.border.withValues(alpha: 0.6)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$count records received',
                            style: TextStyle(
                              color: brand.accent,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Paired $dateStr',
                            style: TextStyle(color: brand.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

