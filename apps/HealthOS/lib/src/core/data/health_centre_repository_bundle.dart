import 'package:gs_patient_identity/gs_patient_identity.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import '../domain/facility.dart';
import '../domain/worker.dart';
import '../domain/report_draft.dart';
import '../../features/patients/domain/patient.dart';
import '../../features/opd/domain/encounter.dart';
import '../../features/diagnostics/domain/diagnostics.dart';
import '../../features/maternal/domain/maternal.dart';
import '../../features/child_health/domain/child_health.dart';
import '../../features/child_health/domain/epi_management.dart';
import '../../features/family_planning/domain/family_planning.dart';
import '../../features/screening/domain/screening.dart';
import '../../features/stores/domain/inventory.dart';
import '../../features/nhis/domain/claims.dart';
import '../../features/exchange/domain/exchange_bundle.dart';
import '../../features/referrals/domain/referral.dart';
import '../../features/appointments/domain/appointment.dart';
import '../../features/finance/domain/finance.dart';

abstract interface class FacilityRepository {
  Future<Facility?> getFacility();
  Future<Facility> saveFacility(Facility facility);
}

abstract interface class WorkerRepository {
  Future<List<Worker>> getWorkers();
  Future<Worker?> getActiveWorker();
  Future<Worker?> authenticate(String username, String pin);
  Future<void> setActiveWorker(Worker? worker);
  Future<Worker> saveWorker(Worker worker);
}

abstract interface class PatientRepository {
  Future<List<Patient>> getPatients({String? query});
  Future<Patient?> getPatientById(String id);
  Future<Patient> registerPatient(Patient patient);
  Future<Patient?> findDuplicate(String fullName, String dateOfBirth);
  Future<List<MpiMatchCandidate>> matchCandidates({
    String? nationalId,
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  });
}

abstract interface class EncounterRepository {
  Future<List<Encounter>> getEncounters({String? patientId});
  Future<Encounter?> getEncounterById(String id);
  Future<Encounter> saveEncounter(Encounter encounter);
}

abstract interface class DiagnosticsRepository {
  Future<List<DiagnosticOrder>> getOrders({String? status, String? patientId});
  Future<DiagnosticOrder?> getOrderById(String id);
  Future<DiagnosticOrder> saveOrder(DiagnosticOrder order);
  Future<DiagnosticOrder> updateOrderStatus(
    String orderId,
    LabOrderStatus status, {
    String? accessionNumber,
    DateTime? collectedAt,
  });
  Future<List<DiagnosticResult>> getResults({String? patientId});
  Future<DiagnosticResult?> getResultByOrderId(String orderId);
  Future<DiagnosticResult> saveResult(DiagnosticResult result);
  Future<DiagnosticResult> verifyResult(String resultId, String verifierName);
}

abstract interface class ReferralRepository {
  Future<List<ClinicalReferral>> getReferrals();
  Future<ClinicalReferral> saveReferral(ClinicalReferral referral);
}

abstract interface class AppointmentRepository {
  Future<List<ClinicalAppointment>> getAppointments();
  Future<ClinicalAppointment> saveAppointment(ClinicalAppointment appointment);
}

abstract interface class MaternalRepository {
  Future<List<PregnancyRecord>> getPregnancies({String? patientId});
  Future<PregnancyRecord> savePregnancy(PregnancyRecord pregnancy);
  Future<List<AncVisit>> getAncVisits({String? pregnancyId});
  Future<AncVisit> recordAncVisit(AncVisit visit);
  Future<List<PncVisit>> getPncVisits({String? pregnancyId});
  Future<PncVisit> recordPncVisit(PncVisit visit);
  Future<List<DeliveryRecord>> getDeliveries({String? pregnancyId});
  Future<DeliveryRecord> recordDelivery(DeliveryRecord delivery);
}

abstract interface class ChildHealthRepository {
  Future<List<ChildHealthRecord>> getChildRecords({String? patientId});
  Future<ChildHealthRecord> recordChildVisit(ChildHealthRecord record);
  Future<List<VaccineDose>> getVaccineDoses({String? patientId});
  Future<VaccineDose> recordVaccineDose(VaccineDose dose);
  Future<List<EpiAnnualTargets>> getEpiAnnualTargets({int? year});
  Future<EpiAnnualTargets> saveEpiAnnualTargets(EpiAnnualTargets targets);
  Future<List<EpiSessionPlan>> getEpiSessionPlans({String? month});
  Future<EpiSessionPlan> saveEpiSessionPlan(EpiSessionPlan plan);
  Future<List<EpiSessionExecution>> getEpiSessionExecutions({String? month});
  Future<EpiSessionExecution> recordEpiSessionExecution(
    EpiSessionExecution execution,
  );
}

