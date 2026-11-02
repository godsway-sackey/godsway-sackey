import 'package:flutter_test/flutter_test.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:gs_healthos_rch/gs_healthos_rch.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/healthos_backup_manager.dart';
import 'package:health_centre_app/src/core/domain/facility.dart' as local_fac;
import 'package:health_centre_app/src/core/domain/worker.dart' as local_worker;
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/src/features/maternal/domain/maternal.dart';
import 'package:health_centre_app/src/features/child_health/domain/child_health.dart';
import 'package:health_centre_app/src/features/family_planning/domain/family_planning.dart';
import 'package:health_centre_app/src/features/stores/domain/inventory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CHPS Practical Training Acceptance Test — End-to-End Facility Lifecycle', () {
    late HealthCentreLocalStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = HealthCentreLocalStore.instance;
      await store.init();
      await store.clearAll();
      await OnboardingService.instance.init();
      await OnboardingService.instance.logout();
    });

    test('Step 1: Clean Workstation & CHPS Facility Enrollment', () async {
      // 1. Initial State: No facility, no workers
      expect(await store.facility.getFacility(), isNull);
      expect((await store.workers.getWorkers()), isEmpty);

      // 2. Register CHPS Facility Profile
      const chpsFacility = OnboardingFacility(
        id: 'fac-anyanui-chps',
        name: 'Anyanui CHPS Compound',
        identifier: 'VR-ANL-CHPS-04',
        tier: FacilityTier.chpsCompound,
        region: 'Volta',
        district: 'Anloga',
        subdistrict: 'Anyanui',
        communityOrTown: 'Anyanui Central',
        contactPhone: '0244001122',
        contactEmail: 'anyanui.chps@ghs.gov.gh',
        isOnboarded: true,
      );

      const adminCHO = StaffMember(
        id: 'cho-faustina',
        name: 'Sister Faustina Mensah',
        username: 'fmensah',
        pin: '246810',
        professionalRole: 'Community Health Officer (In-Charge)',
        permissions: {'*'},
        isActive: true,
        isInitialAdmin: true,
      );

      // Configure CHPS authorized services (Default CHPS has basic services, ART restricted)
      final chpsCapabilities = ServiceCapabilityCatalog.defaultCapabilitiesFor(FacilityTier.chpsCompound);
      expect(chpsCapabilities.contains(ServiceCapability.opd), isTrue);
      expect(chpsCapabilities.contains(ServiceCapability.anc), isTrue);
      expect(chpsCapabilities.contains(ServiceCapability.art), isFalse); // ART restricted without special accreditation

      // For a standard CHPS compound, in-charge customizes capabilities (e.g. delivery non-conducted)
      final configuredCapabilities = Set<ServiceCapability>.from(chpsCapabilities)
        ..remove(ServiceCapability.delivery);

      await OnboardingService.instance.completeOnboarding(OnboardingState(
        facility: chpsFacility,
        initialAdmin: adminCHO,
        enabledServices: configuredCapabilities,
      ));

      // Save to local clinical store
      final localFac = local_fac.Facility(
        id: chpsFacility.id,
        name: chpsFacility.name,
        region: chpsFacility.region,
        district: chpsFacility.district,
        subdistrict: chpsFacility.subdistrict,
        community: chpsFacility.communityOrTown,
        facilityType: 'CHPS',
        ownership: 'Government (GHS)',
        capabilities: const local_fac.FacilityCapabilities(
          opd: true,
          diagnostics: false,
          anc: true,
          pnc: true,
          cwc: true,
          immunisation: true,
          familyPlanning: true,
          authorisedDelivery: false,
          observationBeds: true,
          nhisClaims: true,
        ),
        createdAt: DateTime.now(),
      );
      await store.facility.saveFacility(localFac);

      // Save initial admin CHO to store
      final localAdmin = local_worker.Worker(
        id: adminCHO.id,
        displayName: adminCHO.name,
        username: adminCHO.username,
        pinHash: local_worker.Worker.hashPin(adminCHO.pin),
        role: adminCHO.professionalRole,
        permissions: const [
          local_worker.WorkerPermission.facilityManage,
          local_worker.WorkerPermission.patientRead,
          local_worker.WorkerPermission.patientWrite,
          local_worker.WorkerPermission.encounterWrite,
          local_worker.WorkerPermission.maternalWrite,
          local_worker.WorkerPermission.childHealthWrite,
          local_worker.WorkerPermission.screeningWrite,
          local_worker.WorkerPermission.stockManage,
          local_worker.WorkerPermission.stockDispense,
          local_worker.WorkerPermission.reportsRead,
        ],
      );
      await store.workers.saveWorker(localAdmin);

      // Verify facility persisted
      final savedFac = await store.facility.getFacility();
      expect(savedFac, isNotNull);
      expect(savedFac!.name, equals('Anyanui CHPS Compound'));
      expect(savedFac.subdistrict, equals('Anyanui'));
      expect(savedFac.community, equals('Anyanui Central'));
      expect(savedFac.capabilities.authorisedDelivery, isFalse);

      // 3. Staff Enrolment: Midwife and CHO
      const staffMidwife = StaffMember(
        id: 'midwife-esi',
        name: 'Esi Boateng',
        username: 'eboateng',
        pin: '135790',
        professionalRole: 'Staff Midwife',
        permissions: {'patient.read', 'patient.write', 'anc.access', 'pnc.access', 'fp.access'},
      );
      await OnboardingService.instance.addStaffMember(staffMidwife, requester: adminCHO);
      await store.workers.saveWorker(local_worker.Worker(
        id: staffMidwife.id,
        displayName: staffMidwife.name,
        username: staffMidwife.username,
        pinHash: local_worker.Worker.hashPin(staffMidwife.pin),
        role: staffMidwife.professionalRole,
        permissions: const [
          local_worker.WorkerPermission.patientRead,
          local_worker.WorkerPermission.patientWrite,
          local_worker.WorkerPermission.maternalWrite,
          local_worker.WorkerPermission.reportsRead,
        ],
      ));

      final allStaff = await store.workers.getWorkers();
      expect(allStaff.length, equals(2));
      expect(allStaff.any((w) => w.username == 'eboateng'), isTrue);

      // 4. Session Lock & Offline PIN Unlock
      await store.workers.setActiveWorker(localAdmin);
      expect((await store.workers.getActiveWorker())?.username, equals('fmensah'));

      // Simulate station lock
      await store.workers.setActiveWorker(null);
      expect(await store.workers.getActiveWorker(), isNull);

      // Unlock station offline with PIN
      final candidate = allStaff.firstWhere((w) => w.username == 'fmensah');
      expect(candidate.verifyPin('246810'), isTrue);
      await store.workers.setActiveWorker(candidate);
      expect((await store.workers.getActiveWorker())?.username, equals('fmensah'));
    });

    test('Step 2: Full Clinical CHPS Workflows & Reporting Aggregation', () async {
      // Setup Anyanui CHPS Baseline
      final fac = local_fac.Facility(
        id: 'fac-anyanui-chps',
        name: 'Anyanui CHPS Compound',
        region: 'Volta',
        district: 'Anloga',
        subdistrict: 'Anyanui',
        community: 'Anyanui Central',
        facilityType: 'CHPS',
        capabilities: const local_fac.FacilityCapabilities(
          opd: true, diagnostics: false, anc: true, pnc: true, cwc: true,
          immunisation: true, familyPlanning: true, authorisedDelivery: false,
          observationBeds: true, nhisClaims: true,
        ),
        createdAt: DateTime.now(),
      );
      await store.facility.saveFacility(fac);
      final worker = local_worker.Worker(
        id: 'cho-faustina',
        displayName: 'Sister Faustina',
        username: 'fmensah',
        pinHash: local_worker.Worker.hashPin('246810'),
        role: 'CHO In-Charge',
        permissions: const [
          local_worker.WorkerPermission.facilityManage,
          local_worker.WorkerPermission.patientRead,
          local_worker.WorkerPermission.patientWrite,
          local_worker.WorkerPermission.encounterWrite,
          local_worker.WorkerPermission.maternalWrite,
          local_worker.WorkerPermission.childHealthWrite,
          local_worker.WorkerPermission.screeningWrite,
          local_worker.WorkerPermission.stockManage,
          local_worker.WorkerPermission.stockDispense,
          local_worker.WorkerPermission.reportsRead,
        ],
      );
      await store.workers.saveWorker(worker);
      await store.workers.setActiveWorker(worker);

      // --- WORKFLOW 1: OPD Triage & Consultation ---
      final opdPatient = Patient(
        id: 'pt-opd-001',
        folderNumber: 'ANY/2026/001',
        fullName: 'Akosua Mansah',
        dateOfBirth: '1998-04-12',
        sex: 'Female',
        community: 'Anyanui Central',
        education: 'JHS / Middle School',
        occupation: 'Trader / Farmer',
        sponsorType: 'NHIS',
        nhisNumber: 'NHIS-VR-882190',
        createdAt: DateTime(2026, 10, 5),
        createdBy: worker.id,
      );
      await store.patients.registerPatient(opdPatient);

      final opdEncounter = Encounter(
        id: 'enc-opd-001',
        patientId: opdPatient.id,
        startedAt: DateTime(2026, 10, 5, 8, 30),
        completedAt: DateTime(2026, 10, 5, 8, 55),
        workerId: worker.id,
        chiefComplaint: 'High fever, body aches and chills for 2 days',
        assessment: 'Uncomplicated Plasmodium falciparum malaria',
        diagnosis: 'Uncomplicated Malaria',
        icd10Code: 'B54',
        treatment: 'Artemether-Lumefantrine 20/120mg tabs 4 stat, then 4 at 8h, then 4 bd x 2 days; Paracetamol 500mg tabs 2 tds x 3 days',
        outcome: 'COMPLETED',
      );
      await store.encounters.saveEncounter(opdEncounter);

      // Verify OPD encounter saved
      final savedEncounters = await store.encounters.getEncounters(patientId: opdPatient.id);
      expect(savedEncounters.length, equals(1));
      expect(savedEncounters.first.icd10Code, equals('B54'));

      // --- WORKFLOW 2: Maternal Health (ANC & PNC) ---
      final ancPatient = Patient(
        id: 'pt-anc-001',
        folderNumber: 'ANY/2026/002',
        fullName: 'Ama Serwaa',
        dateOfBirth: '2002-08-20',
        sex: 'Female',
        community: 'Atorkor',
        education: 'SHS / Secondary',
        occupation: 'Seamstress',
        sponsorType: 'NHIS',
        createdAt: DateTime(2026, 10, 6),
        createdBy: worker.id,
      );
      await store.patients.registerPatient(ancPatient);

      final pregnancy = PregnancyRecord(
        id: 'preg-001',
        patientId: ancPatient.id,
        registeredDate: DateTime(2026, 10, 6),
        lmpDate: '2026-06-30',
        eddDate: '2027-04-06',
        gravida: 2,
        parity: 1,
        livingChildren: 1,
        registrationGestationalAgeWeeks: 14,
        bookingWeightKg: 64.0,
      );
      await store.maternal.savePregnancy(pregnancy);

      final ancVisit1 = AncVisit(
        id: 'anc-visit-001',
        pregnancyId: pregnancy.id,
        patientId: ancPatient.id,
        visitNumber: 1,
        visitDate: DateTime(2026, 10, 6),
        gestationalAgeWeeks: 14,
        weightKg: 64.0,
        systolic: 110,
        diastolic: 70,
        fundalHeightCm: 14.0,
        workerId: worker.id,
      );
      await store.maternal.recordAncVisit(ancVisit1);

      // PNC Record (48 hours postpartum check)
      final pnc = PncVisit(
        id: 'pnc-001',
        patientId: ancPatient.id,
        pregnancyId: pregnancy.id,
        timing: 'Contact 2: 48–72 Hours Postpartum',
        visitDate: DateTime(2026, 10, 20),
        workerId: worker.id,
        maternalSys: 115,
        maternalDia: 75,
        maternalTemp: 36.8,
        lochia: 'NORMAL',
        breastCondition: 'Soft',
        cordStatus: 'CLEAN',
      );
      await store.maternal.recordPncVisit(pnc);

      expect((await store.maternal.getAncVisits()).length, equals(1));
      expect((await store.maternal.getPncVisits()).length, equals(1));

      // --- WORKFLOW 3: Child Health (CWC, EPI & Nutrition) ---
      final infant = Patient(
        id: 'pt-child-001',
        folderNumber: 'ANY/2026/003',
        fullName: 'Kofi Mensah',
        dateOfBirth: '2026-01-10',
        sex: 'Male',
        community: 'Anyanui Central',
        education: 'None / Pre-School',
        occupation: 'Dependent Child',
        createdAt: DateTime(2026, 10, 8),
        createdBy: worker.id,
      );
      await store.patients.registerPatient(infant);

      final cwcRecord = ChildHealthRecord(
        id: 'cwc-001',
        patientId: infant.id,
        visitDate: DateTime(2026, 10, 8),
        workerId: worker.id,
        weightKg: 8.8,
        heightCm: 71.0,
        muacCm: 13.8,
        growthStatus: 'NORMAL',
        vitaminAGiven: true,
        dewormingGiven: false,
      );
      await store.childHealth.recordChildVisit(cwcRecord);

      final dose1 = VaccineDose(
        id: 'vax-001',
        patientId: infant.id,
        vaccineCode: 'MR1',
        doseNumber: 1,
        batchId: 'batch-mr-1',
        batchNumber: 'MR-2026-B9',
        givenDate: '2026-10-08',
        workerId: worker.id,
      );
      final dose2 = VaccineDose(
        id: 'vax-002',
        patientId: infant.id,
        vaccineCode: 'YF',
        doseNumber: 1,
        batchId: 'batch-yf-1',
        batchNumber: 'YF-2026-A4',
        givenDate: '2026-10-08',
        workerId: worker.id,
      );
      await store.childHealth.recordVaccineDose(dose1);
      await store.childHealth.recordVaccineDose(dose2);

      expect((await store.childHealth.getVaccineDoses(patientId: infant.id)).length, equals(2));

      // --- WORKFLOW 4: Family Planning ---
      final fpRecord = FpClientRecord(
        id: 'fp-001',
        patientId: opdPatient.id,
        registeredDate: DateTime(2026, 10, 10),
        workerId: worker.id,
        primaryMethod: FpMethod.depoProvera,
        acceptorType: AcceptorType.newAcceptor,
        quantityDispensed: 1,
        nextAppointmentDate: '2027-01-10',
      );
      await store.familyPlanning.recordFpVisit(fpRecord);
      expect((await store.familyPlanning.getFpRecords()).length, equals(1));

      // --- WORKFLOW 5: Basic Stores & FEFO Dispensing ---
      const stockItem = StockItem(
        id: 'med-al-01',
        name: 'Artemether-Lumefantrine 20/120mg (Coartem)',
        category: StockCategory.medicine,
        unit: 'tabs',
        reorderLevel: 20,
      );
      await store.inventory.saveStockItem(stockItem);

      await store.inventory.receiveStock(
        item: stockItem,
        batchNumber: 'BAT-2026-X',
        expiryDate: '2027-01-15',
        quantity: 40,
        workerId: worker.id,
      );
      await store.inventory.receiveStock(
        item: stockItem,
        batchNumber: 'BAT-2027-Y',
        expiryDate: '2027-08-30',
        quantity: 60,
        workerId: worker.id,
      );

      final batchesBefore = await store.inventory.getStockBatches(itemId: stockItem.id);
      expect(batchesBefore.fold<int>(0, (sum, b) => sum + b.quantityRemaining), equals(100));

      // Dispense 4 tabs using FEFO
      final dispensed = await store.inventory.dispenseStock(
        itemId: stockItem.id,
        quantity: 4,
        workerId: worker.id,
        encounterId: opdEncounter.id,
        patientId: opdPatient.id,
        idempotencyKey: 'dispense-001',
      );
      expect(dispensed.fold<int>(0, (sum, a) => sum + a.quantity), equals(4));

      final batchesAfter = await store.inventory.getStockBatches(itemId: stockItem.id);
      expect(batchesAfter.fold<int>(0, (sum, b) => sum + b.quantityRemaining), equals(96));

      // --- WORKFLOW 6: GHS Form A Reporting Verification (11 Registrants + 4 Follow-ups = 15 Attendances) ---
      const metadata = FacilityMetadataSnapshot(
        facilityName: 'Anyanui CHPS Compound',
        subDistrict: 'Anyanui',
        district: 'Anloga',
        region: 'Volta',
        facilityIdentifier: 'VR-ANL-CHPS-04',
        facilityType: 'CHPS',
      );
      const capability = FacilityCapabilitySnapshot(
        effectiveDate: '2026-10-01',
        sourceFacilityConfigurationId: 'anyanui-chps',
        conductDelivery: false,
        pmtct: true,
      );

      const ages = [13, 16, 22, 27, 32, 37, 25, 19, 30, 21, 34];
      const trimesters = [1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3];

      final bookings = List.generate(11, (i) {
        return AncBookingRecord(
          id: 'synth-booking-$i',
          facilityId: metadata.facilityIdentifier ?? 'VR-ANL-CHPS-04',
          patientId: 'synth-pt-$i',
          pregnancyId: 'synth-preg-$i',
          workerId: worker.id,
          registrationDate: '2026-10-05',
          recordedAt: '2026-10-05T09:00:00Z',
          ageYears: ages[i],
          trimesterAtRegistration: trimesters[i],
        ).toRchRecord();
      });

      final followups = List.generate(4, (i) {
        return AncSubsequentVisitRecord(
          id: 'synth-followup-$i',
          facilityId: metadata.facilityIdentifier ?? 'VR-ANL-CHPS-04',
          patientId: 'synth-pt-$i',
          pregnancyId: 'synth-preg-$i',
          workerId: worker.id,
          visitNumber: 2,
          visitDate: '2026-10-18',
          recordedAt: '2026-10-18T09:00:00Z',
        ).toRchRecord();
      });

      final compiledFormA = const FormAEngine().compile(
        records: [...bookings, ...followups],
        facilityMetadata: metadata,
        capability: capability,
        month: 10,
        year: 2026,
      );

      // Verify the canonical rule
      expect(compiledFormA.indicatorValues['antenatal.indicators.registrants']!.value, equals(11));
      expect(compiledFormA.indicatorValues['antenatal.indicators.attendances']!.value, equals(15));

      // Verify age and trimester disaggregations sum to 11 (registrants only, not 15)
      final t1 = compiledFormA.indicatorValues['antenatal.durationPregnancyAtRegistration.first_trimester']!.value!;
      final t2 = compiledFormA.indicatorValues['antenatal.durationPregnancyAtRegistration.second_trimester']!.value!;
      final t3 = compiledFormA.indicatorValues['antenatal.durationPregnancyAtRegistration.third_trimester']!.value!;
      expect(t1 + t2 + t3, equals(11));
    });

    test('Step 3: Encrypted Backup & Replacement Installation Restore Cycle', () async {
      // 1. Seed complete operational dataset into first installation
      await store.seedEvaluationData();
      final initialCounts = store.getEvaluationCounts();
      expect(initialCounts['patients'], equals(100));
      expect(initialCounts['encounters'], greaterThan(0));

      const recoveryPassphrase = 'CHPS@AnyanuiSafe2026';

      // 2. Export Encrypted Backup
      final encryptedJson = await HealthOsBackupManager.exportEncryptedBackupJson(
        passphrase: recoveryPassphrase,
      );
      expect(HealthOsEncryptedEnvelope.looksLike(encryptedJson), isTrue);

      // 3. Confirm Wrong Passphrase Rejection
      expect(
        () => HealthOsBackupManager.importAndRestoreEncryptedBackup(
          encryptedJson,
          passphrase: 'WrongPassword123',
        ),
        throwsA(isA<StateError>()),
      );

      // 4. Simulate Fresh Clean Replacement Installation (Wipe all data)
      await store.clearAll();
      expect(store.getEvaluationCounts()['patients'], equals(0));
      expect(await store.patients.getPatients(), isEmpty);

      // 5. Restore into Replacement Installation with Passphrase
      final restoreReport = await HealthOsBackupManager.importAndRestoreEncryptedBackup(
        encryptedJson,
        passphrase: recoveryPassphrase,
      );

      // 6. Verify restored record counts and entities match exactly
      expect(restoreReport.patients, equals(100));
      expect(restoreReport.totalRecords, greaterThan(150));

      final restoredPatients = await store.patients.getPatients();
      expect(restoredPatients.length, equals(100));
      expect(restoredPatients.first.id, equals('p-001'));
      expect(restoredPatients.last.id, equals('p-100'));

      final restoredEncounters = await store.encounters.getEncounters();
      expect(restoredEncounters.length, equals(initialCounts['encounters']));

      // 7. Verify Restored Facility & Offline Access
      final restoredFacility = await store.facility.getFacility();
      expect(restoredFacility, isNotNull);
      expect(restoredFacility?.name, isNotEmpty);

      // 8. Test Upgrade / Repeated Restoration (Idempotency)
      final repeatReport = await HealthOsBackupManager.importAndRestoreEncryptedBackup(
        encryptedJson,
        passphrase: recoveryPassphrase,
      );
      expect(repeatReport.patients, equals(100));
      final doubleRestored = await store.patients.getPatients();
      expect(doubleRestored.length, equals(100)); // No duplicate patient rows
    });
  });
}
