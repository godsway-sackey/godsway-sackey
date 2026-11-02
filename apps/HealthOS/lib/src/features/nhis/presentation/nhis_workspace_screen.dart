import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../domain/claims.dart';
import 'nhis_claim_form_screen.dart';
import '../../../shared/utils/file_download_helper.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../../../shared/widgets/stat_badge.dart';

class NhisWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const NhisWorkspaceScreen({super.key, required this.onNavigate});

  @override
  State<NhisWorkspaceScreen> createState() => _NhisWorkspaceScreenState();
}

class _NhisWorkspaceScreenState extends State<NhisWorkspaceScreen> {
  List<NhisClaimDraft> _drafts = [];
  NhisClaimDraft? _activeClaim;
  bool _loading = true;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  Future<void> _loadDrafts({bool autoScan = true}) async {
    var list =
        await HealthCentreLocalStore.instance.nhisClaims.getClaimDrafts();
    if (list.isEmpty && autoScan) {
      final generated = await HealthCentreLocalStore.instance.nhisClaims
          .scanAndGenerateDraftsFromEncounters();
      if (generated > 0) {
        list =
            await HealthCentreLocalStore.instance.nhisClaims.getClaimDrafts();
      }
    }
    if (mounted) {
      setState(() {
        _drafts = list;
        _loading = false;
      });
    }
  }

  Future<void> _scanEncounters() async {
    setState(() => _isScanning = true);
    final count = await HealthCentreLocalStore.instance.nhisClaims
        .scanAndGenerateDraftsFromEncounters();
    final list =
        await HealthCentreLocalStore.instance.nhisClaims.getClaimDrafts();
    if (mounted) {
      setState(() {
        _drafts = list;
        _isScanning = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? 'Generated $count new claim draft(s) from eligible encounters.'
                : 'Scanned encounters: All eligible insured encounters are already drafted.',
          ),
          backgroundColor: const Color(0xFF059669),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_activeClaim != null) {
      return NhisClaimFormScreen(
        initialClaim: _activeClaim!,
        onNavigate: widget.onNavigate,
        onBack: () {
          setState(() => _activeClaim = null);
          _loadDrafts();
        },
      );
    }

    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: 'NHIS Draft Claims',
      activeWorkspace: HealthCentreWorkspace.nhis,
      onWorkspaceSelected: widget.onNavigate,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                const GuardBanner(
                  title: 'NHIS CLAIMS WORKSPACE',
                  message:
                      'Prepare, review, export and submit claim batches through your approved NHIA workflow. '
                      'Tariffs and G-DRG codes are calculated locally before submission.',
                  severity: GuardBannerSeverity.info,
                ),
                const SizedBox(height: GSSpacing.md),
                Wrap(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.sm,
                  children: [
                    FilledButton.icon(
                      key: const Key('btn_scan_claim_drafts'),
                      onPressed: _isScanning ? null : _scanEncounters,
                      icon: _isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.sync),
                      label: Text(
                        _isScanning ? 'Scanning...' : 'Scan / Generate Drafts',
                      ),
                    ),
                    ElevatedButton.icon(
                      key: const Key('btn_download_claims_csv'),
                      onPressed: _drafts.isEmpty
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final csv = await HealthCentreLocalStore
                                  .instance.nhisClaims
                                  .exportClaimLineListCsv();
                              final dateStr = DateTime.now()
                                  .toIso8601String()
                                  .substring(0, 10);
                              final fileName =
                                  'nhis_claims_linelist_$dateStr.csv';
                              await FileDownloadHelper.downloadFile(
                                filename: fileName,
                                content: csv,
                                mimeType: 'text/csv',
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Downloaded claims line-list ($fileName).',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.download),
                      label: const Text('Download Line-List (CSV)'),
                    ),
                    ElevatedButton.icon(
                      key: const Key('btn_export_claims_xml'),
                      onPressed: _drafts.isEmpty
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final xml = await HealthCentreLocalStore
                                  .instance.nhisClaims
                                  .exportClaimLineListXml(validatedOnly: true);
                              final dateStr = DateTime.now()
                                  .toIso8601String()
                                  .substring(0, 10);
                              final fileName =
                                  'nhis_electronic_claims_$dateStr.xml';
                              await FileDownloadHelper.downloadFile(
                                filename: fileName,
                                content: xml,
                                mimeType: 'application/xml',
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Exported validated claims to NHIA XML ($fileName).',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text('Export Validated (XML)'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('btn_copy_claims_csv'),
                      onPressed: _drafts.isEmpty
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final csv = await HealthCentreLocalStore
                                  .instance.nhisClaims
                                  .exportClaimLineListCsv();
                              await Clipboard.setData(ClipboardData(text: csv));
                              if (mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Claims line-list CSV copied to clipboard.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Copy CSV'),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),
                Text(
                  'GENERATED CLAIM DRAFTS (${_drafts.length}) — TAP TO OPEN FORM',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                if (_drafts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.lg),
                    decoration: BoxDecoration(
                      color: brand.cardSolid,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 40,
                          color: Color(0xFF9CA3AF),
                        ),
                        const SizedBox(height: GSSpacing.sm),
                        const Text(
                          'No NHIS claim drafts generated yet. Complete an OPD visit for an insured patient.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: GSSpacing.md),
                        FilledButton.icon(
                          key: const Key('btn_empty_scan_claims'),
                          onPressed: _isScanning ? null : _scanEncounters,
                          icon: const Icon(Icons.sync),
                          label: const Text('Scan & Generate Drafts from Encounters'),
                        ),
                      ],
                    ),
                  )
                else
                  ..._drafts.map((d) {
                    final isCccMissing = d.cccNumber == null ||
                        d.cccNumber!.trim().isEmpty ||
                        d.validationMessages.any(
                          (m) =>
                              m.toLowerCase().contains('claim check code') ||
                              m.toLowerCase().contains('ccc'),
                        );

                    return Card(
                      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        side: BorderSide(
                          color: isCccMissing
                              ? const Color(0xFFFCD34D)
                              : brand.border,
                        ),
                      ),
                      color: brand.cardSolid,
                      child: InkWell(
                        onTap: () {
                          setState(() => _activeClaim = d);
                        },
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        child: Padding(
                          padding: const EdgeInsets.all(GSSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        d.patientFullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: brand.background,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          d.id,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'GHS ${d.totalClaimGhs.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: brand.accent,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    'NHIS (HIN): ${d.nhisNumber}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: brand.muted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '•',
                                    style: TextStyle(color: brand.muted),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'CCC: ${d.cccNumber ?? "MISSING"}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isCccMissing
                                          ? const Color(0xFFB45309)
                                          : brand.muted,
                                      fontWeight: isCccMissing
                                          ? FontWeight.w700
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Diagnosis: ${d.primaryDiagnosisName} (${d.primaryDiagnosisCode}) • G-DRG: ${d.gdrgCandidate}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: brand.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      StatBadge.status(
                                        context,
                                        d.validationStatus,
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Open 3-Page Claim Form',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: brand.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_ios,
                                        size: 12,
                                        color: brand.primary,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
