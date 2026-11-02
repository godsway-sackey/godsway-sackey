import 'package:flutter/material.dart';

/// Represents a module or add-on capability within any Godsway Sackey application.
class AppModuleDef {
  final String id;
  final String appId;
  final String title;
  final String description;
  final String group; // 'Commercial', 'Optional', 'Community'
  final int pricePesewas; // Stored in integer GHS pesewas (100 pesewas = GH₵ 1.00)
  final bool requiresFacilityAuth;

  int get annualPricePesewas => pricePesewas;

  const AppModuleDef({
    required this.id,
    required this.appId,
    required this.title,
    required this.description,
    this.group = 'Optional',
    this.pricePesewas = 0,
    this.requiresFacilityAuth = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'app_id': appId,
        'title': title,
        'description': description,
        'group': group,
        'price_pesewas': pricePesewas,
        'clinicalAuthorization': requiresFacilityAuth,
      };

  factory AppModuleDef.fromMap(Map<String, dynamic> m) => AppModuleDef(
        id: m['id']?.toString() ?? 'module',
        appId: m['app_id']?.toString() ?? 'healthos',
        title: m['title']?.toString() ?? 'Module',
        description: m['description']?.toString() ?? '',
        group: m['group']?.toString() ?? 'Optional',
        pricePesewas: (m['price_pesewas'] as int?) ?? 150000,
        requiresFacilityAuth: m['clinicalAuthorization'] == true,
      );
}

/// Universal definition of an application in the Godsway Sackey portfolio.
class PortfolioAppDef {
  final String id;
  final String name;
  final String tagline;
  final String domain;
  final String commercialModel;
  final bool isCommercialSale;
  final int baseLicensePesewas;
  final IconData icon;
  final Color accentColor;
  final List<String> editions;
  final List<AppModuleDef> modules;

  int get baseAnnualPesewas => baseLicensePesewas;

  const PortfolioAppDef({
    required this.id,
    required this.name,
    required this.tagline,
    required this.domain,
    required this.commercialModel,
    required this.isCommercialSale,
    required this.baseLicensePesewas,
    required this.icon,
    required this.accentColor,
    required this.editions,
    required this.modules,
  });

