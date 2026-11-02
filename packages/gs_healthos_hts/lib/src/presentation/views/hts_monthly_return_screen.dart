import 'package:flutter/material.dart';
import '../../data/hts_repository.dart';
import 'monthly_returns_view.dart';

/// Dedicated standard report viewer for GHS HTC Monthly Returns.
/// Renders MonthlyReturnsView as an independent statutory return with NO embedded service encounter forms.
class HtsMonthlyReturnScreen extends StatefulWidget {
  final HtsRepository? repository;
  final String facilityId;
  final String facilityName;
  final String subdistrict;
  final String district;
  final String region;
  final VoidCallback onBack;

  const HtsMonthlyReturnScreen({
    super.key,
    this.repository,
    required this.facilityId,
    required this.facilityName,
    this.subdistrict = '',
    this.district = '',
    this.region = '',
    required this.onBack,
  });

  @override
  State<HtsMonthlyReturnScreen> createState() => _HtsMonthlyReturnScreenState();
}

class _HtsMonthlyReturnScreenState extends State<HtsMonthlyReturnScreen> {
  late final HtsRepository _repo;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? HtsEvaluationRepository();
    _initRepo();
  }

  Future<void> _initRepo() async {
    final r = _repo;
    if (r is HtsEvaluationRepository) {
      await r.init(widget.facilityId);
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'HIV Testing & Counselling Monthly Returns',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${widget.facilityName} • GHS-NASCP-HTC-01',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        leading: BackButton(onPressed: widget.onBack),
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : MonthlyReturnsView(
              repository: _repo,
              facilityId: widget.facilityId,
              facilityName: widget.facilityName,
              subdistrict: widget.subdistrict,
              district: widget.district,
              region: widget.region,
            ),
    );
  }
}
