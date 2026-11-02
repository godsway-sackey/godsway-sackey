import 'package:flutter/material.dart';
import 'maternal_models.dart';

/// Printable / Official paper-register layout outputs for ANC Register and Form A.
/// These represent official report and register outputs, not clinical entry forms.
class AncRegisterPrintView extends StatelessWidget {
  const AncRegisterPrintView({
    super.key,
    required this.facilityMetadata,
    required this.bookings,
    required this.followups,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final List<AncBookingRecord> bookings;
  final List<AncSubsequentVisitRecord> followups;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GHS ANC Register (Printable View)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_outlined),
            tooltip: 'Print Register',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Sent to printer / PDF exporter.')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildTable(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'GHANA HEALTH SERVICE — ANTENATAL REGISTER',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
                'Facility: ${facilityMetadata.facilityName} (${facilityMetadata.facilityType})'),
            Text(
                'District: ${facilityMetadata.district} · Subdistrict: ${facilityMetadata.subDistrict} · Region: ${facilityMetadata.region}'),
            Text(
                'Total Pregnancies Registered: ${bookings.length} · Follow-up Visits: ${followups.length}'),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(Colors.grey.shade200),
        border: TableBorder.all(color: Colors.grey.shade400),
        columns: const [
          DataColumn(label: Text('Reg Date')),
          DataColumn(label: Text('Client Name')),
          DataColumn(label: Text('Age')),
          DataColumn(label: Text('Parity')),
          DataColumn(label: Text('Gravida')),
          DataColumn(label: Text('GA (Wks)')),
          DataColumn(label: Text('EDD')),
          DataColumn(label: Text('Height (cm)')),
          DataColumn(label: Text('Weight (kg)')),
          DataColumn(label: Text('BP')),
          DataColumn(label: Text('Hb (g/dL)')),
          DataColumn(label: Text('TT')),
          DataColumn(label: Text('IPT')),
          DataColumn(label: Text('IFA')),
          DataColumn(label: Text('HIV')),
          DataColumn(label: Text('Syphilis')),
          DataColumn(label: Text('ITN')),
          DataColumn(label: Text('Partner')),
        ],
        rows: bookings.map((b) {
          return DataRow(cells: [
            DataCell(Text(b.registrationDate)),
            DataCell(Text(b.clientName ?? 'Unknown')),
            DataCell(Text('${b.ageYears ?? "-"}')),
            DataCell(Text('${b.parity ?? "-"}')),
            DataCell(Text('${b.gravida ?? "-"}')),
            DataCell(Text('${b.gestationalAgeWeeks ?? "-"}')),
            DataCell(Text(b.edd ?? '-')),
            DataCell(Text('${b.heightCm ?? "-"}')),
            DataCell(Text('${b.weightKg ?? "-"}')),
            DataCell(Text(b.bpSystolic != null
                ? '${b.bpSystolic}/${b.bpDiastolic}'
                : '-')),
            DataCell(Text('${b.hbGdl ?? "-"}')),
            DataCell(Text(b.ttDose != null ? 'TT${b.ttDose}' : '-')),
            DataCell(Text(b.iptDose != null ? 'IPT${b.iptDose}' : '-')),
            DataCell(Text(b.ifaGiven == true ? 'Yes' : '-')),
            DataCell(Text(b.hivTestResult ?? '-')),
            DataCell(Text(b.syphilisScreened == true
                ? (b.syphilisPositive == true ? 'Pos' : 'Neg')
                : '-')),
            DataCell(Text(b.itnGiven == true ? 'Given' : '-')),
            DataCell(Text(b.maleInvolvement == true
                ? 'Yes'
                : b.maleInvolvement == false
                    ? 'No'
                    : '-')),
          ]);
        }).toList(),
      ),
    );
  }
}

/// Printable / Official GHS Monthly Midwives Returns (Form A) Output
class FormAPrintView extends StatelessWidget {
  const FormAPrintView({super.key, required this.snapshot});

