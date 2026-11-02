import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../domain/claims.dart';
import 'nhis_claim_qr.dart';

/// Formats the official NHIA Claim Form as an authentic, high-fidelity A4 printable HTML document.
///
/// Designed to exactly replicate the 3-section scanned physical layout:
/// - Page 1 / Section 1: Header, Facility & Provider ID, Client Information, Gender, Member No.
/// - Page 2 / Section 2: Services Provided, Attendance, CCC (10 boxes), Outcome, Visit Dates, Specialty.
/// - Page 3 / Section 3: Diagnoses (1), Medicines (2), Client Claim Summary, Clinician Name & Signature.
abstract final class NhisClaimPrintLayout {
  /// Generates the complete, self-contained HTML document.
  static String generateA4Html(NhisClaimDraft claim) {
    final qrPayload = NhisClaimQrPayload.buildPayload(claim);
    final qrSvg = NhisQrEncoder.toSvg(qrPayload, size: 74);

    // Extract names
    final fullName = claim.patientFullName.trim();
    final nameTokens = fullName.split(RegExp(r'\s+'));
    final surname = nameTokens.length > 1 ? nameTokens.last.toUpperCase() : fullName.toUpperCase();
    final otherNames = nameTokens.length > 1
        ? nameTokens.sublist(0, nameTokens.length - 1).join(' ').toUpperCase()
        : '';

    // Date formatting
    final allVisits = claim.allVisitDates;
    final v1 = allVisits.isNotEmpty ? allVisits[0] : claim.visitDate;
    final v2 = allVisits.length > 1 ? allVisits[1] : null;
    final v3 = allVisits.length > 2 ? allVisits[2] : null;
    final v4 = allVisits.length > 3 ? allVisits[3] : null;

    final visitDay = v1.day.toString().padLeft(2, '0');
    final visitMonth = v1.month.toString().padLeft(2, '0');
    final visitYear = v1.year.toString();

    final v2Day = v2 != null ? v2.day.toString().padLeft(2, '0') : '';
    final v2Month = v2 != null ? v2.month.toString().padLeft(2, '0') : '';
    final v2Year = v2 != null ? v2.year.toString() : '';

    final v3Day = v3 != null ? v3.day.toString().padLeft(2, '0') : '';
    final v3Month = v3 != null ? v3.month.toString().padLeft(2, '0') : '';
    final v3Year = v3 != null ? v3.year.toString() : '';

    final v4Day = v4 != null ? v4.day.toString().padLeft(2, '0') : '';
    final v4Month = v4 != null ? v4.month.toString().padLeft(2, '0') : '';
    final v4Year = v4 != null ? v4.year.toString() : '';

    final spellDays = allVisits.length > 1
        ? (allVisits.last.difference(allVisits.first).inDays.abs() + 1).toString()
        : '1';

    // Claim month
    final claimMonthRaw = claim.claimMonth ?? '$visitYear-$visitMonth';
    final claimMonthParts = claimMonthRaw.contains('-') ? claimMonthRaw.split('-') : [visitYear, visitMonth];
    final claimMm = claimMonthParts.length > 1 ? claimMonthParts[1].padLeft(2, '0') : visitMonth;
    final claimYyyy = claimMonthParts[0];

    // DOB & Age
    String dobDd = '  ';
    String dobMm = '  ';
    String dobYyyy = '    ';
    int calculatedAge = 0;
    if (claim.dateOfBirth != null && claim.dateOfBirth!.isNotEmpty) {
      final parsedDob = DateTime.tryParse(claim.dateOfBirth!);
      if (parsedDob != null) {
        dobDd = parsedDob.day.toString().padLeft(2, '0');
        dobMm = parsedDob.month.toString().padLeft(2, '0');
        dobYyyy = parsedDob.year.toString();
        calculatedAge = v1.year - parsedDob.year;
        if (v1.month < parsedDob.month ||
            (v1.month == parsedDob.month && v1.day < parsedDob.day)) {
          calculatedAge--;
        }
      }
    }
    final ageStr = (calculatedAge > 0 ? calculatedAge : 25).toString().padLeft(2, '0');

    // Gender
    final isMale = (claim.gender ?? '').toLowerCase().contains('male') &&
        !(claim.gender ?? '').toLowerCase().contains('female');
    final isFemale = (claim.gender ?? '').toLowerCase().contains('female');

    // CCC (10 digits)
    final rawCcc = (claim.cccNumber ?? '').trim();
    final hasCcc = rawCcc.isNotEmpty;
    final ccc = rawCcc.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').padRight(10, ' ');

    // Facility details & resolution
    final resolvedFacilityName = (claim.facilityName != null &&
            claim.facilityName!.trim().isNotEmpty &&
            claim.facilityName != 'AWISA HEALTH CENTRE' &&
            claim.facilityName != 'Nkwanta Health Centre')
        ? claim.facilityName!.trim()
        : (OnboardingService.instance.facility?.name.trim().isNotEmpty == true
            ? OnboardingService.instance.facility!.name.trim()
            : (HealthCentreLocalStore.instance.currentFacility?.name.trim().isNotEmpty == true
                ? HealthCentreLocalStore.instance.currentFacility!.name.trim()
                : (claim.facilityName?.trim().isNotEmpty == true
                    ? claim.facilityName!.trim()
                    : 'HEALTH CENTRE')));

    final resolvedFacilityCode = (claim.facilityCode != null &&
            claim.facilityCode!.trim().isNotEmpty &&
            claim.facilityCode != '03-04-07139')
        ? claim.facilityCode!.trim()
        : (OnboardingService.instance.nhisConfig.hiCode.trim().isNotEmpty
            ? OnboardingService.instance.nhisConfig.hiCode.trim()
            : (HealthCentreLocalStore.instance.currentFacility?.nhiaProviderCode.trim().isNotEmpty == true
                ? HealthCentreLocalStore.instance.currentFacility!.nhiaProviderCode.trim()
                : (claim.facilityCode ?? '03-04-07139')));

    // HI Code formatted (e.g. 03 - 04 - 07139)
    final hiRaw = resolvedFacilityCode.replaceAll('-', '');
    final hiPart1 = hiRaw.length >= 2 ? hiRaw.substring(0, 2) : '03';
    final hiPart2 = hiRaw.length >= 4 ? hiRaw.substring(2, 4) : '04';
    final hiPart3 = hiRaw.length > 4 ? hiRaw.substring(4) : '07139';

    // Scheme Code (4 digits)
    final schemeCode = (claim.schemeCode ?? '1101').padRight(4, ' ');

    // Member No & Folder No
    final memberNo = claim.nhisNumber.replaceAll(RegExp(r'[^0-9]'), '').padRight(8, ' ');
    final folderNo = (claim.folderNumber ?? '13/26').padRight(8, ' ');

    // Categorized items
    final serviceItems = claim.items.where((i) => i.category == 'SERVICE').toList();
    final medItems = claim.items.where((i) => i.category == 'MEDICINE').toList();
    final invItems = claim.items.where((i) => i.category == 'INVESTIGATION').toList();

    final opdTotal = serviceItems.fold(0.0, (sum, i) => sum + i.totalAmountGhs);
    final medTotal = medItems.fold(0.0, (sum, i) => sum + i.totalAmountGhs);
    final invTotal = invItems.fold(0.0, (sum, i) => sum + i.totalAmountGhs);
    final itemsSum = opdTotal + medTotal + invTotal;
    final grandTotal = claim.totalClaimGhs > 0 ? claim.totalClaimGhs : itemsSum;
    var opdAmount = opdTotal;
    if (opdAmount == 0 && grandTotal > (medTotal + invTotal)) {
      opdAmount = grandTotal - (medTotal + invTotal);
    }

    // Attendance & Outcome flags
    final attendance = (claim.attendanceType ?? '').toLowerCase();
    final hasMultipleVisits = allVisits.length > 1;
    final isChronic = attendance.contains('chronic') ||
        attendance.contains('follow') ||
        attendance.contains('repeat') ||
        hasMultipleVisits;
    final isEmergency = !hasMultipleVisits &&
        (attendance.contains('emergency') || attendance.contains('acute') || attendance == 'new');
    final isAnc = attendance.contains('anc');
    final isFphc = attendance.contains('fphc') || attendance.contains('family');

    final outcome = (claim.outcome ?? '').toLowerCase();
    final isDischarged = outcome.contains('discharged') || outcome.contains('completed');
    final isDied = outcome.contains('died');
    final isTransferred = outcome.contains('transferred') || outcome.contains('referred');
    final isAbsconded = outcome.contains('absconded') || outcome.contains('against');

    final buffer = StringBuffer();

    buffer.writeln('''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>NHIS Claim Form - ${claim.id}</title>
  <style>
    @page {
      size: A4 portrait;
      margin: 8mm 10mm;
    }
    * {
      box-sizing: border-box;
      -webkit-print-color-adjust: exact !important;
      print-color-adjust: exact !important;
    }
    body {
      font-family: Arial, Helvetica, sans-serif;
      margin: 0;
      padding: 0;
      color: #111827;
      background: #ffffff;
      font-size: 11px;
      line-height: 1.25;
    }
    .page-container {
      width: 190mm;
      margin: 0 auto;
      background: #ffffff;
    }
    @media screen {
      body {
        background: #f3f4f6;
        padding: 24px 0;
      }
      .page-container {
        padding: 12mm 14mm;
        box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1), 0 2px 4px -1px rgba(0, 0, 0, 0.06);
        border: 1px solid #d1d5db;
        border-radius: 4px;
        margin-bottom: 24px;
      }
    }
    @media print {
      body {
        background: #ffffff;
      }
      .no-print {
        display: none !important;
      }
      .page-container {
        padding: 0;
        box-shadow: none;
        border: none;
      }
    }

    /* Typography & Utilities */
    .bold { font-weight: bold; }
    .uppercase { text-transform: uppercase; }
    .text-center { text-align: center; }
    .text-right { text-align: right; }
    .char-box {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 16px;
      height: 19px;
      border: 1px solid #4b5563;
      font-family: monospace, monospace;
      font-size: 11px;
      font-weight: bold;
      text-transform: uppercase;
      background: #ffffff;
      margin-right: -1px;
      vertical-align: middle;
    }
    .char-box-sm {
      width: 14px;
      height: 18px;
      font-size: 10px;
    }
    .char-group {
      display: inline-flex;
      align-items: center;
      margin-right: 4px;
    }
    .check-box {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 14px;
      height: 14px;
      border: 1.5px solid #374151;
      border-radius: 2px;
      margin-right: 4px;
      font-size: 11px;
      font-weight: bold;
      vertical-align: middle;
      line-height: 1;
    }
    .check-box.checked::after {
      content: "✓";
      color: #111827;
    }
    .field-label {
      font-size: 10px;
      font-weight: bold;
      color: #374151;
      margin-right: 6px;
      white-space: nowrap;
    }
    .section-header-bar {
      font-size: 11px;
      font-weight: 800;
      letter-spacing: 0.5px;
      margin-top: 10px;
      margin-bottom: 6px;
      border-bottom: 1.5px solid #111827;
      padding-bottom: 2px;
    }
    .shaded-header {
      background: #f3f4f6;
      border: 1px solid #9ca3af;
      padding: 3px 6px;
      font-size: 10px;
      font-weight: bold;
    }
    .bordered-panel {
      border: 1px solid #9ca3af;
      background: #ffffff;
    }

    /* Header Layout */
    .top-header-row {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 8px;
    }
    .brand-title-area {
      display: flex;
      align-items: center;
      gap: 12px;
    }
    .main-title-block h1 {
      margin: 0;
      font-size: 20px;
      font-weight: 900;
      letter-spacing: 0.8px;
      color: #111827;
    }
    .main-title-block h2 {
      margin: 2px 0 0 0;
      font-size: 10px;
      font-weight: 800;
      letter-spacing: 0.6px;
      color: #1e3a8a;
    }
    .qr-badge-block {
      text-align: right;
    }

    /* Facility & Header Grid */
    .facility-row {
      display: flex;
      gap: 12px;
      margin-bottom: 6px;
      align-items: center;
    }
    .facility-input-box {
      flex: 1;
      border: 1px solid #4b5563;
      padding: 3px 8px;
      font-weight: bold;
      font-size: 11px;
      background: #ffffff;
    }

    /* Client Info */
    .client-row {
      display: flex;
      align-items: center;
      margin-bottom: 4px;
    }
    .gender-panel {
      border: 1px solid #9ca3af;
      margin-left: 8px;
      width: 140px;
    }
    .gender-body {
      padding: 4px 6px;
      display: flex;
      gap: 10px;
      align-items: center;
    }

    /* Services Provided Split Grid */
    .services-split-grid {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 8px;
      margin-bottom: 6px;
    }
    .service-box-inner {
      padding: 5px 8px;
    }
    .checkbox-row {
      display: flex;
      gap: 12px;
      align-items: center;
      margin-bottom: 4px;
    }

    /* Table Styles */
    table.nhis-table {
      width: 100%;
      border-collapse: collapse;
      margin-top: 4px;
      margin-bottom: 8px;
    }
    table.nhis-table th, table.nhis-table td {
      border: 1px solid #6b7280;
      padding: 3px 6px;
      font-size: 10px;
      text-align: left;
    }
    table.nhis-table th {
      background: #f3f4f6;
      font-weight: bold;
    }

    /* Summary & Signature Row */
    .summary-signature-grid {
      display: grid;
      grid-template-columns: 1.4fr 1fr;
      gap: 12px;
      margin-top: 6px;
    }
    .signature-box {
      border: 1px solid #4b5563;
      height: 48px;
      background: #ffffff;
      margin-top: 3px;
    }
    .name-box {
      border: 1px solid #4b5563;
      padding: 3px 6px;
      font-weight: bold;
      background: #ffffff;
      min-height: 20px;
      margin-top: 2px;
    }
    .provenance-note {
      margin-top: 12px;
      padding-top: 6px;
      border-top: 1px dashed #9ca3af;
      font-size: 9px;
      color: #4b5563;
      display: flex;
      justify-content: space-between;
    }
  </style>
</head>
<body>

  <div class="page-container">
    <!-- Top Header: Logo, Title & QR Code -->
    <div class="top-header-row">
      <div class="brand-title-area">
        <!-- Crisp NHIS Vector Logo -->
        <svg viewBox="0 0 150 48" width="130" height="42" xmlns="http://www.w3.org/2000/svg">
          <circle cx="24" cy="12" r="5" fill="#059669"/>
          <path d="M10 24 C16 16, 28 15, 38 21 C30 23, 21 28, 14 34 Z" fill="#059669"/>
          <path d="M12 32 C19 26, 30 28, 38 34 C28 36, 19 41, 15 44 Z" fill="#1e40af"/>
          <text x="44" y="34" font-family="Arial, Helvetica, sans-serif" font-weight="900" font-size="28" fill="#1e3a8a" letter-spacing="1">NHIS</text>
        </svg>

        <div class="main-title-block">
          <h1>CLAIMS FORM</h1>
          <h2>NATIONAL HEALTH INSURANCE SCHEME</h2>
          <div style="font-size: 9px; font-weight: bold; color: #4b5563; letter-spacing: 0.5px; text-transform: uppercase;">PRIMARY CARE CLAIM FORM • National Health Insurance Authority</div>
        </div>
      </div>

      <div class="qr-badge-block">
        $qrSvg
      </div>
    </div>

    <!-- Facility & Identification Grid -->
    <div class="facility-row">
      <div style="display: flex; align-items: center; flex: 1.2;">
        <span class="field-label" style="width: 50px;">Facility</span>
        <div class="facility-input-box uppercase">${resolvedFacilityName}</div>
      </div>
      <div style="display: flex; align-items: center;">
        <span class="field-label">Scheme Code</span>
        <div class="char-group">
          ${_renderCharBoxes(schemeCode, 4)}
        </div>
      </div>
    </div>

    <div class="facility-row">
      <div style="display: flex; align-items: center; flex: 1.2;">
        <span class="field-label" style="width: 50px;">HI Code</span>
        <div class="char-group">
          ${_renderCharBoxes(hiPart1, 2)}
        </div>
        <span style="margin: 0 4px; font-weight: bold;">-</span>
        <div class="char-group">
          ${_renderCharBoxes(hiPart2, 2)}
        </div>
        <span style="margin: 0 4px; font-weight: bold;">-</span>
        <div class="char-group">
          ${_renderCharBoxes(hiPart3, 7)}
        </div>
      </div>
      <div style="display: flex; align-items: center;">
        <span class="field-label">Month of Claim</span>
        <div class="char-group">
          ${_renderCharBoxes(claimMm, 2)}
        </div>
        <span style="margin: 0 4px; font-weight: bold;">/</span>
        <div class="char-group">
          ${_renderCharBoxes(claimYyyy, 4)}
        </div>
      </div>
    </div>

    <!-- SECTION 1: CLIENT INFORMATION -->
    <div class="section-header-bar">CLIENT INFORMATION</div>

    <div style="display: flex; justify-content: space-between;">
      <div style="flex: 1;">
        <!-- Surname -->
        <div class="client-row">
          <span class="field-label" style="width: 75px;">Surname</span>
          <div class="char-group">
            ${_renderCharBoxes(surname, 20)}
          </div>
        </div>

        <!-- Other Names -->
        <div class="client-row">
          <span class="field-label" style="width: 75px;">Other Names</span>
          <div class="char-group">
            ${_renderCharBoxes(otherNames, 20)}
          </div>
        </div>

        <!-- DOB, Age & Member No -->
        <div class="client-row" style="margin-top: 4px;">
          <span class="field-label" style="width: 75px;">Date of Birth</span>
          <div class="char-group">
            ${_renderCharBoxes(dobDd, 2)}
          </div>
          <span style="margin: 0 3px;">/</span>
          <div class="char-group">
            ${_renderCharBoxes(dobMm, 2)}
          </div>
          <span style="margin: 0 3px;">/</span>
          <div class="char-group">
            ${_renderCharBoxes(dobYyyy, 4)}
          </div>

          <span class="field-label" style="margin-left: 10px;">Age</span>
          <div class="char-group">
            ${_renderCharBoxes(ageStr, 2)}
          </div>

          <span class="field-label" style="margin-left: 10px;">Member No.</span>
          <div class="char-group">
            ${_renderCharBoxes(memberNo, 8)}
          </div>
        </div>

        <!-- Folder No & Card Serial No -->
        <div class="client-row" style="margin-top: 4px;">
          <span class="field-label" style="width: 75px;">Folder No.</span>
          <div class="char-group">
            ${_renderCharBoxes(folderNo, 8)}
          </div>

          <span class="field-label" style="margin-left: 10px;">Card Serial No.</span>
          <div class="char-group">
            ${_renderCharBoxes("", 10)}
          </div>
        </div>
      </div>

      <!-- Gender Box -->
      <div class="gender-panel">
        <div class="shaded-header">Gender</div>
        <div class="gender-body">
          <span class="check-box ${isMale ? 'checked' : ''}"></span> <span style="font-weight: bold;">Male</span>
          <span class="check-box ${isFemale ? 'checked' : ''}" style="margin-left: 8px;"></span> <span style="font-weight: bold;">Female</span>
        </div>
      </div>
    </div>

    <!-- SECTION 2: SERVICES PROVIDED -->
    <div class="section-header-bar" style="margin-top: 12px;">SERVICES PROVIDED</div>

    <div class="services-split-grid">
      <!-- Left Column: Type of Service & Outcome -->
      <div>
        <div class="bordered-panel" style="margin-bottom: 6px;">
          <div class="shaded-header">Type of Service</div>
          <div class="service-box-inner">
            <div class="checkbox-row" style="justify-content: space-between;">
              <div><span class="check-box checked"></span> <span class="bold">Out-Patient</span></div>
              <div><span class="check-box"></span> In-Patient</div>
              <div><span class="check-box ${medItems.isNotEmpty ? 'checked' : ''}"></span> <span class="bold">Pharmacy</span></div>
              <div><span class="check-box ${invItems.isNotEmpty ? 'checked' : ''}"></span> <span class="bold">Diagnostic</span></div>
            </div>
            <div style="border-top: 1px solid #e5e7eb; margin: 4px 0 3px 0;"></div>
            <div class="checkbox-row">
              <div><span class="check-box checked"></span> <span class="bold">All Inclusive</span></div>
              <div style="margin-left: 14px;"><span class="check-box"></span> Unbundled</div>
            </div>
          </div>
        </div>

        <div class="bordered-panel">
          <div class="shaded-header">Outcome</div>
          <div class="service-box-inner">
            <div class="checkbox-row" style="justify-content: space-between;">
              <div><span class="check-box ${isDischarged ? 'checked' : ''}"></span> <span class="bold">Discharged</span></div>
              <div><span class="check-box ${isDied ? 'checked' : ''}"></span> Died</div>
              <div><span class="check-box ${isTransferred ? 'checked' : ''}"></span> Transferred Out</div>
            </div>
            <div class="checkbox-row" style="margin-top: 2px;">
              <div><span class="check-box ${isAbsconded ? 'checked' : ''}"></span> Absconded/Discharged against medical advice</div>
            </div>
          </div>
        </div>
      </div>

      <!-- Right Column: CCC & Service Dates -->
      <div>
        <!-- CCC Number -->
        <div style="display: flex; align-items: center; margin-bottom: 6px;">
          <span class="field-label" style="width: 35px;">CCC</span>
          <div class="char-group"${!hasCcc ? ' style="border: 1.5px dashed #b91c1c; padding: 1px; border-radius: 2px;" title="MISSING CCC"' : ''}>
            ${_renderCharBoxes(ccc, 10)}
          </div>
          ${!hasCcc ? '<span style="color: #b91c1c; font-size: 8px; font-weight: bold; margin-left: 4px;">MISSING CCC</span>' : ''}
        </div>

        <!-- Dates of Service Provision -->
        <div class="bordered-panel">
          <div class="shaded-header">Date(s) of Service Provision</div>
          <div class="service-box-inner" style="font-size: 10px;">
            <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 2px;">
              <span class="bold" style="width: 60px;">1st Visit</span>
              <div class="char-group">
                ${_renderCharBoxes(visitDay, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(visitMonth, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(visitYear, 4)}
              </div>
            </div>
            <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 2px;">
              <span style="width: 60px; color: ${v2 != null ? '#111827' : '#4b5563'}; font-weight: ${v2 != null ? 'bold' : 'normal'};">2nd Visit</span>
              <div class="char-group">
                ${_renderCharBoxes(v2Day, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(v2Month, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(v2Year, 4)}
              </div>
            </div>
            <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 2px;">
              <span style="width: 60px; color: ${v3 != null ? '#111827' : '#4b5563'}; font-weight: ${v3 != null ? 'bold' : 'normal'};">3rd Visit</span>
              <div class="char-group">
                ${_renderCharBoxes(v3Day, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(v3Month, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(v3Year, 4)}
              </div>
            </div>
            <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 2px;">
              <span style="width: 60px; color: ${v4 != null ? '#111827' : '#4b5563'}; font-weight: ${v4 != null ? 'bold' : 'normal'};">4th Visit</span>
              <div class="char-group">
                ${_renderCharBoxes(v4Day, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(v4Month, 2)}
                <span style="margin: 0 2px;">/</span>
                ${_renderCharBoxes(v4Year, 4)}
              </div>
            </div>
            <div style="display: flex; align-items: center; justify-content: flex-end; margin-top: 4px;">
              <span class="field-label">Duration of Spell (days)</span>
              <div class="char-group">
                ${_renderCharBoxes(spellDays, 2)}
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Attendance and Specialty Full-Width Row -->
    <div class="bordered-panel" style="margin-bottom: 6px;">
      <div class="shaded-header">Type of Attendance</div>
      <div class="service-box-inner" style="display: flex; justify-content: space-between; align-items: center;">
        <div style="display: flex; gap: 14px;">
          <div><span class="check-box ${isChronic ? 'checked' : ''}"></span> Chronic/Follow-up</div>
          <div><span class="check-box ${isEmergency ? 'checked' : ''}"></span> <span class="bold">Emergency/Acute Episode</span></div>
          <div><span class="check-box ${isAnc ? 'checked' : ''}"></span> ANC</div>
          <div><span class="check-box ${isFphc ? 'checked' : ''}"></span> FPHC</div>
        </div>
        <div style="display: flex; align-items: center;">
          <span class="field-label">Specialty Code</span>
          <div class="char-group">
            ${_renderCharBoxes('OPDC', 4)}
          </div>
        </div>
      </div>
    </div>

    <!-- SECTION 3: DIAGNOSES -->
    <div style="margin-top: 8px;">
      <div class="shaded-header" style="display: inline-block; border-bottom: none;">Diagnoses (1)</div>
      <table class="nhis-table" style="margin-top: 0;">
        <thead>
          <tr>
            <th style="width: 55%;">Description</th>
            <th style="width: 20%;">ICD Code</th>
            <th style="width: 25%;">G-DRG</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="bold uppercase">${claim.primaryDiagnosisName}</td>
            <td>
              <div class="char-group">
                ${_renderCharBoxes(claim.primaryDiagnosisCode, 5)}
              </div>
            </td>
            <td>
              <div class="char-group">
                ${_renderCharBoxes(claim.gdrgCandidate, 7)}
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- SECTION 4: MEDICINES -->
    <div style="margin-top: 6px;">
      <div class="shaded-header" style="display: inline-block; border-bottom: none;">Medicines (${medItems.length})</div>
      <table class="nhis-table" style="margin-top: 0;">
        <thead>
          <tr>
            <th style="width: 48%;">Description</th>
            <th style="width: 14%;">Date</th>
            <th style="width: 14%;">Code</th>
            <th style="width: 8%;">Qty</th>
            <th style="width: 8%;">Unit (GHS)</th>
            <th style="width: 8%;">Total (GHS)</th>
          </tr>
        </thead>
        <tbody>
          ${medItems.isEmpty ? '<tr><td colspan="6" style="color: #6b7280; font-style: italic;">No medicines dispensed for this encounter. GHS: only dispensed medicines appear on claims.</td></tr>' : medItems.map((m) => '''
          <tr>
            <td class="bold uppercase">${m.description}</td>
            <td>$visitDay/$visitMonth/$visitYear</td>
            <td><span class="bold" style="font-family: monospace;">${m.itemCode}</span></td>
            <td>${m.quantity}</td>
            <td>${m.unitPriceGhs.toStringAsFixed(2)}</td>
            <td class="bold">${m.totalAmountGhs.toStringAsFixed(2)}</td>
          </tr>
          ''').join()}
        </tbody>
      </table>
    </div>

    <!-- SECTION 5: CLIENT CLAIM SUMMARY & CERTIFICATION -->
    <div class="summary-signature-grid">
      <!-- Left: Financial Summary Table -->
      <div>
        <div class="shaded-header" style="display: inline-block; border-bottom: none;">CLIENT CLAIM SUMMARY</div>
        <table class="nhis-table" style="margin-top: 0;">
          <thead>
            <tr>
              <th style="width: 38%;">Type of Service</th>
              <th style="width: 32%;">G-DRG/Code</th>
              <th style="width: 30%;">Tariff/Amount</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td class="bold">Outpatient</td>
              <td>
                <div class="char-group">
                  ${_renderCharBoxes(claim.gdrgCandidate, 7)}
                </div>
              </td>
              <td>
                <div class="char-group">
                  ${_renderAmountBoxes(opdAmount)}
                </div>
              </td>
            </tr>
            <tr>
              <td class="bold">Medicines</td>
              <td>
                <div class="char-group">
                  ${_renderCharBoxes(medItems.length == 1 ? medItems.first.itemCode : '', 7)}
                </div>
              </td>
              <td>
                <div class="char-group">
                  ${_renderAmountBoxes(medTotal)}
                </div>
              </td>
            </tr>
            ${invItems.isNotEmpty ? '''
            <tr>
              <td class="bold">Diagnostic</td>
              <td>
                <div class="char-group">
                  ${_renderCharBoxes(invItems.length == 1 ? invItems.first.itemCode : '', 7)}
                </div>
              </td>
              <td>
                <div class="char-group">
                  ${_renderAmountBoxes(invTotal)}
                </div>
              </td>
            </tr>
            ''' : ''}
            <tr style="background: #f9fafb;">
              <td class="bold" style="font-size: 11px;">TOTAL</td>
              <td></td>
              <td>
                <div class="char-group">
                  ${_renderAmountBoxes(grandTotal)}
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- Right: Clinician Name & Signature -->
      <div>
        <div style="margin-bottom: 6px;">
          <div class="field-label">Name</div>
          <div class="name-box uppercase">${claim.clinicianName ?? "AKOSUA OWUSU (CHO)"}</div>
        </div>

        <div>
          <div class="field-label">Signature</div>
          <div class="signature-box" style="position: relative; display: flex; align-items: flex-end; justify-content: space-between; padding: 4px;">
            <span style="font-size: 9px; color: #374151; font-family: monospace;">${claim.clinicianId != null && claim.clinicianId!.isNotEmpty ? "PIN: ${claim.clinicianId}" : "CLINICIAN CERTIFICATION STAMP"}</span>
            <span style="font-size: 8px; color: #6b7280;">$visitDay/$visitMonth/$visitYear</span>
          </div>
        </div>
      </div>
    </div>

    <!-- Provenance & Accreditation Footer -->
    <div class="provenance-note">
      <div>
        <strong>Source:</strong> HealthOS OPD Encounter ${claim.encounterId} • Patient ${claim.patientId} • Facility: $resolvedFacilityName • Level: ${claim.facilityLevel ?? (resolvedFacilityName.toUpperCase().contains('CHPS') ? "Level A (CHPS)" : "Level B1 (Health Centre)")}
      </div>
      <div>
        <strong>Validation:</strong> ${claim.validationStatus} • Ref: ${claim.id} • ${DateTime.now().toIso8601String().substring(0, 19).replaceAll('T', ' ')}
      </div>
    </div>
  </div>

</body>
</html>
''');

    return buffer.toString();
  }

  /// Helper to render a sequence of individual character boxes.
  static String _renderCharBoxes(String text, int boxCount) {
    final sb = StringBuffer();
    final clean = text.replaceAll(' ', '');
    for (var i = 0; i < boxCount; i++) {
      final ch = i < clean.length ? clean[i] : '&nbsp;';
      sb.write('<span class="char-box">$ch</span>');
    }
    return sb.toString();
  }

  /// Helper to render an amount formatted as segmented digit boxes with a decimal point.
  static String _renderAmountBoxes(double amount) {
    final formatted = amount.toStringAsFixed(2);
    final parts = formatted.split('.');
    final whole = parts[0];
    final dec = parts[1];

    final sb = StringBuffer();
    final wholePadded = whole.padLeft(4, ' ');
    for (var i = 0; i < 4; i++) {
      final ch = wholePadded[i] == ' ' ? '&nbsp;' : wholePadded[i];
      sb.write('<span class="char-box">$ch</span>');
    }
    sb.write('<span style="font-weight: bold; margin: 0 1px;">.</span>');
    for (var i = 0; i < 2; i++) {
      final ch = i < dec.length ? dec[i] : '0';
      sb.write('<span class="char-box">$ch</span>');
    }
    return sb.toString();
  }
}

