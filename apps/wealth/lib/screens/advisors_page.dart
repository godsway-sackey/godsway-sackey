import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/wealth_store.dart';

class AdvisorsPage extends StatefulWidget {
  const AdvisorsPage({super.key, required this.store});

  final WealthStore store;

  @override
  State<AdvisorsPage> createState() => _AdvisorsPageState();
}

class _AdvisorsPageState extends State<AdvisorsPage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _workCtrl = TextEditingController();
  final _formKey = GlobalKey();
  bool _submitted = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _workCtrl.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final work = _workCtrl.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your Name and Phone number.')),
      );
      return;
    }

    widget.store.submitInquiry(
      fullName: name,
      phone: phone,
      occupationOrEmployer: work.isEmpty ? 'Self-Employed' : work,
    );

    setState(() {
      _submitted = true;
    });
  }

  void _selectTrusteeForReferral(String trusteeName) {
    setState(() {
      _workCtrl.text = trusteeName;
      _submitted = false;
    });
    Scrollable.ensureVisible(
      _formKey.currentContext ?? context,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Selected "$trusteeName" for referral assistance.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isEnrolled = store.isEnrolled;

    return Scaffold(
      backgroundColor: GsColors.canvas,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Mobile Money Direct USSD (Dynamically shown when user is finally enrolled - Image 4)
            if (isEnrolled) ...[
              GsGlassCard(
                accentColor: const Color(0xFF10B981),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.dialpad_rounded, color: Color(0xFF047857), size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MoMo Quick Dial Deposit',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GsColors.ink),
                              ),
                              Text(
                                'Enrolled with ${store.enrolledCompany}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF047857)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'DIAL ON PHONE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF34D399),
                                  letterSpacing: 1.2,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '*714*333#',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, color: Color(0xFF34D399)),
                            tooltip: 'Copy shortcode',
                            onPressed: () {
                              Clipboard.setData(const ClipboardData(text: '*714*333#'));
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shortcode copied!')));
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Pending Enrollment banner
              GsGlassCard(
                accentColor: const Color(0xFF10B981),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.pending_actions_rounded, color: Color(0xFF047857), size: 28),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pending Trustee Enrollment',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GsColors.ink),
                              ),
                              Text(
                                'Direct MoMo deposits activate after scheme enrollment',
                                style: TextStyle(fontSize: 12, color: GsColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: GsColors.line),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.info_outline_rounded, size: 20, color: GsColors.muted),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Not enrolled yet. Submit your details below to connect with a licensed trustee for referral and setup, or select your scheme in Settings.',
                              style: TextStyle(fontSize: 12, color: GsColors.muted, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            // 2. Confidential Setup Assistance & Referral Form
            Container(
              key: _formKey,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: GsColors.line, width: 1.2),
              ),
              child: _submitted
                  ? _buildSuccessBanner()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Trustee Referral & Enrollment Assistance', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: GsColors.ink)),
                        const SizedBox(height: 4),
                        const Text(
                          'Submit your details to be referred directly to a licensed NPRA trustee. Godsway Sackey will connect you for verified setup and assistance.',
                          style: TextStyle(fontSize: 13, color: GsColors.muted, height: 1.4),
                        ),
                        const SizedBox(height: 16),

                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(labelText: 'Full Name *', hintText: 'e.g. Kwame Mensah', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Phone / WhatsApp *', hintText: '024 400 0000', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _workCtrl,
                          decoration: const InputDecoration(labelText: 'Preferred Trustee / Employer', hintText: 'e.g. Enterprise Trustees, Self-Employed Trader', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.send_rounded, size: 20),
                            label: const Text('Request Referral & Setup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            onPressed: _handleSubmit,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Center(
                          child: Text('Secure connection. Your details are handled confidentially for referral.', style: TextStyle(fontSize: 11, color: GsColors.muted)),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 24),

            // 3. NPRA Licensed Trustees Directory (Direct contacts removed for referral handling)
            const Text('NPRA Approved Pension Trustees', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: GsColors.ink)),
            const SizedBox(height: 4),
            const Text('Licensed by the National Pensions Regulatory Authority under Act 766.', style: TextStyle(fontSize: 13, color: GsColors.muted)),
            const SizedBox(height: 12),

            _buildTrusteeList(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessBanner() {
    return Column(
      children: [
        const CircleAvatar(
          radius: 30,
          backgroundColor: Color(0xFFD1FAE5),
          child: Icon(Icons.check_circle_rounded, size: 40, color: Color(0xFF059669)),
        ),
        const SizedBox(height: 14),
        const Text('Referral Request Received!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: GsColors.ink)),
        const SizedBox(height: 6),
        const Text(
          'Your referral inquiry has been recorded. Godsway Sackey will connect you directly with the licensed trustee to complete your registration.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: GsColors.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF047857),
            side: const BorderSide(color: Color(0xFF10B981)),
          ),
          onPressed: () {
            setState(() {
              _submitted = false;
              _nameCtrl.clear();
              _phoneCtrl.clear();
              _workCtrl.clear();
            });
          },
          child: const Text('Submit Another Inquiry'),
        ),
      ],
    );
  }

  Widget _buildTrusteeList() {
    // Note: Direct contact phone numbers removed per instruction so users request referral
    final trustees = [
      {'name': 'Enterprise Trustees', 'type': 'Corporate & Personal Master Trust'},
      {'name': 'Axis Pension Trust', 'type': 'Tier 2 & Tier 3 Master Trust'},
      {'name': 'Petra Trust', 'type': 'Susu & Corporate Pensions'},
      {'name': 'Stanbic IBTC Trustees', 'type': 'Institutional Funds'},
      {'name': 'Metropolitan Pensions', 'type': 'Personal Pension Schemes'},
      {'name': 'Databank Pension Services', 'type': 'Investment & Pension Schemes'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GsColors.line, width: 1.2),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: trustees.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final t = trustees[index];
          return ListTile(
            leading: const CircleAvatar(
              backgroundColor: GsColors.canvas,
              child: Icon(Icons.account_balance_outlined, color: Color(0xFF047857), size: 20),
            ),
            title: Text(t['name']!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            subtitle: Text(t['type']!, style: const TextStyle(fontSize: 12, color: GsColors.muted)),
            trailing: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF059669),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: () => _selectTrusteeForReferral(t['name']!),
              child: const Text('Refer Me'),
            ),
          );
        },
      ),
    );
  }
}
