import 'models.dart';

class StandardReportsCatalog {
  static List<StandardReport> get defaultReports => [
        const StandardReport(
          id: 'rep_opd_malaria',
          title: 'Ghana NMCP Monthly Malaria & OPD Data Returns',
          registerId: 'reg_opd_encounter',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Outpatient Attendance', filterKey: '', filterVal: ''),
            ReportMetric(label: 'New OPD Registrants', filterKey: 'visit_type', filterVal: 'New Attendance'),
            ReportMetric(label: 'Malaria RDT Positive Cases', filterKey: 'malaria_rdt', filterVal: 'Positive'),
            ReportMetric(label: 'Uncomplicated Malaria Diagnosed', filterKey: 'primary_diagnosis', filterVal: 'Uncomplicated Malaria'),
            ReportMetric(label: 'Cases Treated with ACT', filterKey: 'act_given', filterVal: 'true'),
          ],
        ),
        const StandardReport(
          id: 'rep_midwives_form_a',
          title: 'Monthly Midwives Returns (Form A - ANC, Delivery, PNC)',
          registerId: 'reg_mch_anc',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Antenatal Registrants (1st Visit)', filterKey: 'anc_visit_no', filterVal: '1st Visit (Registrant)'),
            ReportMetric(label: '1st Trimester Registrants (<=12 Weeks)', filterKey: 'trimester_at_reg', filterVal: '1st Trimester (<=12 wks)'),
            ReportMetric(label: 'Pregnant Women Receiving IPTp 3+', filterKey: 'iptp_dose', filterVal: 'IPTp 3'),
            ReportMetric(label: 'ITN / LLIN Bednets Distributed', filterKey: 'llin_issued', filterVal: 'true'),
          ],
        ),
        const StandardReport(
          id: 'rep_epi_monthly',
          title: 'Monthly Vaccination Report (EPI Returns)',
          registerId: 'reg_epi_vaccination',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Vaccine Doses Administered', filterKey: '', filterVal: ''),
            ReportMetric(label: 'BCG Doses Given', filterKey: 'vaccine_antigen', filterVal: 'BCG'),
            ReportMetric(label: 'Penta 3 Doses (Fully Immunised Infant Proxy)', filterKey: 'vaccine_antigen', filterVal: 'Penta 3'),
            ReportMetric(label: 'Measles-Rubella 1 Doses (9 Months)', filterKey: 'vaccine_antigen', filterVal: 'Measles-Rubella 1 (9m)'),
            ReportMetric(label: 'Yellow Fever Doses Administered', filterKey: 'vaccine_antigen', filterVal: 'Yellow Fever'),
          ],
        ),
        const StandardReport(
          id: 'rep_fp_form_b2',
          title: 'Form B2: Monthly Family Planning Services Statistics',
          registerId: 'reg_fp_visit',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Family Planning Client Contacts', filterKey: '', filterVal: ''),
            ReportMetric(label: 'New Family Planning Acceptors', filterKey: 'client_type', filterVal: 'New Acceptor'),
            ReportMetric(label: 'Injectable Contraceptives (DMPA-IM / SC)', filterKey: 'method_chosen', filterVal: 'Depo-Provera (DMPA-IM)'),
            ReportMetric(label: 'Implants Inserted (Jadelle / Implanon)', filterKey: 'method_chosen', filterVal: 'Jadelle Implant'),
          ],
        ),
        const StandardReport(
          id: 'rep_nutrition_child',
          title: 'Monthly Nutrition & Child Growth Monitoring Report',
          registerId: 'reg_nutrition_growth',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Children Screened for Nutrition', filterKey: '', filterVal: ''),
            ReportMetric(label: 'Severe Acute Malnutrition (MUAC < 11.5cm)', filterKey: 'sam_admitted', filterVal: 'true'),
            ReportMetric(label: 'Children with Bilateral Pitting Oedema', filterKey: 'bilateral_oedema', filterVal: 'true'),
            ReportMetric(label: 'Caregivers Provided IYCF Nutrition Counselling', filterKey: 'caregiver_counselled', filterVal: 'true'),
          ],
        ),
        const StandardReport(
          id: 'rep_htc_monthly',
          title: 'Monthly HIV Testing & Counselling (HTC / PMTCT) Report',
          registerId: 'reg_htc_event',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Individuals Tested for HIV', filterKey: '', filterVal: ''),
            ReportMetric(label: 'Pregnant Women Screened at ANC (PMTCT)', filterKey: 'client_category', filterVal: 'Pregnant Woman'),
            ReportMetric(label: 'Confirmed HIV Reactive / Positive', filterKey: 'screening_result', filterVal: 'Reactive'),
            ReportMetric(label: 'HIV Positive Clients Linked to ART', filterKey: 'linked_to_care', filterVal: 'true'),
          ],
        ),
        const StandardReport(
          id: 'rep_ntd_monthly',
          title: 'NTD Monthly Reporting Form',
          registerId: 'reg_ntd_case',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Suspected NTD Cases Identified', filterKey: '', filterVal: ''),
            ReportMetric(label: 'Suspected Buruli Ulcer Lesions', filterKey: 'suspected_condition', filterVal: 'Buruli Ulcer'),
            ReportMetric(label: 'Suspected Yaws Cases', filterKey: 'suspected_condition', filterVal: 'Yaws'),
          ],
        ),
        const StandardReport(
          id: 'rep_cho_activity',
          title: 'CHO Daily Activity & Health Promotion Report',
          registerId: 'reg_cho_daily_activity',
          frequency: 'Monthly',
          metrics: [
            ReportMetric(label: 'Total Community Household Visits Completed', filterKey: '', filterVal: ''),
            ReportMetric(label: 'Households with Sick Persons Referred', filterKey: 'sick_person_identified', filterVal: 'true'),
          ],
        ),
        const StandardReport(
          id: 'rep_idsr_summary',
          title: 'IDSR Weekly / Monthly Epidemic Surveillance Summary',
          registerId: 'reg_idsr_surveillance',
          frequency: 'Weekly/Monthly',
          metrics: [
            ReportMetric(label: 'Total Priority Disease Surveillance Notifications', filterKey: '', filterVal: ''),
            ReportMetric(label: 'Suspected Cholera / Acute Watery Diarrhoea', filterKey: 'suspected_epidemic_disease', filterVal: 'Cholera / Acute Watery Diarrhoea'),
            ReportMetric(label: 'Cases with Lab Specimen Taken', filterKey: 'lab_specimen_taken', filterVal: 'true'),
          ],
        ),
      ];

  /// Calculates metric results for a given report from entries.
  static Map<String, int> computeMetrics(StandardReport report, List<RegisterEntry> entries) {
    final relevantEntries = entries.where((e) => e.registerId == report.registerId && !e.isDeleted).toList();

    final result = <String, int>{};

    for (final metric in report.metrics) {
      if (metric.filterKey.isEmpty) {
        result[metric.label] = relevantEntries.length;
      } else {
        final count = relevantEntries.where((e) {
          final val = e.values[metric.filterKey]?.toString().toLowerCase();
          final target = metric.filterVal.toLowerCase();
          if (target == 'true') {
            return val == 'true' || val == 'yes' || val == '1';
          } else if (target == 'false') {
            return val == 'false' || val == 'no' || val == '0';
          }
          return val == target || (val != null && val.contains(target));
        }).length;
        result[metric.label] = count;
      }
    }

    return result;
  }
}

