import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/domain/facility.dart';
import '../../child_health/domain/child_health.dart';
import '../../maternal/domain/maternal.dart';
import '../../opd/domain/encounter.dart';
import '../domain/patient.dart';

/// Professional multi-page longitudinal A4 patient folder generator.
///
/// Produces Ministry of Health / HeFRA / GHS / CHAG aligned medical record dossiers:
/// - Page 1: Official Folder Cover with authority styling, identifiers, emergency block & QR.
/// - Page 2: Comprehensive biographical & demographic profile.
/// - Page 3+: Chronological clinical encounters with vitals, assessments, diagnoses, prescriptions.
/// - Specialized programme sections (ANC & Child Health/EPI) when records exist.
/// - Final: Provenance statement, SHA-256 integrity seal & Data Protection Act notice.
abstract final class PatientFolderPdfGenerator {
  /// Generates the complete binary PDF bytes using `package:pdf`.
  static Future<Uint8List> generatePdfBytes({
    required Patient patient,
    required Facility facility,
    required List<Encounter> encounters,
    List<AncVisit>? ancVisits,
    List<VaccineDose>? vaccines,
    List<ChildHealthRecord>? cwcRecords,
    String? generatedBy,
  }) async {
    final onboarded = OnboardingService.instance.facility;
    final ownership = (facility.ownership.isNotEmpty &&
            facility.ownership != 'Government')
        ? facility.ownership
        : (onboarded?.ownership ?? facility.ownership);
    final ownershipUpper = ownership.toUpperCase();

    final String agencyHeader;
    final String custodyLine;
    if (ownershipUpper.contains('CHAG') || ownershipUpper.contains('FAITH')) {
      agencyHeader =
          'MINISTRY OF HEALTH | CHRISTIAN HEALTH ASSOCIATION OF GHANA (CHAG)';
      custodyLine =
          'CONFIDENTIAL MEDICAL RECORD | CUSTODY OF ${facility.name.toUpperCase()} (CHAG / MoH, GHANA)';
    } else if (ownershipUpper.contains('PRIVATE') ||
        ownershipUpper.contains('QUASI') ||
        ownershipUpper.contains('OTHER')) {
      agencyHeader = 'MINISTRY OF HEALTH | HeFRA REGULATED HEALTH FACILITY';
      custodyLine =
          'CONFIDENTIAL MEDICAL RECORD | CUSTODY OF ${facility.name.toUpperCase()} (MoH / HeFRA, GHANA)';
    } else {
      agencyHeader = 'MINISTRY OF HEALTH | GHANA HEALTH SERVICE';
      custodyLine =
          'CONFIDENTIAL MEDICAL RECORD | PROPERTY OF GHANA HEALTH SERVICE (${facility.name.toUpperCase()})';
    }

    final rawRegion = facility.region.trim().isNotEmpty
        ? facility.region.trim()
        : (onboarded?.region.trim() ?? '');
    final formattedRegion = rawRegion.isEmpty
        ? ''
        : (rawRegion.toUpperCase().endsWith('REGION')
            ? rawRegion.toUpperCase()
            : '${rawRegion.toUpperCase()} REGION');
    final country = (facility.country.trim().isNotEmpty
            ? facility.country.trim()
            : 'GHANA')
        .toUpperCase();
    final locationParts = <String>[
      facility.name.toUpperCase(),
      if (facility.district.trim().isNotEmpty)
        facility.district.trim().toUpperCase(),
      if (formattedRegion.isNotEmpty) formattedRegion,
      country,
    ];
    final facilityMetadataLine = locationParts.join(' | ');

    final pdf = pw.Document(
      title: 'Patient Folder - ${patient.fullName} (${patient.folderNumber})',
      author: '${facility.name} | HealthOS EMR',
    );

    final sortedEncounters = List<Encounter>.from(encounters)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    final generationTime = DateTime.now();
    final integrityString = '${patient.id}:${patient.folderNumber}:${encounters.length}:${generationTime.toIso8601String()}';
    final integrityHash = sha256.convert(utf8.encode(integrityString)).toString();

    // ---------------- PAGE 1: COVER PAGE ----------------
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Ministry / Authority Header
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 12),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.black, width: 2),
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      agencyHeader,
                      style: const pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'PATIENT FOLDER',
                      style: const pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      facilityMetadataLine,
                      style: const pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'HeFRA Licence: ${facility.hefraLicenceNumber} | Tier: ${facility.facilityType.replaceAll("_", " ")} | Ownership: $ownership',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 24),

              // Prominent Patient Identifier Box
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 2),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'PATIENT FOLDER NUMBER',
                              style: const pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              patient.folderNumber,
                              style: const pw.TextStyle(
                                fontSize: 26,
                                fontWeight: pw.FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            border: pw.Border.all(color: PdfColors.black, width: 1),
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                          child: pw.Column(
                            children: [
                              pw.Text('REG YEAR', style: const pw.TextStyle(fontSize: 8)),
                              pw.Text(
                                '${patient.folderYear ?? patient.createdAt.year}',
                                style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    pw.Divider(thickness: 1, color: PdfColors.grey400),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      patient.fullName.toUpperCase(),
                      style: const pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      children: [
                        pw.Text('DOB: ${patient.dateOfBirth} (${patient.formattedAge})', style: const pw.TextStyle(fontSize: 11)),
                        pw.SizedBox(width: 16),
                        pw.Text('Sex: ${patient.sex}', style: const pw.TextStyle(fontSize: 11)),
                        pw.SizedBox(width: 16),
                        pw.Text('Locality: ${patient.community ?? "N/A"}', style: const pw.TextStyle(fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Identifiers Matrix
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey500),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('NATIONAL & SYSTEM IDENTIFIERS', style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            'NHIS (HIN): ${patient.nhisNumber != null && patient.nhisNumber!.trim().isNotEmpty ? patient.nhisNumber : "NON-INSURED / IGF"}',
                            style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            'Ghana Card PIN: ${patient.ghanaCard ?? "NOT PRESENTED"}',
                            style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            'Registration Date: ${patient.createdAt.toIso8601String().substring(0, 10)}',
                            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            'Sponsor Status: ${patient.sponsorType}',
                            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Emergency & Medical Alert Block
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.black, width: 1.5),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('CRITICAL EMERGENCY & CLINICAL ALERTS', style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
                    pw.SizedBox(height: 8),
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            'Blood Group: ${patient.bloodGroup ?? "UNKNOWN"}',
                            style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            'Known Allergies: ${patient.allergies ?? "None recorded"}',
                            style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Emergency Contact: ${patient.nextOfKinName ?? "N/A"} (${patient.nextOfKinRelationship ?? "NOK"}) | Phone: ${patient.nextOfKinPhone ?? "N/A"}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // Folder Provenance & Barcode representation
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          custodyLine,
                          style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Authorized clinical access only. Unlawful disclosure prohibited under Data Protection Act (Act 843) & HeFRA regulations.',
                          style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                        ),
                      ],
                    ),
                    pw.Text(
                      'RECORD INTEGRITY SEAL\n${integrityHash.substring(0, 16).toUpperCase()}',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(fontSize: 8, font: pw.Font.courier()),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    // ---------------- PAGE 2: BIOGRAPHICAL & DEMOGRAPHIC PROFILE ----------------
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeader(patient, facility, 'PAGE 2 OF ${2 + (sortedEncounters.length / 2).ceil() + (ancVisits?.isNotEmpty == true ? 1 : 0)}'),
              pw.SizedBox(height: 14),

              pw.Text('PATIENT BIOGRAPHICAL & DEMOGRAPHIC PROFILE', style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),

              _buildTableSection([
                ['Full Legal Name', patient.fullName],
                ['Folder Number', '${patient.folderNumber} (Serial #${patient.folderSerial ?? "1"})'],
                ['Date of Birth', '${patient.dateOfBirth} (${patient.formattedAge} certified)'],
                ['Biological Sex', patient.sex],
                ['Marital Status', patient.maritalStatus],
                ['Blood Group (ABO / RhD)', patient.bloodGroup ?? 'Not yet tested / Unknown'],
                ['Primary Phone', patient.phone ?? 'None registered'],
                ['Residential Locality', patient.community ?? 'Default Community'],
                ['Occupation (ISCO-08)', '${patient.occupation} ${patient.occupationCode != null ? "(${patient.occupationCode})" : ""}'],
                ['Educational Attainment', '${patient.education} (${patient.educationStatus})'],
                ['National Health Insurance (NHIS)', patient.nhisNumber ?? 'Non-insured (IGF fee schedule)'],
                ['Ghana National ID (Card PIN)', patient.ghanaCard ?? 'Pending verification'],
              ]),

              pw.SizedBox(height: 16),
              pw.Text('FAMILY & EMERGENCY CONTACT REGISTRATION', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),

              _buildTableSection([
                ['Next of Kin Full Name', patient.nextOfKinName ?? 'Not specified'],
                ['Relationship to Patient', patient.nextOfKinRelationship ?? 'Not specified'],
                ['Next of Kin Contact Phone', patient.nextOfKinPhone ?? 'Not specified'],
                ['Linked Patient Folder ID', patient.nextOfKinPatientId ?? 'None linked'],
              ]),

              pw.SizedBox(height: 16),
              pw.Text('IDENTITY VERIFICATION & AUDIT PROVENANCE', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),

              _buildTableSection([
                ['Registration Officer / CHO', patient.createdBy],
                ['Registration Timestamp', patient.createdAt.toIso8601String().substring(0, 19).replaceAll('T', ' ')],
                ['Identity Verification Status', patient.provenance.verificationStatus.name.toUpperCase()],
                ['Identity Intake Source', patient.provenance.source.name.toUpperCase()],
                ['National Health Insurance Status', patient.sponsorType == 'NHIS' ? 'ACTIVE NHIS ENROLLEE' : 'IGF / OUT-OF-POCKET'],
                ['External Facility Referral Patient', patient.isExternalFacilityPatient ? "YES (${patient.externalFacilityName ?? 'Referral'})" : "NO (Resident Patient)"],
              ]),

              pw.Spacer(),
              _buildFooter(patient, facility, integrityHash),
            ],
          );
        },
      ),
    );

    // ---------------- PAGE 3+: CHRONOLOGICAL CLINICAL ENCOUNTERS ----------------
    if (sortedEncounters.isEmpty) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildHeader(patient, facility, 'CLINICAL ENCOUNTER HISTORY'),
                pw.SizedBox(height: 40),
                pw.Center(
                  child: pw.Text(
                    'No clinical encounters recorded yet for this patient.',
                    style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700, fontStyle: pw.FontStyle.italic),
                  ),
                ),
                pw.Spacer(),
                _buildFooter(patient, facility, integrityHash),
              ],
            );
          },
        ),
      );
    } else {
      // Group encounters 2 per page for clear readability without cramped typography
      const encountersPerPage = 2;
      for (int i = 0; i < sortedEncounters.length; i += encountersPerPage) {
        final batch = sortedEncounters.skip(i).take(encountersPerPage).toList();
        final pageNum = 3 + (i / encountersPerPage).floor();

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(36),
            build: (context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(patient, facility, 'CLINICAL ENCOUNTER HISTORY (PAGE $pageNum)'),
                  pw.SizedBox(height: 12),
                  ...batch.map((enc) => _buildEncounterCard(enc, facility)),
                  pw.Spacer(),
                  _buildFooter(patient, facility, integrityHash),
                ],
              );
            },
          ),
        );
      }
    }

    // ---------------- SPECIALIZED PROGRAMME PAGE: ANC & MATERNAL (IF APPLICABLE) ----------------
    if (ancVisits != null && ancVisits.isNotEmpty) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildHeader(patient, facility, 'MATERNAL HEALTH & ANTENATAL CARE (ANC) LEDGER'),
                pw.SizedBox(height: 14),
                pw.Text('ANTENATAL CARE ATTENDANCES (${ancVisits.length} VISITS RECORDED)', style: const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),

                pw.TableHelper.fromTextArray(
                  border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                  headerStyle: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  cellPadding: const pw.EdgeInsets.all(4),
                  headers: ['Visit #', 'Date', 'Gest. Age', 'Weight (kg)', 'BP (mmHg)', 'Fundal Ht', 'FHR', 'Oedema', 'TT / IPTp', 'Attendant'],
                  data: ancVisits.map((a) => [
                    '#${a.visitNumber}',
                    a.visitDate.toIso8601String().substring(0, 10),
                    '${a.gestationalAgeWeeks} wks',
                    '${a.weightKg ?? "-"}',
                    '${a.systolic ?? "-"}/${a.diastolic ?? "-"}',
                    '${a.fundalHeightCm ?? "-"} cm',
                    '${a.fetalHeartRateBpm ?? "-"} bpm',
                    a.oedema ?? 'Nil',
                    '${a.tetanusDose ?? "-"}${a.iptpDose != null ? " / IPTp ${a.iptpDose}" : ""}',
                    a.workerId,
                  ]).toList(),
                ),

                pw.Spacer(),
                _buildFooter(patient, facility, integrityHash),
              ],
            );
          },
        ),
      );
    }

    // ---------------- SPECIALIZED PROGRAMME PAGE: EPI & CHILD HEALTH (IF APPLICABLE) ----------------
    if ((vaccines != null && vaccines.isNotEmpty) || (cwcRecords != null && cwcRecords.isNotEmpty)) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildHeader(patient, facility, 'CHILD HEALTH & EPI IMMUNIZATION RECORD'),
                pw.SizedBox(height: 14),

                if (vaccines != null && vaccines.isNotEmpty) ...[
                  pw.Text('VACCINES & IMMUNIZATIONS ADMINISTERED (${vaccines.length} DOSES)', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 6),
                  pw.TableHelper.fromTextArray(
                    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                    headerStyle: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    cellStyle: const pw.TextStyle(fontSize: 8),
                    cellPadding: const pw.EdgeInsets.all(4),
                    headers: ['Antigen / Vaccine', 'Dose #', 'Date Given', 'Batch Number', 'Administering Worker'],
                    data: vaccines.map((v) => [
                      v.vaccineCode,
                      'Dose ${v.doseNumber}',
                      v.givenDate,
                      v.batchNumber,
                      v.workerId,
                    ]).toList(),
                  ),
                  pw.SizedBox(height: 16),
                ],

                if (cwcRecords != null && cwcRecords.isNotEmpty) ...[
                  pw.Text('GROWTH MONITORING & NUTRITION ENTRIES', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 6),
                  pw.TableHelper.fromTextArray(
                    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                    headerStyle: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    cellStyle: const pw.TextStyle(fontSize: 8),
                    cellPadding: const pw.EdgeInsets.all(4),
                    headers: ['Visit Date', 'Weight (kg)', 'Height (cm)', 'MUAC (cm)', 'Growth Status / Z-Score', 'Notes'],
                    data: cwcRecords.map((c) => [
                      c.visitDate.toIso8601String().substring(0, 10),
                      '${c.weightKg}',
                      '${c.heightCm ?? "-"}',
                      '${c.muacCm ?? "-"}',
                      c.growthZScore != null ? '${c.growthStatus} (z: ${c.growthZScore!.toStringAsFixed(1)})' : c.growthStatus,
                      c.developmentalNotes ?? '-',
                    ]).toList(),
                  ),
                ],

                pw.Spacer(),
                _buildFooter(patient, facility, integrityHash),
              ],
            );
          },
        ),
      );
    }

    // ---------------- FINAL PAGE: DOCUMENT PROVENANCE & LEGAL CUSTODY ----------------
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) {
          final firstVisit = sortedEncounters.isNotEmpty ? sortedEncounters.last.startedAt : patient.createdAt;
          final lastVisit = sortedEncounters.isNotEmpty ? sortedEncounters.first.startedAt : patient.createdAt;

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeader(patient, facility, 'CERTIFICATION & RECORD CUSTODY DECLARATION'),
              pw.SizedBox(height: 20),

              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1.5),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('FACILITY CUSTODIAN LEGAL ATTESTATION', style: const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'I hereby certify that this document constitutes the authentic, certified longitudinal medical folder for ${patient.fullName} (Folder No: ${patient.folderNumber}), extracted from the accredited HealthOS electronic medical record repository of ${facility.name}.',
                      style: const pw.TextStyle(fontSize: 10, height: 1.4),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'All entries herein reflect bona fide clinical observations, point-of-care diagnostics, prescriptions, and statutory Ghana Health Service primary care attendances recorded by licensed health personnel.',
                      style: const pw.TextStyle(fontSize: 10, height: 1.4),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 18),
              pw.Text('LONGITUDINAL CLINICAL RECORD SUMMARY', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),

              _buildTableSection([
                ['Initial Registration Date', patient.createdAt.toIso8601String().substring(0, 10)],
                ['First Clinical Encounter', firstVisit.toIso8601String().substring(0, 10)],
                ['Most Recent Clinical Encounter', lastVisit.toIso8601String().substring(0, 10)],
                ['Total Outpatient (OPD) Visits', '${encounters.length}'],
                ['Antenatal Care (ANC) Attendances', '${ancVisits?.length ?? 0}'],
                ['Child Immunizations Administered', '${vaccines?.length ?? 0}'],
                ['Responsible Health Facility', '${facility.name} (${facility.facilityType.replaceAll("_", " ")})'],
                ['HeFRA Regulatory Facility Code', facility.hefraLicenceNumber],
                ['NHIA Provider Accreditation Code', facility.nhiaProviderCode],
              ]),

              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('GENERATED BY / CLINICIAN IN-CHARGE:', style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 4),
                      pw.Text(generatedBy ?? 'Medical Records Officer / CHO', style: const pw.TextStyle(fontSize: 10)),
                      pw.SizedBox(height: 2),
                      pw.Text('Date: ${generationTime.toIso8601String().substring(0, 10)}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('OFFICIAL FACILITY STAMP / SIGNATURE:', style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 28),
                      pw.Container(
                        width: 180,
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(top: pw.BorderSide(color: PdfColors.black, width: 1)),
                        ),
                        child: pw.Center(
                          child: pw.Text('Authorized Signature & Stamp', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              pw.Spacer(),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey400),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DATA PROTECTION & LEGAL CONFIDENTIALITY STATEMENT (ACT 843):',
                      style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'This health record contains personal health information (PHI) protected under the Data Protection Act of Ghana, 2012 (Act 843), Health Institutions and Facilities Act, 2011 (Act 829 / HeFRA), and Ministry of Health ethics guidelines. Unauthorized copying, distribution, or alteration is strictly prohibited.',
                      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),
              _buildFooter(patient, facility, integrityHash),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // ---------------- HELPER WIDGETS ----------------

  static pw.Widget _buildHeader(Patient patient, Facility facility, String sectionTitle) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                facility.name.toUpperCase(),
                style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                '${patient.fullName} | FOLDER: ${patient.folderNumber} | DOB: ${patient.dateOfBirth}',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800),
              ),
            ],
          ),
          pw.Text(
            sectionTitle,
            style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(Patient patient, Facility facility, String hash) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'HealthOS EMR | Official Patient Folder (${facility.name}) | Folder: ${patient.folderNumber}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
          ),
          pw.Text(
            'SHA-256: ${hash.substring(0, 16)}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildTableSection(List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      children: rows.map((r) {
        return pw.TableRow(
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(5),
              color: PdfColors.grey100,
              width: 170,
              child: pw.Text(
                r[0],
                style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Container(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Text(
                r[1],
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  static pw.Widget _buildEncounterCard(Encounter enc, Facility facility) {
    final v = enc.observations;
    final vitalsTokens = <String>[];
    if (v.systolic != null && v.diastolic != null) vitalsTokens.add('BP: ${v.systolic}/${v.diastolic} mmHg');
    if (v.pulseBpm != null) vitalsTokens.add('Pulse: ${v.pulseBpm} bpm');
    if (v.temperatureC != null) vitalsTokens.add('Temp: ${v.temperatureC}°C');
    if (v.respiratoryRate != null) vitalsTokens.add('RR: ${v.respiratoryRate} cpm');
    if (v.spo2 != null) vitalsTokens.add('SpO2: ${v.spo2}%');
    if (v.weightKg != null) vitalsTokens.add('Weight: ${v.weightKg} kg');
    if (v.heightCm != null) vitalsTokens.add('Height: ${v.heightCm} cm');

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.black, width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'VISIT: ${enc.startedAt.toIso8601String().substring(0, 16).replaceAll("T", " ")} | ${enc.caseClassification}',
                style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Provider: ${enc.workerId}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Divider(thickness: 0.5, color: PdfColors.grey300),
          pw.SizedBox(height: 4),

          // Vitals Row
          if (vitalsTokens.isNotEmpty) ...[
            pw.Text(
              'Triage Vitals: ${vitalsTokens.join("  |  ")}',
              style: const pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
            ),
            pw.SizedBox(height: 4),
          ],

          // Chief complaint
          pw.RichText(
            text: pw.TextSpan(
              style: const pw.TextStyle(fontSize: 9),
              children: [
                const pw.TextSpan(text: 'Chief Complaint: ', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: enc.chiefComplaint),
              ],
            ),
          ),
          pw.SizedBox(height: 2),

          // Assessment & Diagnoses
          pw.RichText(
            text: pw.TextSpan(
              style: const pw.TextStyle(fontSize: 9),
              children: [
                const pw.TextSpan(text: 'Diagnosis: ', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: '${enc.diagnosis} (ICD-10: ${enc.icd10Code ?? "N/A"})'),
                if (enc.assessment.isNotEmpty && enc.assessment != enc.diagnosis)
                  pw.TextSpan(text: ' | Assessment: ${enc.assessment}'),
              ],
            ),
          ),
          pw.SizedBox(height: 2),

          // Point of care & screening
          if (enc.pointOfCare.malariaRdt != 'NOT_DONE' || enc.pointOfCare.urineProtein != 'NOT_DONE') ...[
            pw.Text(
              'Point-of-Care Tests: Malaria RDT: ${enc.pointOfCare.malariaRdt} | Urine Protein: ${enc.pointOfCare.urineProtein}',
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800),
            ),
            pw.SizedBox(height: 2),
          ],

          // Prescribed Medicines
          if (enc.prescribedMedicines.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text('Prescribed Medications & Dispensing:', style: const pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
            ...enc.prescribedMedicines.map(
              (m) => pw.Padding(
                padding: const pw.EdgeInsets.only(left: 8, top: 1),
                child: pw.Text(
                  '- ${m.medicineName} - ${m.dosage} (Qty: ${m.quantity}) [${m.isDispensed ? "Dispensed on-site" : "Prescribed"}]',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ),
          ],

          // Outcome & Referral
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Outcome: ${enc.outcome}${enc.referralDestination != null ? " -> Referred to: ${enc.referralDestination}" : ""}',
                style: const pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
              ),
              if (enc.nhisCcc != null && enc.nhisCcc!.isNotEmpty)
                pw.Text(
                  'NHIS CCC: ${enc.nhisCcc}',
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

