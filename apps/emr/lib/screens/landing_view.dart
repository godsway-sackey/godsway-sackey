import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';

class LandingView extends StatelessWidget {
  final VoidCallback onEnterEHR;
  const LandingView({super.key, required this.onEnterEHR});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GsColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: GsColors.crimson.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: GsColors.crimson.withOpacity(0.3)),
                ),
                child: const Text(
                  'DIGITAL HEALTH FOR THE LAST MILE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: GsColors.crimson,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              const Icon(
                Icons.local_hospital_rounded,
                size: 64,
                color: GsColors.crimson,
              ),
              const SizedBox(height: 16),
              const Text(
                'Reaching the Unreached.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: GsColors.ink,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'EMR is an offline-first, dynamic Electronic Medical Record and register system designed specifically for clinics, health centres, and community health teams.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: GsColors.ink.withOpacity(0.7),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),

              // Launch Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.arrow_forward_rounded, size: 22),
                  label: const Text(
                    'Launch Facility EMR',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GsColors.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    elevation: 3,
                  ),
                  onPressed: onEnterEHR,
                ),
              ),
              const SizedBox(height: 36),

              // Features Grid
              _buildFeatureCard(
                icon: Icons.wifi_off_rounded,
                title: 'Offline Workflow Preview',
                description:
                    'The current preview lets you explore registers without a network connection. Changes to patient records are not yet safely persisted across restarts; use demonstration data only.',
              ),
              const SizedBox(height: 16),
              _buildFeatureCard(
                icon: Icons.list_alt_rounded,
                title: 'Available Registers & Studio',
                description:
                    'Browse configurable healthcare register templates for data entry, or build custom registers in the separate Studio.',
              ),
              const SizedBox(height: 16),
              _buildFeatureCard(
                icon: Icons.auto_graph_rounded,
                title: 'Summary Reports & Analytics',
                description:
                    'Explore descriptive statistics from the available register entries. Generate generic CSV summaries for review; these are not official or certified regulatory returns.',
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: GsColors.crimson.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: GsColors.crimson, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: GsColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