  final FormASnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GHS Form A (Monthly Midwives Returns)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_outlined),
            tooltip: 'Print Form A',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Sent to printer / PDF exporter.')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFormHeader(context),
          const SizedBox(height: 16),
          _buildSectionCard(context, '1. Antenatal', 'antenatal', [
            'antenatal.indicators.registrants',
            'antenatal.indicators.attendances',
            'antenatal.indicators.making_4th_visit',
            'antenatal.indicators.making_8th_visit',
            'antenatal.indicators.td2_plus',
            'antenatal.indicators.mothers_below_150cm',
            'antenatal.indicators.pregnant_women_seen_36_weeks',
            'antenatal.ipt.ipt1',
            'antenatal.ipt.ipt2',
            'antenatal.ipt.ipt3',
            'antenatal.ipt.ipt4',
            'antenatal.ipt.ipt5',
            'antenatal.ipt.with_reaction',
            'antenatal.ifaSupplementation.ifa3',
            'antenatal.ifaSupplementation.ifa6',
            'antenatal.durationPregnancyAtRegistration.first_trimester',
            'antenatal.durationPregnancyAtRegistration.second_trimester',
            'antenatal.durationPregnancyAtRegistration.third_trimester',
          ]),
          _buildSectionCard(
              context, '2. Antenatal Profile', 'antenatal_profile', [
            'antenatal_profile.ageMotherAtRegistration.age10_14',
            'antenatal_profile.ageMotherAtRegistration.age15_19',
            'antenatal_profile.ageMotherAtRegistration.age20_24',
            'antenatal_profile.ageMotherAtRegistration.age25_29',
            'antenatal_profile.ageMotherAtRegistration.age30_34',
            'antenatal_profile.ageMotherAtRegistration.age35_plus',
            'antenatal_profile.parity.parity0',
            'antenatal_profile.parity.parity1_2',
            'antenatal_profile.parity.parity3_4',
            'antenatal_profile.parity.parity5_plus',
            'antenatal_profile.syphilisScreening.tested',
            'antenatal_profile.syphilisScreening.positive',
            'antenatal_profile.syphilisScreening.treated',
            'antenatal_profile.tbScreening.screened',
            'antenatal_profile.tbScreening.positive',
            'antenatal_profile.tbScreening.treated',
            'antenatal_profile.itnDistributed.itn_distributed',
          ]),
          _buildSectionCard(context, '3. Anaemia at Registration & 36 Weeks',
              'anaemia_registration_36_weeks', [
            'anaemia_registration_36_weeks.indicators.hb_checked_registration',
            'anaemia_registration_36_weeks.indicators.hb_less_11_registration',
            'anaemia_registration_36_weeks.indicators.hb_less_7_registration',
            'anaemia_registration_36_weeks.indicators.hb_checked_36_weeks',
            'anaemia_registration_36_weeks.indicators.hb_less_11_36_weeks',
            'anaemia_registration_36_weeks.indicators.hb_less_7_36_weeks',
            'anaemia_registration_36_weeks.indicators.primigravidae_hb_checked_36_weeks',
            'anaemia_registration_36_weeks.indicators.primigravidae_hb_less_7_36_weeks',
          ]),
          _buildSectionCard(context, '4. PMTCT', 'pmtct', [
            'pmtct.indicators.mothers_counselled_registration',
            'pmtct.indicators.mothers_tested_registration',
            'pmtct.indicators.mothers_positive_registration',
            'pmtct.indicators.mothers_on_arv',
            'pmtct.indicators.mothers_retested_34_weeks',
            'pmtct.indicators.positive_mothers_34_weeks',
            'pmtct.indicators.babies_on_arv',
            'pmtct.indicators.babies_eid_6_weeks',
            'pmtct.indicators.positive_6_weeks',
          ]),
          _buildSectionCard(context, '5. Deliveries', 'deliveries', [
            'deliveries.ageMotherAtDelivery.age10_14',
            'deliveries.ageMotherAtDelivery.age15_19',
            'deliveries.ageMotherAtDelivery.age20_24',
            'deliveries.ageMotherAtDelivery.age25_29',
            'deliveries.ageMotherAtDelivery.age30_34',
            'deliveries.ageMotherAtDelivery.age35_plus',
            'deliveries.essentialNewbornCare.breastfeeding_within_30min',
            'deliveries.essentialNewbornCare.eye_prophylaxis_at_birth',
            'deliveries.essentialNewbornCare.cord_care_chlorhexidine',
            'deliveries.essentialNewbornCare.cord_care_methylated_spirit',
            'deliveries.essentialNewbornCare.exclusive_breastfeeding_discharge',
            'deliveries.birthWeight.below2_5kg.primipara',
            'deliveries.birthWeight.below2_5kg.multipara',
            'deliveries.birthWeight.below2_5kg.total',
            'deliveries.birthWeight.age2_5kg_and_above.weight2_5kg_plus',
            'deliveries.primigravidaeOutcomes.live_births_male',
            'deliveries.primigravidaeOutcomes.live_births_female',
            'deliveries.primigravidaeOutcomes.still_births',
          ]),
          _buildSectionCard(
              context,
              '6. Delivery Outcomes, Morbidities & Births',
              'delivery_outcomes_morbidity_births', [
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.single_mothers',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.single_children',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.twins_mothers',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.twins_children',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.triplet_mothers',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.triplet_children',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.others_mothers',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.others_children',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.total_mothers',
            'delivery_outcomes_morbidity_births.outcomeOfDelivery.total_children',
            'delivery_outcomes_morbidity_births.eligibleWomenCorticosteroids.eligible_women_corticosteroids_28_34',
            'delivery_outcomes_morbidity_births.morbidities.vesicoVaginalFistula.seen',
            'delivery_outcomes_morbidity_births.morbidities.vesicoVaginalFistula.repaired',
            'delivery_outcomes_morbidity_births.morbidities.vesicoVaginalFistula.referred',
            'delivery_outcomes_morbidity_births.morbidities.other.drop_foot_cases',
            'delivery_outcomes_morbidity_births.morbidities.other.puerperal_psychosis',
            'delivery_outcomes_morbidity_births.morbidities.other.endometritis',
            'delivery_outcomes_morbidity_births.morbidities.other.mastitis',
            'delivery_outcomes_morbidity_births.totalBirths.live.male',
            'delivery_outcomes_morbidity_births.totalBirths.live.female',
            'delivery_outcomes_morbidity_births.totalBirths.still.macerated',
            'delivery_outcomes_morbidity_births.totalBirths.still.fresh',
            'delivery_outcomes_morbidity_births.totalBirths.still.total',
          ]),
          _buildSectionCard(context, '7. Maternal and Neonatal Deaths',
              'maternal_neonatal_deaths', [
            'maternal_neonatal_deaths.ageGroupMaternalDeaths.age10_14',
            'maternal_neonatal_deaths.ageGroupMaternalDeaths.age15_19',
            'maternal_neonatal_deaths.ageGroupMaternalDeaths.age20_24',
            'maternal_neonatal_deaths.ageGroupMaternalDeaths.age25_29',
            'maternal_neonatal_deaths.ageGroupMaternalDeaths.age30_34',
            'maternal_neonatal_deaths.ageGroupMaternalDeaths.age35_plus',
            'maternal_neonatal_deaths.indicators.total_maternal_deaths',
            'maternal_neonatal_deaths.indicators.maternal_deaths_audited',
            'maternal_neonatal_deaths.indicators.early_neonatal_deaths',
            'maternal_neonatal_deaths.indicators.late_neonatal_deaths',
            'maternal_neonatal_deaths.indicators.total_neonatal_deaths',
            'maternal_neonatal_deaths.indicators.post_neonatal_deaths',
            'maternal_neonatal_deaths.babyWeight6_10Days.below2_5kg',
            'maternal_neonatal_deaths.babyWeight6_10Days.atLeast2_5kg',
          ]),
          _buildSectionCard(context, '8. Type of Delivery & Postnatal',
              'type_delivery_postnatal', [
            'type_delivery_postnatal.typeOfDelivery.normal',
            'type_delivery_postnatal.typeOfDelivery.c_section',
            'type_delivery_postnatal.typeOfDelivery.vacuum',
            'type_delivery_postnatal.typeOfDelivery.forceps',
            'type_delivery_postnatal.typeOfDelivery.total',
            'type_delivery_postnatal.postnatalRegistrants.first_pnc_day1_2',
            'type_delivery_postnatal.postnatalRegistrants.first_pnc_day3_7',
            'type_delivery_postnatal.postnatalRegistrants.first_pnc_day8_plus',
            'type_delivery_postnatal.ageGroupPostnatalRegistrants.age10_14',
            'type_delivery_postnatal.ageGroupPostnatalRegistrants.age15_19',
            'type_delivery_postnatal.ageGroupPostnatalRegistrants.age20_24',
            'type_delivery_postnatal.ageGroupPostnatalRegistrants.age25_29',
            'type_delivery_postnatal.ageGroupPostnatalRegistrants.age30_34',
            'type_delivery_postnatal.ageGroupPostnatalRegistrants.age35_plus',
            'type_delivery_postnatal.additional.postpartum_fp_acceptors',
            'type_delivery_postnatal.additional.mother_infant_exclusive_bf_discharge',
            'type_delivery_postnatal.additional.ifa_given',
          ]),
          _buildSectionCard(context, '9. Site of Delivery & Male Involvement',
              'site_delivery_male_involvement', [
            'site_delivery_male_involvement.siteOfDelivery.tba',
            'site_delivery_male_involvement.siteOfDelivery.government_hc_hp',
            'site_delivery_male_involvement.siteOfDelivery.teaching_hospital',
            'site_delivery_male_involvement.siteOfDelivery.government_hospital',
            'site_delivery_male_involvement.siteOfDelivery.private_hospital',
            'site_delivery_male_involvement.siteOfDelivery.private_midwife',
            'site_delivery_male_involvement.siteOfDelivery.chag',
            'site_delivery_male_involvement.siteOfDelivery.quasi_government',
            'site_delivery_male_involvement.siteOfDelivery.mines',
            'site_delivery_male_involvement.maleInvolvement.anc',
            'site_delivery_male_involvement.maleInvolvement.delivery',
            'site_delivery_male_involvement.maleInvolvement.pnc',
            'site_delivery_male_involvement.maleInvolvement.fp',
            'site_delivery_male_involvement.maleInvolvement.cwc',
          ]),
          _buildSectionCard(
              context,
              '10. Birth Abnormalities & Newborn Complications',
              'birth_abnormalities_newborn_complications', [
            'birth_abnormalities_newborn_complications.birthAbnormalities.hare_lip_cleft_palate',
            'birth_abnormalities_newborn_complications.birthAbnormalities.anencephaly',
            'birth_abnormalities_newborn_complications.birthAbnormalities.talipes',
            'birth_abnormalities_newborn_complications.birthAbnormalities.hydrocephalus',
            'birth_abnormalities_newborn_complications.birthAbnormalities.undescended_testes',
            'birth_abnormalities_newborn_complications.birthAbnormalities.spina_bifida',
            'birth_abnormalities_newborn_complications.birthAbnormalities.exomphalos',
            'birth_abnormalities_newborn_complications.birthAbnormalities.down_s_syndrome',
            'birth_abnormalities_newborn_complications.birthAbnormalities.imperforate_anus',
            'birth_abnormalities_newborn_complications.birthAbnormalities.others',
            'birth_abnormalities_newborn_complications.newbornComplications.asphyxia',
            'birth_abnormalities_newborn_complications.newbornComplications.jaundice',
            'birth_abnormalities_newborn_complications.newbornComplications.sepsis_of_cord',
            'birth_abnormalities_newborn_complications.newbornComplications.ophthalmia_neonatorum',
            'birth_abnormalities_newborn_complications.newbornComplications.others',
          ]),
          _buildSectionCard(context, '11. Referrals', 'referrals', [
            'referrals.stages.antenatal_in',
            'referrals.stages.antenatal_out',
            'referrals.stages.labour_in',
            'referrals.stages.labour_out',
            'referrals.stages.postnatal_in',
            'referrals.stages.postnatal_out',
            'referrals.ageGroupForReferrals.age10_14',
            'referrals.ageGroupForReferrals.age15_19',
            'referrals.ageGroupForReferrals.age20_24',
            'referrals.ageGroupForReferrals.age25_29',
            'referrals.ageGroupForReferrals.age30_34',
            'referrals.ageGroupForReferrals.age35_plus',
          ]),
          _buildSectionCard(
              context, '12. Abortions / Post-abortion Care', 'abortions', [
            'abortions.type.elective',
            'abortions.type.spontaneous',
            'abortions.type.induced',
            'abortions.method.electric_manual_vacuum_aspiration',
            'abortions.method.d_and_c',
            'abortions.method.medical',
            'abortions.deathsFromPostAbortionComplications.deaths_post_abortion',
            'abortions.postAbortionComplications.haemorrhage',
            'abortions.postAbortionComplications.sepsis',
            'abortions.postAbortionComplications.perforations',
            'abortions.postAbortionFamilyPlanning.counselled',
            'abortions.postAbortionFamilyPlanning.acceptors',
            'abortions.ageGroupMothers.age10_14',
            'abortions.ageGroupMothers.age15_19',
            'abortions.ageGroupMothers.age20_24',
            'abortions.ageGroupMothers.age25_29',
            'abortions.ageGroupMothers.age30_34',
            'abortions.ageGroupMothers.age35_plus',
          ]),
        ],
      ),
    );
  }

  Widget _buildFormHeader(BuildContext context) {
    final meta = snapshot.facilityMetadataSnapshot;
    final cap = snapshot.capabilitySnapshot;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'GHANA HEALTH SERVICE\nMONTHLY MIDWIVES RETURNS (FORM A)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.blue.shade300),
                  ),
                  child: Text(
                    'STATUS: ${snapshot.workflowStatus.toUpperCase()}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                Text('Facility: ${meta.facilityName}'),
                Text('District: ${meta.district}'),
                Text('Region: ${meta.region}'),
                Text('Month: ${snapshot.month} / ${snapshot.year}'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Capabilities: Conduct Delivery: ${cap.conductDelivery == true ? "YES" : "NO"} · '
              'EMONC: ${cap.emoncService.toUpperCase()} · PMTCT: ${cap.pmtct == true ? "YES" : "NO"} · '
              'EID: ${cap.eidServices == true ? "YES" : "NO"} · Blood Transfusion: ${cap.bloodTransfusionServices == true ? "YES" : "NO"}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context,
    String title,
    String sectionId,
    List<String> indicatorKeys,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text('${indicatorKeys.length} indicators'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(4),
                1: FixedColumnWidth(70),
                2: FixedColumnWidth(120),
                3: FixedColumnWidth(70),
              },
              border: TableBorder(
                horizontalInside: BorderSide(color: Colors.grey.shade200),
              ),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade100),
                  children: const [
                    Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Indicator',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Value',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Status',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Sources',
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
                for (final key in indicatorKeys) _buildIndicatorRow(key),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildIndicatorRow(String key) {
    final ind = snapshot.indicatorValues[key] ??
        const FormAIndicatorValue(state: 'missing', value: null);
    final label = _prettyLabel(key);

    Widget statusBadge;
    switch (ind.state) {
      case 'calculated':
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(4)),
          child: Text('Calculated',
              style: TextStyle(color: Colors.green.shade800, fontSize: 11)),
        );
        break;
      case 'confirmed_zero':
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4)),
          child: Text('Zero (0)',
              style: TextStyle(color: Colors.grey.shade800, fontSize: 11)),
        );
        break;
      case 'not_applicable':
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(4)),
          child: Text('N/A',
              style: TextStyle(color: Colors.amber.shade900, fontSize: 11)),
        );
        break;
      default:
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(4)),
          child: Text('Missing',
              style: TextStyle(color: Colors.red.shade800, fontSize: 11)),
        );
    }

    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Text(label, style: const TextStyle(fontSize: 13)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Text(
            // Printed monthly returns use zero for a cell with no recorded
            // service value.  The indicator state remains visible alongside
            // it, preserving the distinction between zero, N/A and missing
            // source evidence for review and audit.
            '${ind.value ?? 0}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: statusBadge,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Text(
            '${ind.sourceEventIds.length}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ),
      ],
    );
  }

  String _prettyLabel(String key) {
    final parts = key.split('.');
    final last = parts.last;
    return last
        .replaceAll('_', ' ')
        .replaceAll('plus', '+')
        .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]!.toUpperCase());
  }
}
