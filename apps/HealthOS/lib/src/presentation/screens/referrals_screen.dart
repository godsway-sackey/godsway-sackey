import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import '../widgets/page_title.dart';
import '../widgets/section_card.dart';

class ReferralsScreen extends StatefulWidget {
  const ReferralsScreen({super.key, required this.repository, required this.facility});
  final HealthRepository repository;
  final FacilityProfile facility;
  @override
  State<ReferralsScreen> createState() => _ReferralsScreenState();
}
class _ReferralsScreenState extends State<ReferralsScreen> {
  List<ReferralRecord> _referrals = [];
  @override
  void initState() { super.initState(); _reload(); }
  Future<void> _reload() async {
    final items = await widget.repository.getInboundReferrals(widget.facility.id);
    if (mounted) setState(() => _referrals = items);
  }
  Future<void> _acknowledge(ReferralRecord record) async {
    try {
      await widget.repository.changeReferralStatus(record.id, ReferralStatus.acknowledged);
      await _reload();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const PageTitle('Incoming referrals',
      subtitle: 'CHPS → Health Centre referral coordination'),
    const SizedBox(height: 12),
    const Text('Synthetic inbox only. No patient chart disclosure or live cross-facility authentication.'),
    const SizedBox(height: 16),
    if (_referrals.isEmpty) const Text('No referrals yet.'),
    ..._referrals.map((r) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.reason, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text('From: ${r.fromFacilityId}'),
        Text('Status: ${r.status.name}'),
        if (r.status == ReferralStatus.requested) ...[
          const SizedBox(height: 12),
          FilledButton(onPressed: () => _acknowledge(r), child: const Text('Acknowledge referral')),
        ],
      ])),
    )),
  ]);
}