abstract interface class FamilyPlanningRepository {
  Future<List<FpClientRecord>> getFpRecords({String? patientId});
  Future<FpClientRecord> recordFpVisit(FpClientRecord record);
}

abstract interface class ScreeningRepository {
  Future<List<TbScreeningRecord>> getTbScreenings({String? patientId});
  Future<TbScreeningRecord> recordTbScreening(TbScreeningRecord record);
  Future<List<HtcRecord>> getHtcRecords({String? patientId});
  Future<HtcRecord> recordHtcTest(HtcRecord record);
  Future<List<SyphilisTestRecord>> getSyphilisTests({String? patientId});
  Future<SyphilisTestRecord> recordSyphilisTest(SyphilisTestRecord record);
}

abstract interface class InventoryRepository {
  Future<List<StockItem>> getStockItems();
  Future<List<StockBatch>> getStockBatches({String? itemId});
  Future<StockItem> saveStockItem(StockItem item);
  Future<bool> deleteStockItem(String itemId);
  Future<void> seedStandardFormulary();
  Future<int> seedCommodityGroups({
    required Set<String> groupIds,
    bool includeBatches = true,
  });
  Future<StockBatch> receiveStock({
    required StockItem item,
    required String batchNumber,
    required String expiryDate,
    required int quantity,
    required String workerId,
  });
  Future<List<FefoAllocation>> dispenseStock({
    required String itemId,
    required int quantity,
    required String workerId,
    String? encounterId,
    String? patientId,
    required String idempotencyKey,
  });
}

abstract interface class FinanceRepository {
  Future<List<FinanceTransaction>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    FinanceType? type,
  });
  Future<FinanceTransaction> recordTransaction(FinanceTransaction transaction);
  Future<FinanceSummary> getSummary();
  Future<String> exportTransactionsCsv();
}

abstract interface class NhisClaimsRepository {
  Future<List<NhisClaimDraft>> getClaimDrafts();
  Future<String> exportClaimLineListCsv();
  Future<String> exportClaimLineListXml({bool validatedOnly = true});
  Future<NhisClaimDraft> generateClaimDraft(
    Encounter encounter,
    Patient patient, {
    List<DiagnosticOrder>? labOrders,
  });
  Future<NhisClaimDraft> saveClaimDraft(NhisClaimDraft draft);
  Future<int> scanAndGenerateDraftsFromEncounters();
}

abstract interface class ReportRepository {
  Future<ReportDraft> generateOpdReport(String period, String workerId);
  Future<ReportDraft> generateMaternalReport(String period, String workerId);
  Future<ReportDraft> generateEpiReport(String period, String workerId);
  Future<ReportDraft> generateNutritionReport(String period, String workerId);
  Future<ReportDraft> generateFpReport(String period, String workerId);
  Future<ReportDraft> generateMalariaReport(String period, String workerId);
  Future<ReportDraft> generateLabReport(String period, String workerId);
  Future<ReportDraft> generateChoReport(String period, String workerId);
  Future<ReportDraft> generateNtdReport(String period, String workerId);
  Future<ReportDraft> generateFpFormB2Report(String period, String workerId);
  Future<ReportDraft> generateHpReport(String period, String workerId);
  Future<ReportDraft> generateHtcReport(String period, String workerId);
}

abstract interface class ExchangeRepository {
  Future<ClinicOSExchangeBundle> exportClinicOSBundle({
    Set<String>? enabledModules,
  });
  Future<int> importClinicOSBundle(ClinicOSExchangeBundle bundle);
  Future<String> exportEncryptedBundle({
    String? exchangePassphrase,
    Set<String>? enabledModules,
  });
  Future<MergeSummary> importEncryptedBundle(
    String encryptedEnvelopeJson, {
    String? exchangePassphrase,
  });
}

abstract interface class HealthCentreRepositoryBundle {
  FacilityRepository get facility;
  WorkerRepository get workers;
  PatientRepository get patients;
  EncounterRepository get encounters;
  DiagnosticsRepository get diagnostics;
  ReferralRepository get referrals;
  AppointmentRepository get appointments;
  MaternalRepository get maternal;
  ChildHealthRepository get childHealth;
  FamilyPlanningRepository get familyPlanning;
  ScreeningRepository get screening;
  InventoryRepository get inventory;
  FinanceRepository get finance;
  NhisClaimsRepository get nhisClaims;
  ReportRepository get reports;
  ExchangeRepository get exchange;

  Future<void> reload();
  Future<void> seedEvaluationData();
  Future<void> clearAll();
}
