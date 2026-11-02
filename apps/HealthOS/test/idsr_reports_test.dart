import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/src/features/registers_reports/domain/idsr_reports.dart';
import 'package:health_centre_app/src/features/registers_reports/presentation/idsr_print_layout.dart';
import 'package:health_centre_app/src/features/registers_reports/presentation/opd_print_layout.dart';
import 'package:health_centre_app/src/features/registers_reports/presentation/dhims2_opd_reports_screen.dart';

void main() {
  group('IDSR Reports Domain & Calculation (Health Centre)', () {
    test('weeklyConditions matches exactly 24 conditions from official screenshot', () {
      expect(IdsrReports.weeklyConditions.length, 24);
      expect(IdsrReports.weeklyConditions[0], 'Acute Flaccid Paralysis (AFP)');
      expect(IdsrReports.weeklyConditions[4], 'Cholera');
      expect(IdsrReports.weeklyConditions[5], 'Acute watery diarrhoea in < 5 years');
      expect(IdsrReports.weeklyConditions[6], 'Acute watery diarrhoea in >= 5 years');
      expect(IdsrReports.weeklyConditions[10], 'Influenza-like illness (ILI)');
      expect(IdsrReports.weeklyConditions[11], 'Maternal death');
      expect(IdsrReports.weeklyConditions[19], 'Yellow fever');
      expect(IdsrReports.weeklyConditions[20], 'Neonatal Deaths');
      expect(IdsrReports.weeklyConditions[22], 'Coronavirus Disease 2019 (COVID-19)');
      expect(IdsrReports.weeklyConditions[23], 'Public health event of international or national concern');
    });

    test('monthlyConditions matches exactly 44 conditions from official screenshot', () {
      expect(IdsrReports.monthlyConditions.length, 44);
      expect(IdsrReports.monthlyConditions[0], 'Acute Flaccid Paralysis (AFP)');
      expect(IdsrReports.monthlyConditions[2], 'Acute viral hepatitis');
      expect(IdsrReports.monthlyConditions[3], 'Adverse events following immunization');
      expect(IdsrReports.monthlyConditions[4], 'HIV/AIDS (New Cases)');
      expect(IdsrReports.monthlyConditions[9], 'Diabetes mellitus (New Cases)');
      expect(IdsrReports.monthlyConditions[15], 'Injuries (Road traffic accidents)');
      expect(IdsrReports.monthlyConditions[17], 'Hypertension (New Cases)');
      expect(IdsrReports.monthlyConditions[18], 'Malaria (New Cases)');
      expect(IdsrReports.monthlyConditions[19], 'Malnutrition < 5 yrs');
      expect(IdsrReports.monthlyConditions[26], 'Newborn with low birth weighs (< 2.5 kg)');
      expect(IdsrReports.monthlyConditions[34], 'Pneumonia in children < 5 yrs');
      expect(IdsrReports.monthlyConditions[35], 'Sexually transmitted infections');
      expect(IdsrReports.monthlyConditions[40], 'Typhoid fever');
      expect(IdsrReports.monthlyConditions[42], 'Yellow fever');
      expect(IdsrReports.monthlyConditions[43], 'Yaws');
    });

    test('Epi Week calculation adheres to CDC / GHS standard matching screenshot Week 41 / 2026', () {
      final oct12Date = DateTime(2026, 10, 12); // Monday of week 41
      final week = IdsrReports.getEpiWeek(oct12Date);
      final year = IdsrReports.getEpiYear(oct12Date);

      expect(week, 41);
      expect(year, 2026);

      final start = IdsrReports.getStartOfWeek(oct12Date);
      final end = IdsrReports.getEndOfWeek(oct12Date);
      expect(start.weekday, DateTime.sunday);
      expect(end.weekday, DateTime.saturday);
      expect(start.day, 11);
      expect(end.day, 17);
    });

    test('populates IDSR Weekly Return correctly from OPD encounters', () {
      final childPatient = Patient(
        id: 'p-child',
        folderNumber: 'HC/001/26',
        fullName: 'Yaw Child',
        dateOfBirth: '2024-05-10', // ~2.4 years old
        sex: 'Male',
        maritalStatus: 'Single',
        education: 'None',
        occupation: 'Child',
        phone: '0200000000',
        community: 'District Centre',
        createdAt: DateTime(2026, 10, 1),
        createdBy: 'w-1',
      );

      final adultPatient = Patient(
        id: 'p-adult',
        folderNumber: 'HC/002/26',
        fullName: 'Abena Adult',
        dateOfBirth: '1995-02-14', // 31 years old
        sex: 'Female',
        maritalStatus: 'Married',
        education: 'SHS',
        occupation: 'Trader',
        phone: '0550000000',
        community: 'District Centre',
        createdAt: DateTime(2026, 10, 1),
        createdBy: 'w-1',
      );

      final patients = <String, Patient>{
        childPatient.id: childPatient,
        adultPatient.id: adultPatient,
      };

      final encounters = [
        // 1. Child with acute watery diarrhoea (under 5)
        Encounter(
          id: 'enc-1',
          patientId: childPatient.id,
          startedAt: DateTime(2026, 10, 13, 9),
          completedAt: DateTime(2026, 10, 13, 9, 30),
          workerId: 'w-1',
          chiefComplaint: 'Frequent watery loose stools for 1 day',
          assessment: 'Acute watery diarrhoea, moderate dehydration',
          diagnosis: 'Acute watery diarrhoea',
          treatment: 'ORS and Zinc',
          caseClassification: 'NEW',
        ),
        // 2. Adult with acute watery diarrhoea (>= 5)
        Encounter(
          id: 'enc-2',
          patientId: adultPatient.id,
          startedAt: DateTime(2026, 10, 13, 10),
          completedAt: DateTime(2026, 10, 13, 10, 30),
          workerId: 'w-1',
          chiefComplaint: 'Watery stools and cramping',
          assessment: 'Gastroenteritis',
          diagnosis: 'Acute Gastroenteritis (Watery diarrhoea)',
          treatment: 'ORS and Ciprofloxacin',
          caseClassification: 'NEW',
        ),
        // 3. Cholera suspected case
        Encounter(
          id: 'enc-3',
          patientId: adultPatient.id,
          startedAt: DateTime(2026, 10, 14, 11),
          completedAt: DateTime(2026, 10, 14, 11, 20),
          workerId: 'w-1',
          chiefComplaint: 'Rice-water profuse diarrhoea and dehydration',
          assessment: 'Suspected Cholera outbreak index case',
          diagnosis: 'Cholera (suspected)',
          treatment: 'IV fluids, isolation and notification',
          caseClassification: 'NEW',
        ),
        // 4. Yellow fever lab-confirmed case
        Encounter(
          id: 'enc-4',
          patientId: adultPatient.id,
          startedAt: DateTime(2026, 10, 14, 14),
          completedAt: DateTime(2026, 10, 14, 14, 30),
          workerId: 'w-1',
          chiefComplaint: 'Fever, jaundice and bleeding tendency',
          assessment: 'Suspected viral haemorrhagic event',
          diagnosis: 'Yellow fever (lab-confirmed)',
          clinicalNotes: 'Confirmed by regional laboratory PCR panel.',
          treatment: 'Supportive care and urgent surveillance report',
          caseClassification: 'NEW',
        ),
        // 5. Maternal death
        Encounter(
          id: 'enc-5',
          patientId: adultPatient.id,
          startedAt: DateTime(2026, 10, 15, 8),
          completedAt: DateTime(2026, 10, 15, 8, 40),
          workerId: 'w-1',
          chiefComplaint: 'Postpartum haemorrhage following delivery',
          assessment: 'Maternal death from catastrophic haemorrhage',
          diagnosis: 'Maternal death (Postpartum haemorrhage)',
          treatment: 'Resuscitation failed, death confirmed',
          outcome: 'DIED',
          caseClassification: 'NEW',
        ),
      ];

      final report = IdsrReports.compileWeekly(
        encounters: encounters,
        patients: patients,
        facilityName: 'Nkwanta Health Centre',
        referenceDate: DateTime(2026, 10, 14),
      );

      expect(report.facilityName, 'Nkwanta Health Centre');
      expect(report.epiWeek, 41);
      expect(report.year, 2026);
      expect(report.rows.length, 24);

      // Cholera row (#5)
      final choleraRow = report.rows[4];
      expect(choleraRow.condition, 'Cholera');
      expect(choleraRow.suspected, 1);
      expect(choleraRow.deaths, 0);

      // Diarrhoea < 5 yrs (#6)
      final diarrUnder5Row = report.rows[5];
      expect(diarrUnder5Row.condition, 'Acute watery diarrhoea in < 5 years');
      expect(diarrUnder5Row.suspected, 1);
      expect(diarrUnder5Row.deaths, 0);

      // Diarrhoea >= 5 yrs (#7)
      final diarr5PlusRow = report.rows[6];
      expect(diarr5PlusRow.condition, 'Acute watery diarrhoea in >= 5 years');
      expect(diarr5PlusRow.suspected, 1);
      expect(diarr5PlusRow.deaths, 0);

      // Maternal death (#12)
      final maternalDeathRow = report.rows[11];
      expect(maternalDeathRow.condition, 'Maternal death');
      expect(maternalDeathRow.suspected, 1);
      expect(maternalDeathRow.deaths, 1);

      // Yellow fever (#20)
      final yellowFeverRow = report.rows[19];
      expect(yellowFeverRow.condition, 'Yellow fever');
      expect(yellowFeverRow.suspected, 1);
      expect(yellowFeverRow.labConfirmed, 1);

      // Measles row (#13) should be 0
      final measlesRow = report.rows[12];
      expect(measlesRow.condition, 'Measles');
      expect(measlesRow.suspected, 0);
    });

    test('populates Monthly IDSR Report correctly from OPD encounters', () {
      final patient = Patient(
        id: 'p-1',
        folderNumber: 'HC/101/26',
        fullName: 'Kofi Mensah',
        dateOfBirth: '1980-01-01',
        sex: 'Male',
        maritalStatus: 'Married',
        education: 'JHS',
        occupation: 'Farmer',
        phone: '0240000000',
        community: 'District Centre',
        createdAt: DateTime(2026, 10, 1),
        createdBy: 'w-1',
      );

      final encounters = [
        // Malaria new case tested positive by RDT
        Encounter(
          id: 'enc-m1',
          patientId: patient.id,
          startedAt: DateTime(2026, 10, 5, 9),
          completedAt: DateTime(2026, 10, 5, 9, 20),
          workerId: 'w-1',
          chiefComplaint: 'Fever and chills for 2 days',
          assessment: 'Uncomplicated malaria confirmed',
          diagnosis: 'Uncomplicated Malaria',
          icd10Code: 'B54',
          pointOfCare: const PointOfCareTests(malariaRdt: 'POSITIVE'),
          treatment: 'Artemether-Lumefantrine',
          caseClassification: 'NEW',
        ),
        // Road traffic accident injury
        Encounter(
          id: 'enc-m2',
          patientId: patient.id,
          startedAt: DateTime(2026, 10, 8, 14),
          completedAt: DateTime(2026, 10, 8, 14, 30),
          workerId: 'w-1',
          chiefComplaint: 'Motorcycle collision injury to left arm',
          assessment: 'Road traffic accident trauma',
          diagnosis: 'Injuries (Road traffic accidents)',
          icd10Code: 'V01',
          treatment: 'Wound dressing, tetanus toxoid',
          caseClassification: 'NEW',
        ),
        // Sexually transmitted infection
        Encounter(
          id: 'enc-m3',
          patientId: patient.id,
          startedAt: DateTime(2026, 10, 9, 10),
          completedAt: DateTime(2026, 10, 9, 10, 25),
          workerId: 'w-1',
          chiefComplaint: 'Urethral discharge and dysuria',
          assessment: 'Urethritis, suspected gonorrhoea',
          diagnosis: 'Sexually transmitted infections (Gonorrhoea)',
          icd10Code: 'A54.9',
          clinicalNotes: 'Lab-confirmed purulent discharge.',
          treatment: 'Ceftriaxone stat + Azithromycin',
          caseClassification: 'NEW',
        ),
      ];

      final report = IdsrReports.compileMonthly(
        encounters: encounters,
        patients: {patient.id: patient},
        facilityName: 'Nkwanta Health Centre',
        month: DateTime(2026, 10),
      );

      expect(report.facilityName, 'Nkwanta Health Centre');
      expect(report.monthLabel, 'October 2026');
      expect(report.rows.length, 44);

      // Malaria (New Cases) is row 19
      final malariaRow = report.rows[18];
      expect(malariaRow.condition, 'Malaria (New Cases)');
      expect(malariaRow.suspected, 1);
      expect(malariaRow.labConfirmed, 1);

      // Injuries (Road traffic accidents) is row 16
      final rtaRow = report.rows[15];
      expect(rtaRow.condition, 'Injuries (Road traffic accidents)');
      expect(rtaRow.suspected, 1);

      // Sexually transmitted infections is row 36
      final stiRow = report.rows[35];
      expect(stiRow.condition, 'Sexually transmitted infections');
      expect(stiRow.suspected, 1);
      expect(stiRow.labConfirmed, 1);
    });

    test('generateWeeklyA4Html generates authentic A4 portrait printable HTML', () {
      final testReport = IdsrWeeklyReport(
        facilityName: 'Nkwanta Health Centre',
        epiWeek: 41,
        year: 2026,
        weekStart: DateTime(2026, 10, 11),
        weekEnd: DateTime(2026, 10, 17),
        rows: List.generate(
          24,
          (i) => IdsrRowData(
            number: i + 1,
            condition: IdsrReports.weeklyConditions[i],
            suspected: i == 4 ? 2 : 0,
            deaths: 0,
            labConfirmed: i == 4 ? 1 : 0,
          ),
        ),
      );

      final html = IdsrPrintLayout.generateWeeklyA4Html(testReport);

      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('size: A4 portrait;'));
      expect(html, contains('NOTIFIABLE DISEASES AND EVENTS (SUSPECTED)'));
      expect(html, contains('Nkwanta Health Centre'));
      expect(html, contains('Week 41 / 2026'));
      expect(html, contains('Cholera'));
      expect(html, contains('Public health event of international or national concern'));
      expect(html, contains('TOTAL'));
    });

    test('generateMonthlyA4Html generates authentic A4 portrait printable HTML', () {
      final testReport = IdsrMonthlyReport(
        facilityName: 'Nkwanta Health Centre',
        month: DateTime(2026, 10),
        monthLabel: 'October 2026',
        rows: List.generate(
          44,
          (i) => IdsrRowData(
            number: i + 1,
            condition: IdsrReports.monthlyConditions[i],
            suspected: i == 18 ? 5 : 0,
            deaths: 0,
            labConfirmed: i == 18 ? 5 : 0,
          ),
        ),
      );

      final html = IdsrPrintLayout.generateMonthlyA4Html(testReport);

      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('size: A4 portrait;'));
      expect(html, contains('MONTHLY IDSR REPORT'));
      expect(html, contains('NOTIFIABLE DISEASES AND EVENTS'));
      expect(html, contains('Nkwanta Health Centre'));
      expect(html, contains('October 2026'));
      expect(html, contains('Malaria (New Cases)'));
      expect(html, contains('Yaws'));
      expect(html, contains('TOTAL'));
    });
  });

  group('OPD Printable HTML Generators (Health Centre)', () {
    test('generateStatementA4Html generates A4 portrait with Form GHS-DHIMS2-ATT-01', () {
      final cells = <int, Map<String, int>>{};
      for (var i = 0; i < 12; i++) {
        cells[i] = {
          'ins_new_m': 1,
          'ins_new_f': 1,
          'ins_old_m': 1,
          'ins_old_f': 1,
          'non_new_m': 1,
          'non_new_f': 1,
          'non_old_m': 1,
          'non_old_f': 1,
        };
      }

      final html = OpdPrintLayout.generateStatementA4Html(
        facilityName: 'Nkwanta Health Centre',
        month: DateTime(2026, 10),
        monthLabel: 'October 2026 (2026-10)',
        cells: cells,
        totalAttendance: 96,
        excludedSex: 0,
      );

      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('size: A3 portrait;'));
      expect(html, contains('Statement of Outpatient Attendance'));
      expect(html, isNot(contains('Form GHS-DHIMS2-ATT-01')));
      expect(html, contains('Facility In-Charge:'));
      expect(html, contains('Nkwanta Health Centre'));
      expect(html, contains('October 2026 (2026-10)'));
      expect(html, contains('Insured'));
      expect(html, contains('Non-Insured'));
      expect(html, contains('28 days'));
      expect(html, contains('70+ years'));
      expect(html, contains('TOTAL'));
      expect(html, contains('96'));
    });

    test('generateMorbidityA4Html generates A4 landscape with endorsement footer', () {
      final counts = <String, List<int>>{
        'Uncomplicated Malaria Tested Positive': List.filled(24, 2),
      };

      final html = OpdPrintLayout.generateMorbidityA4Html(
        facilityName: 'Nkwanta Health Centre',
        month: DateTime(2026, 10),
        monthLabel: 'October 2026 (2026-10)',
        counts: counts,
        unmappedCount: 0,
      );

      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('size: A3 landscape;'));
      expect(html, contains('Monthly Outpatient Morbidity Return'));
      expect(html, isNot(contains('Form GHS-DHIMS2-MOB-01')));
      expect(html, contains('Facility In-Charge:'));
      expect(html, contains('Nkwanta Health Centre'));
      expect(html, contains('Uncomplicated Malaria Tested Positive'));
      expect(html, contains('TOTAL'));
      expect(html, contains('48'));
    });
  });

  group('Dedicated Report Screens without Tabs (Health Centre)', () {
    testWidgets('OutpatientStatementReportScreen renders dedicated screen without tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      bool backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: OutpatientStatementReportScreen(
            onNavigate: (_) {},
            onBack: () => backPressed = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // No TabBar or TabBarView
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TabBarView), findsNothing);

      // Title & Document Header
      expect(find.text('Statement of Outpatient Attendance'), findsOneWidget);
      expect(find.textContaining('Form GHS-DHIMS2-ATT-01'), findsNothing);
      expect(find.text('STATEMENT OF OUTPATIENT ATTENDANCE'), findsOneWidget);
      expect(find.text('Region: '), findsOneWidget);
      expect(find.text('District: '), findsOneWidget);
      expect(find.text('Sub-District: '), findsOneWidget);
      expect(find.text('Facility In-Charge: '), findsOneWidget);

      // Print action button
      expect(find.text('Print / Save A3 PDF'), findsOneWidget);

      // Back navigation
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      expect(backPressed, isTrue);
    });

    testWidgets('MonthlyMorbidityReportScreen renders dedicated screen without tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      bool backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: MonthlyMorbidityReportScreen(
            onNavigate: (_) {},
            onBack: () => backPressed = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // No TabBar or TabBarView
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TabBarView), findsNothing);

      // Title & Document Header
      expect(find.text('Monthly Outpatient Morbidity Return'), findsOneWidget);
      expect(find.textContaining('Form GHS-DHIMS2-MOB-01'), findsNothing);
      expect(find.text('MONTHLY OUTPATIENT MORBIDITY RETURN'), findsOneWidget);
      expect(find.text('Region: '), findsOneWidget);
      expect(find.text('District: '), findsOneWidget);
      expect(find.text('Sub-District: '), findsOneWidget);
      expect(find.text('Facility In-Charge: '), findsOneWidget);

      // Print action button
      expect(find.text('Print / Save A3 PDF'), findsOneWidget);

      // Back navigation
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      expect(backPressed, isTrue);
    });

    testWidgets('IdsrWeeklyReportScreen renders dedicated screen without tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      bool backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: IdsrWeeklyReportScreen(
            onNavigate: (_) {},
            onBack: () => backPressed = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // No TabBar or TabBarView
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TabBarView), findsNothing);

      // Title & Header
      expect(find.text('IDSR Weekly Return (Suspected)'), findsOneWidget);
      expect(
        find.text('NOTIFIABLE DISEASES AND EVENTS (SUSPECTED)'),
        findsOneWidget,
      );
      expect(find.text('Facility Name: '), findsOneWidget);
      expect(find.text('Region: '), findsOneWidget);
      expect(find.text('District: '), findsOneWidget);
      expect(find.text('Sub-District: '), findsOneWidget);
      expect(find.text('Epi Week / Year: '), findsOneWidget);
      expect(find.text('Facility In-Charge: '), findsOneWidget);

      // Print action button
      expect(find.text('Print / Save A3 PDF'), findsOneWidget);

      // Back navigation
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      expect(backPressed, isTrue);
    });

    testWidgets('IdsrMonthlyReportScreen renders dedicated screen without tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      bool backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: IdsrMonthlyReportScreen(
            onNavigate: (_) {},
            onBack: () => backPressed = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // No TabBar or TabBarView
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TabBarView), findsNothing);

      // Title & Header
      expect(find.text('Monthly IDSR Report'), findsOneWidget);
      expect(find.text('MONTHLY IDSR REPORT'), findsOneWidget);
      expect(find.text('Region: '), findsOneWidget);
      expect(find.text('District: '), findsOneWidget);
      expect(find.text('Sub-District: '), findsOneWidget);
      expect(find.text('Month / Year: '), findsOneWidget);
      expect(find.text('Facility In-Charge: '), findsOneWidget);

      // Print action button
      expect(find.text('Print / Save A3 PDF'), findsOneWidget);

      // Back navigation
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      expect(backPressed, isTrue);
    });

    testWidgets('Dhims2OpdReportsScreen router dispatches to dedicated single screen without tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));

      await tester.pumpWidget(
        MaterialApp(
          home: Dhims2OpdReportsScreen(
            onNavigate: (_) {},
            initialTab: 0,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Renders Outpatient Statement, no TabBar
      expect(find.byType(TabBar), findsNothing);
      expect(find.text('STATEMENT OF OUTPATIENT ATTENDANCE'), findsOneWidget);
    });
  });
}
