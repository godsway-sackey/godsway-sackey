import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'direct_text_entry_page.dart';
import 'job_detail_page.dart';
import 'review_page.dart';

class CapturePage extends StatefulWidget {
  const CapturePage({super.key, required this.store});
  final ExtractStore store;

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  late String _selectedProfileId = widget.store.profiles.first.id;
  late SensitivityLevel _selectedSensitivity = widget.store.defaultSensitivity;
  final _picker = ImagePicker();

  void _onImagePicked(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();

      final job = widget.store.createJob(
        sourceLabel: source == ImageSource.camera ? 'Camera photo' : 'Imported image',
        imageBytes: bytes,
        mimeType: picked.mimeType ?? 'image/jpeg',
        profileId: _selectedProfileId,
        sensitivity: _selectedSensitivity,
      );

      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => JobDetailPage(store: widget.store, jobId: job.id),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  void _showDirectTextEntry() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DirectTextEntryPage(
          store: widget.store,
          selectedProfileId: _selectedProfileId,
          selectedSensitivity: _selectedSensitivity,
        ),
      ),
    );
  }

  void _loadSampleDocument(String title, String sampleText, String profileId, SensitivityLevel level) {
    final job = widget.store.createJob(
      sourceLabel: 'Sample: $title',
      profileId: profileId,
      sensitivity: level,
    );
    widget.store.applyTranscription(job.id, sampleText);

    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReviewPage(store: widget.store, jobId: job.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recentJobs = widget.store.jobs.take(4).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Capture Document'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Offline Status Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: GsColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GsColors.line),
                  boxShadow: const [
                    BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: GsColors.softTeal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.shield_outlined, color: GsColors.teal, size: 26),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offline OCR Ready · Local Only',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Stage 2 AI is OFF by default. Documents stay on this device.',
                            style: TextStyle(fontSize: 12, color: GsColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Capture options
              const GsSectionTitle('Capture Source'),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: _CaptureButton(
                      icon: Icons.camera_alt_outlined,
                      label: 'Take Photo',
                      onPressed: () => _onImagePicked(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CaptureButton(
                      icon: Icons.photo_library_outlined,
                      label: 'Choose Image',
                      onPressed: () => _onImagePicked(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_note, color: GsColors.teal),
                label: const Text(
                  'Type or Paste Document Text',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.teal),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  side: const BorderSide(color: GsColors.teal, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _showDirectTextEntry,
              ),

              const SizedBox(height: 20),

              // Template & Sensitivity Settings
              const GsSectionTitle('Capture Settings'),
              const SizedBox(height: 8),

              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedProfileId,
                      decoration: InputDecoration(
                        labelText: 'Extraction Template',
                        filled: true,
                        fillColor: GsColors.canvas,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: [
                        for (final p in widget.store.profiles)
                          DropdownMenuItem(value: p.id, child: Text(p.label)),
                      ],
                      onChanged: (id) {
                        if (id != null) setState(() => _selectedProfileId = id);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SensitivityLevel>(
                      initialValue: _selectedSensitivity,
                      decoration: InputDecoration(
                        labelText: 'Data Sensitivity',
                        filled: true,
                        fillColor: GsColors.canvas,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: [
                        for (final s in SensitivityLevel.values)
                          DropdownMenuItem(
                            value: s,
                            child: Row(
                              children: [
                                Text(s.label),
                                if (s == SensitivityLevel.medical)
                                  const Text(
                                    ' (Blocks Free AI)',
                                    style: TextStyle(fontSize: 12, color: GsColors.navActiveRed),
                                  ),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (lvl) {
                        if (lvl != null) setState(() => _selectedSensitivity = lvl);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Quick Test Samples
              const GsSectionTitle('Quick Test Samples'),
              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.table_chart_outlined, size: 16, color: GsColors.teal),
                    label: const Text('Sample Register'),
                    onPressed: () => _loadSampleDocument(
                      'Community Register',
                      'Entry ID | Name | Date | Amount (GHS)\n'
                          '001 | Ama Mensah | 12/10/2026 | 15.50\n'
                          '002 | Kofi Boateng | 13/10/2026 | 20.00\n'
                          '003 | Akosua Owusu | 14/10/2026 | ?',
                      'general-register',
                      SensitivityLevel.confidential,
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.medical_services_outlined, size: 16, color: GsColors.teal),
                    label: const Text('Doctor\'s Note'),
                    onPressed: () => _loadSampleDocument(
                      'Clinical Note',
                      'Patient seen today for persistent cough.\n'
                          'Lungs clear on auscultation.\n'
                          'Prescribed Amoxi[?] 500mg 3x daily for 7 days.\n\n'
                          'Follow up in 2 weeks if symptoms persist.',
                      'free-text-note',
                      SensitivityLevel.medical,
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.receipt_outlined, size: 16, color: GsColors.teal),
                    label: const Text('Sample Receipt'),
                    onPressed: () => _loadSampleDocument(
                      'Market Stall Receipt',
                      'Vendor: Makola Central Provisions\n'
                          'Receipt Date: 2026-10-15\n'
                          'Total: 78.50\n'
                          'Thank you for your patronage!',
                      'receipt-fields',
                      SensitivityLevel.standard,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Recent / Active Drafts
              if (recentJobs.isNotEmpty) ...[
                const GsSectionTitle('Recent Extractions'),
                const SizedBox(height: 8),
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: recentJobs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
                    itemBuilder: (context, i) {
                      final j = recentJobs[i];
                      return ListTile(
                        leading: const Icon(Icons.description_outlined, color: GsColors.teal),
                        title: Text(j.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text(
                          '${j.records.length} records · ${j.state.label} · ${j.sensitivity.label}',
                          style: const TextStyle(fontSize: 12, color: GsColors.muted),
                        ),
                        trailing: const Icon(Icons.chevron_right, color: GsColors.muted),
                        onTap: () {
                          if (j.records.isNotEmpty) {
                            Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => ReviewPage(store: widget.store, jobId: j.id),
                            ));
                          } else {
                            Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => JobDetailPage(store: widget.store, jobId: j.id),
                            ));
                          }
                        },
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 32),
              const GsFooter(),
            ],
          ),
        );
      },
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GsColors.surface,
      borderRadius: BorderRadius.circular(12),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: GsColors.line),
          ),
          child: Column(
            children: [
              Icon(icon, size: 36, color: GsColors.teal),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: GsColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