  static const List<PortfolioAppDef> catalog = [
    PortfolioAppDef(
      id: 'healthos',
      name: 'HealthOS',
      tagline: 'Modular Clinical Operating System (Free Core + Licensable Service Groups)',
      domain: 'products.godsway-sackey.org/healthos',
      commercialModel: 'Free Core + Modular Clinical Groups',
      isCommercialSale: true,
      baseLicensePesewas: 0, // Core is free by default; clinical groups are licensed individually or in bundles
      icon: Icons.local_hospital_outlined,
      accentColor: Color(0xFF1D1D1F),
      editions: [
        'Free Core Edition (Registration, Referrals, Appointments, Setup)',
        'Primary Care Bundle (Core + OPD, Maternal, Child, Community)',
        'Comprehensive Hospital Suite (All 8 Clinical Groups)',
        'Custom Module Group Selection',
      ],
      modules: [
        AppModuleDef(
          id: 'healthos_core_free',
          appId: 'healthos',
          title: 'Core Facility Suite (Free by Default)',
          description: 'Patient Registration, Referral, Appointment, Facility Management & Setup, and Settings — always free on download.',
          group: 'Core (Free)',
          pricePesewas: 0,
        ),
        AppModuleDef(
          id: 'healthos_opd',
          appId: 'healthos',
          title: 'OPD (Outpatient Department) Group',
          description: 'OPD Triage, Vitals, Consultation, Diagnostics & Prescriptions — includes FREE OPD Standard Register & OPD Morbidity Reports.',
          group: 'Clinical Group',
          pricePesewas: 150000,
          requiresFacilityAuth: true,
        ),
        AppModuleDef(
          id: 'healthos_maternal',
          appId: 'healthos',
          title: 'Maternal Health Group',
          description: 'Antenatal (ANC), Delivery/Labour, Postnatal (PNC) & Family Planning — includes FREE Maternal Standard Registers & Monthly Midwives Returns (Form A).',
          group: 'Clinical Group',
          pricePesewas: 150000,
          requiresFacilityAuth: true,
        ),
        AppModuleDef(
          id: 'healthos_child',
          appId: 'healthos',
          title: 'Child Health Group',
          description: 'Child Welfare Clinic (CWC), EPI Immunization, Growth Monitoring & Nutrition — includes FREE Child Health Standard Register & CWC/EPI Reports.',
          group: 'Clinical Group',
          pricePesewas: 120000,
          requiresFacilityAuth: true,
        ),
        AppModuleDef(
          id: 'healthos_community',
          appId: 'healthos',
          title: 'Community Health Group',
          description: 'CHPS Home Visits, Household Profiling, Community Outreach & Health Promotion — includes FREE Community Standard Registers & CHO Reports.',
          group: 'Clinical Group',
          pricePesewas: 120000,
        ),
        AppModuleDef(
          id: 'healthos_hiv',
          appId: 'healthos',
          title: 'HIV Services (HTS & ART) Group',
          description: 'HIV Testing Services (HTS), PrEP/PEP, ART Cohort & Viral Load Management — includes FREE HTS/ART Standard Registers & Statutory Reports.',
          group: 'Clinical Group',
          pricePesewas: 140000,
          requiresFacilityAuth: true,
        ),
        AppModuleDef(
          id: 'healthos_tb',
          appId: 'healthos',
          title: 'TB (Tuberculosis) Control Group',
          description: 'Presumptive TB Screening, Sputum/GeneXpert Lab Tracking & DOTS Treatment — includes FREE TB Standard Register & Quarterly Case Reports.',
          group: 'Clinical Group',
          pricePesewas: 120000,
          requiresFacilityAuth: true,
        ),
        AppModuleDef(
          id: 'healthos_nhis',
          appId: 'healthos',
          title: 'NHIS Claims & G-DRG Group',
          description: 'NHIS Eligibility Check, G-DRG Tariff Vetting, Claim Bundling & XML/CSV Export — includes FREE Claims Register & Reconciliation Reports.',
          group: 'Clinical Group',
          pricePesewas: 180000,
          requiresFacilityAuth: true,
        ),
        AppModuleDef(
          id: 'healthos_analytics',
          appId: 'healthos',
          title: 'Advanced Analytics & Surveillance Group',
          description: 'Cross-register Cohort Analytics, Disease Surveillance Trends, Executive KPIs & Custom Line-List Exports.',
          group: 'Clinical Group',
          pricePesewas: 160000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'emr',
      name: 'EMR',
      tagline: 'CHPS & Primary Care Electronic Medical Records',
      domain: 'emr.godsway-sackey.org',
      commercialModel: 'Community Core + Paid Extensions',
      isCommercialSale: false,
      baseLicensePesewas: 0,
      icon: Icons.medical_information_outlined,
      accentColor: Color(0xFFE11D48),
      editions: [
        'Community Free Edition',
        'District Sponsored Plus',
      ],
      modules: [
        AppModuleDef(
          id: 'emr_opd_core',
          appId: 'emr',
          title: 'OPD, Maternal & CHPS Registers',
          description: 'Core patient registration (13-char ID) and routine outpatient registers.',
          group: 'Community',
          pricePesewas: 0,
        ),
        AppModuleDef(
          id: 'emr_nhis_export',
          appId: 'emr',
          title: 'EMR NHIS Claim Pack',
          description: 'NHIS claim preparation and monthly CSV export for health centres.',
          group: 'Optional',
          pricePesewas: 120000,
        ),
        AppModuleDef(
          id: 'emr_district_sync',
          appId: 'emr',
          title: 'District Supervisory Rollup & Cloud Backup',
          description: 'Encrypted cloud backup and district supervisor reporting.',
          group: 'Optional',
          pricePesewas: 95000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'store',
      name: 'Store',
      tagline: 'Fast Point-of-Sale, Inventory & Credit Ledger',
      domain: 'store.godsway-sackey.org',
      commercialModel: 'Starter Free + Merchant Pro',
      isCommercialSale: false,
      baseLicensePesewas: 120000,
      icon: Icons.storefront_outlined,
      accentColor: Color(0xFF10B981),
      editions: [
        'Community Starter',
        'Merchant Pro',
        'Multi-Branch Retail',
      ],
      modules: [
        AppModuleDef(
          id: 'store_pos_core',
          appId: 'store',
          title: 'Cashier POS & Stock Book',
          description: 'Core checkout, stock count, and customer credit book.',
          group: 'Community',
          pricePesewas: 0,
        ),
        AppModuleDef(
          id: 'store_multi_branch',
          appId: 'store',
          title: 'Multi-Cashier & Branch Sync',
          description: 'Synchronize inventory and sales across multiple shop terminals.',
          group: 'Optional',
          pricePesewas: 120000,
        ),
        AppModuleDef(
          id: 'store_supplier_analytics',
          appId: 'store',
          title: 'Profit Margin & Supplier Audit Pack',
          description: 'Automated profit/loss statements, low-stock alerts, and receipt branding.',
          group: 'Optional',
          pricePesewas: 80000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'church',
      name: 'Church',
      tagline: 'Member, Visitor, Attendance & Integer Cashbook',
      domain: 'church.godsway-sackey.org',
      commercialModel: 'Community Free + Parish Plus',
      isCommercialSale: false,
      baseLicensePesewas: 90000,
      icon: Icons.church_outlined,
      accentColor: Color(0xFF7C3AED),
      editions: [
        'Community Free',
        'Parish Plus',
        'Diocese / Headquarter Network',
      ],
      modules: [
        AppModuleDef(
          id: 'church_core',
          appId: 'church',
          title: 'People, Attendance & Cashbook',
          description: 'Core congregation directory, meeting check-in, and integer pesewa ledger.',
          group: 'Community',
          pricePesewas: 0,
        ),
        AppModuleDef(
          id: 'church_sms_followup',
          appId: 'church',
          title: 'Automated Visitor SMS & Welfare Pack',
          description: 'Bulk SMS reminders, welfare fund tracking, and annual donor statements.',
          group: 'Optional',
          pricePesewas: 90000,
        ),
        AppModuleDef(
          id: 'church_encrypted_backup',
          appId: 'church',
          title: 'Managed Encrypted Congregation Backup',
          description: 'Off-site encrypted backup and multi-elder audit logs.',
          group: 'Optional',
          pricePesewas: 75000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'qualicode',
      name: 'QualiCode',
      tagline: 'Qualitative Research & Survey Codebook Studio',
      domain: 'qualicode.godsway-sackey.org',
      commercialModel: 'Academic Free + Research Lab Pro',
      isCommercialSale: false,
      baseLicensePesewas: 150000,
      icon: Icons.psychology_outlined,
      accentColor: Color(0xFF2563EB),
      editions: [
        'Individual Researcher',
        'Research Lab Pro',
        'Institutional Consortium',
      ],
      modules: [
        AppModuleDef(
          id: 'qualicode_intercoder',
          appId: 'qualicode',
          title: 'Multi-Coder Inter-Rater Reliability Pack',
          description: 'Team codebook merging, Cohen Kappa scoring, and IRB audit export.',
          group: 'Optional',
          pricePesewas: 150000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'extract',
      name: 'Extract',
      tagline: 'Document Metadata & Structured Record Extraction',
      domain: 'extract.godsway-sackey.org',
      commercialModel: 'Standard Free + Enterprise Batch',
      isCommercialSale: false,
      baseLicensePesewas: 140000,
      icon: Icons.document_scanner_outlined,
      accentColor: Color(0xFFD97706),
      editions: [
        'Standard Edition',
        'Enterprise Batch Pipeline',
      ],
      modules: [
        AppModuleDef(
          id: 'extract_batch_templates',
          appId: 'extract',
          title: 'Custom Schema & Bulk Export Engine',
          description: 'High-volume field templates, validation rules, and automated CSV/JSON pipelines.',
          group: 'Optional',
          pricePesewas: 140000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'wealth',
      name: 'Wealth',
      tagline: 'SmartSusu & Personal Pension Wealth Planner',
      domain: 'wealth.godsway-sackey.org',
      commercialModel: 'Public Free + Trustee Partner White-Label',
      isCommercialSale: false,
      baseLicensePesewas: 250000,
      icon: Icons.trending_up_rounded,
      accentColor: Color(0xFF4F46E5),
      editions: [
        'Public Planner',
        'Licensed Trustee Partner',
        'Susu Collector Network',
      ],
      modules: [
        AppModuleDef(
          id: 'wealth_trustee_crm',
          appId: 'wealth',
          title: 'Trustee Lead Capture & USSD Onboarding',
          description: 'Custom pension trustee branding, direct MoMo USSD shortcode routing, and advisor leads.',
          group: 'Optional',
          pricePesewas: 250000,
        ),
      ],
    ),
    PortfolioAppDef(
      id: 'myhealth',
      name: 'myHealth',
      tagline: 'Personal Health Vault, Maternal Companion & Medication Tracker',
      domain: 'myhealth.godsway-sackey.org',
      commercialModel: 'Citizen Free + Family & Clinic Companion Plus',
      isCommercialSale: false,
      baseLicensePesewas: 60000,
      icon: Icons.favorite_border_rounded,
      accentColor: Color(0xFF0D9488),
      editions: [
        'Personal Free Vault',
        'Family Plus',
        'Clinic Patient Companion',
      ],
      modules: [
        AppModuleDef(
          id: 'myhealth_core_vault',
          appId: 'myhealth',
          title: 'Personal Vitals, Maternal & Immunization Vault',
          description: 'Offline personal health records, ANC/child immunization schedule, and medication reminders.',
          group: 'Community',
          pricePesewas: 0,
        ),
        AppModuleDef(
          id: 'myhealth_clinic_sync',
          appId: 'myhealth',
          title: 'Clinic Visit QR Sync & Encrypted Family Backup',
          description: 'Portable QR encounter summary exchange with HealthOS/EMR clinics and encrypted cloud backup.',
          group: 'Optional',
          pricePesewas: 60000,
        ),
      ],
    ),
  ];

  static PortfolioAppDef byId(String id) {
    return catalog.firstWhere(
      (a) => a.id == id.toLowerCase(),
      orElse: () => catalog.first,
    );
  }
}

/// Logged CRM activity or follow-up note with a client/facility.
class CrmInteraction {
  final String id;
  final String timestamp;
  final String channel; // 'WhatsApp', 'Phone Call', 'Onsite Demo', 'License Issued', 'Email'
  final String summary;

  const CrmInteraction({
    required this.id,
    required this.timestamp,
    required this.channel,
    required this.summary,
  });
}

/// Formats integer pesewas into human-readable GH₵ currency (`AGENTS.md` Rule 10).
String formatGhsPesewas(int pesewas) {
  final negative = pesewas < 0;
  final abs = pesewas.abs();
  final cedis = abs ~/ 100;
  final rem = (abs % 100).toString().padLeft(2, '0');
  final cedisStr = cedis.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );
  return '${negative ? '-' : ''}GH₵ $cedisStr.$rem';
}
