import 'package:flutter/material.dart';
import '../../terminology/icd_dictionary.dart';
import 'healthos_icd_search_picker.dart';

/// Clinical Diagnosis status for NHIS claims and morbidity reporting.
enum DiagnosisEpisodeStatus {
  newCase('NEW', 'New Episode / Case'),
  oldCase('PREVIOUSLY_KNOWN', 'Old / Ongoing Condition');

  final String code;
  final String label;
  const DiagnosisEpisodeStatus(this.code, this.label);

  static DiagnosisEpisodeStatus fromCode(String? code) {
    if (code == 'NEW') return DiagnosisEpisodeStatus.newCase;
    return DiagnosisEpisodeStatus.oldCase;
  }
}

/// Additional diagnosis item model for UI presentation and editing.
class AdditionalDiagnosisItem {
  final String diagnosis;
  final String? icd10Code;
  final String? icd11Code;
  final DiagnosisEpisodeStatus status;

  const AdditionalDiagnosisItem({
    required this.diagnosis,
    this.icd10Code,
    this.icd11Code,
    this.status = DiagnosisEpisodeStatus.newCase,
  });

  AdditionalDiagnosisItem copyWith({
    String? diagnosis,
    String? icd10Code,
    String? icd11Code,
    DiagnosisEpisodeStatus? status,
  }) =>
      AdditionalDiagnosisItem(
        diagnosis: diagnosis ?? this.diagnosis,
        icd10Code: icd10Code ?? this.icd10Code,
        icd11Code: icd11Code ?? this.icd11Code,
        status: status ?? this.status,
      );
}

/// Definitive diagnosis section following laboratory tests / clinical workup.
///
/// Features:
/// 1. Single principal diagnosis with full ICD-10/11 search and [New / Old] status toggle.
/// 2. Multi-item additional diagnoses list with ICD-10/11 search, [New / Old] status toggles, and deletion.
class HealthOsDefinitiveDiagnosisSection extends StatelessWidget {
  final IcdCodeEntry? principalDiagnosis;
  final ValueChanged<IcdCodeEntry> onPrincipalDiagnosisSelected;
  final String? principalCustom;
  final ValueChanged<String>? onPrincipalCustomSelected;
  final DiagnosisEpisodeStatus principalStatus;
  final ValueChanged<DiagnosisEpisodeStatus> onPrincipalStatusChanged;

  final List<AdditionalDiagnosisItem> additionalDiagnoses;
  final ValueChanged<List<AdditionalDiagnosisItem>> onAdditionalDiagnosesChanged;

  const HealthOsDefinitiveDiagnosisSection({
    super.key,
    required this.principalDiagnosis,
    required this.onPrincipalDiagnosisSelected,
    this.principalCustom,
    this.onPrincipalCustomSelected,
    required this.principalStatus,
    required this.onPrincipalStatusChanged,
    required this.additionalDiagnoses,
    required this.onAdditionalDiagnosesChanged,
  });

  Future<void> _openAddAdditionalDiagnosisSheet(BuildContext context) async {
    final result = await HealthOsIcdSearchPicker.showSearchSheet(context);

    // If result was selected via the search sheet
    if (result != null && context.mounted) {
      if (result is IcdCodeEntry) {
        final updated = List<AdditionalDiagnosisItem>.from(additionalDiagnoses)
          ..add(
            AdditionalDiagnosisItem(
              diagnosis: result.label,
              icd10Code: result.icd10,
              icd11Code: result.icd11,
              status: DiagnosisEpisodeStatus.newCase,
            ),
          );
        onAdditionalDiagnosesChanged(updated);
      } else if (result is String && result.trim().isNotEmpty) {
        final updated = List<AdditionalDiagnosisItem>.from(additionalDiagnoses)
          ..add(
            AdditionalDiagnosisItem(
              diagnosis: result.trim(),
              status: DiagnosisEpisodeStatus.newCase,
            ),
          );
        onAdditionalDiagnosesChanged(updated);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Principal Diagnosis Picker
        HealthOsIcdSearchPicker(
          selected: principalDiagnosis,
          onSelected: onPrincipalDiagnosisSelected,
          customValue: principalCustom,
          onCustomSelected: onPrincipalCustomSelected,
          label: 'Principal Diagnosis *',
          helperText: 'Select conclusion after clinical examination and investigation results.',
        ),
        const SizedBox(height: 8),
        // Principal Diagnosis New vs Old Status
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.verified_user_outlined, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Principal Episode Status (Claims):',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const Text('New Case', style: TextStyle(fontSize: 11)),
                    selected: principalStatus == DiagnosisEpisodeStatus.newCase,
                    onSelected: (val) {
                      if (val) onPrincipalStatusChanged(DiagnosisEpisodeStatus.newCase);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Old / Ongoing', style: TextStyle(fontSize: 11)),
                    selected: principalStatus == DiagnosisEpisodeStatus.oldCase,
                    onSelected: (val) {
                      if (val) onPrincipalStatusChanged(DiagnosisEpisodeStatus.oldCase);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Additional Diagnoses Header & Button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Additional Diagnoses',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    'Secondary co-morbidities & complications',
                    style: TextStyle(fontSize: 11, color: theme.hintColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Diagnosis', style: TextStyle(fontSize: 12)),
              onPressed: () => _openAddAdditionalDiagnosisSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (additionalDiagnoses.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                'No additional diagnoses recorded. Tap "Add Diagnosis" to search and add more conditions.',
                style: TextStyle(fontSize: 12, color: theme.hintColor),
              ),
            ),
          )
        else
          Column(
            children: additionalDiagnoses.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            '${idx + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.diagnosis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              if (item.icd10Code != null)
                                Text(
                                  'ICD-10: ${item.icd10Code}${item.icd11Code != null ? "  |  ICD-11: ${item.icd11Code}" : ""}',
                                  style: TextStyle(fontSize: 11, color: theme.colorScheme.primary),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            final updated = List<AdditionalDiagnosisItem>.from(additionalDiagnoses)
                              ..removeAt(idx);
                            onAdditionalDiagnosesChanged(updated);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text('Case status: ', style: TextStyle(fontSize: 11)),
                        ChoiceChip(
                          label: const Text('New Case', style: TextStyle(fontSize: 10)),
                          selected: item.status == DiagnosisEpisodeStatus.newCase,
                          onSelected: (val) {
                            if (val) {
                              final updated = List<AdditionalDiagnosisItem>.from(additionalDiagnoses);
                              updated[idx] = item.copyWith(status: DiagnosisEpisodeStatus.newCase);
                              onAdditionalDiagnosesChanged(updated);
                            }
                          },
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: const Text('Old Condition', style: TextStyle(fontSize: 10)),
                          selected: item.status == DiagnosisEpisodeStatus.oldCase,
                          onSelected: (val) {
                            if (val) {
                              final updated = List<AdditionalDiagnosisItem>.from(additionalDiagnoses);
                              updated[idx] = item.copyWith(status: DiagnosisEpisodeStatus.oldCase);
                              onAdditionalDiagnosesChanged(updated);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}
