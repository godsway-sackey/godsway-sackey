import 'dart:convert';
import '../../patients/domain/patient.dart';
import '../../opd/domain/encounter.dart';
import '../../appointments/domain/appointment.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';

/// Result of importing a myHealth record or QR code into HealthOS.
class MyHealthImportResult {
  final Patient patient;
  final bool isNewPatient;
  final String? appointmentQueuedId;
  final String message;

  const MyHealthImportResult({
    required this.patient,
    required this.isNewPatient,
    this.appointmentQueuedId,
    required this.message,
  });
}

/// Bidirectional interoperability service connecting myHealth patient personal vaults
/// and the HealthOS clinical workstation.
class MyHealthExchangeService {
  MyHealthExchangeService._();
  static final MyHealthExchangeService instance = MyHealthExchangeService._();

  /// Imports a patient record from a myHealth JSON string or QR scan payload.
  /// Auto-populates the 13-character Master Patient Index (MPI), updates the patient
  /// directory, and automatically queues an OPD appointment.
  Future<MyHealthImportResult> importPatientPayload(String rawPayload, {String? workerId}) async {
    final store = HealthCentreLocalStore.instance;
    Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      } else {
        throw const FormatException('Payload is not a JSON map');
      }
    } catch (_) {
      // If raw text or delimited QR
      data = {'fullName': rawPayload.trim()};
    }

    // Unwrap if inside 'patient' or 'payload' wrapper
    final pData = data['patient'] is Map<String, dynamic>
        ? data['patient'] as Map<String, dynamic>
        : (data['payload'] is Map<String, dynamic> ? data['payload'] as Map<String, dynamic> : data);

    final fullName = (pData['fullName'] ?? pData['name'] ?? 'Unknown Patient').toString().trim();
    final dob = (pData['dateOfBirth'] ?? pData['dob'] ?? '1990-01-01').toString().trim();
    final rawSex = (pData['sex'] ?? pData['gender'] ?? 'Female').toString().trim();
    final sex = rawSex.toLowerCase().startsWith('m') ? 'Male' : 'Female';
    final phone = pData['phone']?.toString().trim();
    final community = (pData['community'] ?? pData['address'] ?? 'Local Community').toString().trim();
    final nhis = pData['nhisNumber']?.toString().trim();
    final ghanaCard = pData['ghanaCard']?.toString().trim();
    final bloodGroup = pData['bloodGroup']?.toString().trim();
    final allergies = pData['allergies']?.toString().trim();

    // Check if patient already exists in local HealthOS store by MPI or phone or NHIS or Ghana Card
    final existingPatients = await store.patients.getPatients();
    Patient? matched;

    final targetMpi = (pData['mpiId'] ?? data['mpiId'])?.toString().trim();
    if (targetMpi != null && targetMpi.isNotEmpty) {
      matched = existingPatients.cast<Patient?>().firstWhere(
        (p) => p?.mpiId == targetMpi,
        orElse: () => null,
      );
    }
    if (matched == null && nhis != null && nhis.isNotEmpty) {
      matched = existingPatients.cast<Patient?>().firstWhere(
        (p) => p?.nhisNumber == nhis,
        orElse: () => null,
      );
    }
    if (matched == null && ghanaCard != null && ghanaCard.isNotEmpty) {
      matched = existingPatients.cast<Patient?>().firstWhere(
        (p) => p?.ghanaCard == ghanaCard,
        orElse: () => null,
      );
    }
    if (matched == null && phone != null && phone.isNotEmpty) {
      matched = existingPatients.cast<Patient?>().firstWhere(
        (p) => p?.phone == phone && p?.fullName.toLowerCase() == fullName.toLowerCase(),
        orElse: () => null,
      );
    }

    final bool isNew = matched == null;
    final now = DateTime.now().toUtc();

    // Generate compliant 13-character MPI ID if missing
    String effectiveMpi = targetMpi ?? matched?.mpiId ?? '';
    if (effectiveMpi.isEmpty) {
      effectiveMpi = 'GH${now.year.toString().substring(2)}ACC${now.millisecondsSinceEpoch.toString().substring(7)}';
      if (effectiveMpi.length > 13) effectiveMpi = effectiveMpi.substring(0, 13);
    }

    final Patient patientToSave = matched != null
        ? matched.copyWith(
            fullName: fullName.isNotEmpty ? fullName : matched.fullName,
            dateOfBirth: dob.isNotEmpty ? dob : matched.dateOfBirth,
            sex: sex,
            phone: phone ?? matched.phone,
            community: community.isNotEmpty ? community : matched.community,
            nhisNumber: nhis ?? matched.nhisNumber,
            ghanaCard: ghanaCard ?? matched.ghanaCard,
            bloodGroup: bloodGroup ?? matched.bloodGroup,
            allergies: allergies ?? matched.allergies,
            mpiId: effectiveMpi,
          )
        : Patient(
            id: 'pat_${now.millisecondsSinceEpoch}',
            folderNumber: 'OPD-${now.year}-${(existingPatients.length + 1).toString().padLeft(4, '0')}',
            fullName: fullName,
            dateOfBirth: dob,
            sex: sex,
            maritalStatus: 'Not recorded',
            education: 'Primary / Basic (P1–P6)',
            occupation: 'Petty Trader',
            phone: phone,
            community: community,
            sponsorType: (nhis != null && nhis.isNotEmpty) ? 'NHIS' : 'NONE',
            nhisNumber: nhis,
            bloodGroup: bloodGroup,
            allergies: allergies,
            mpiId: effectiveMpi,
            ghanaCard: ghanaCard,
            createdAt: now,
            createdBy: workerId ?? 'myHealth Check-In',
          );

    await store.patients.registerPatient(patientToSave);

    // Auto-queue appointment in HealthOS
    String? appointmentId;
    try {
      final appt = ClinicalAppointment(
        id: 'appt_${now.millisecondsSinceEpoch}',
        patientId: patientToSave.id,
        patientName: patientToSave.fullName,
        scheduledAt: now,
        service: 'OPD Triage',
        notes: pData['purpose']?.toString() ?? 'myHealth Clinical Check-In & Consultation',
      );
      await store.appointments.saveAppointment(appt);
      appointmentId = appt.id;
    } catch (_) {}

    return MyHealthImportResult(
      patient: patientToSave,
      isNewPatient: isNew,
      appointmentQueuedId: appointmentId,
      message: isNew
          ? 'Registered new patient ${patientToSave.fullName} from myHealth with MPI $effectiveMpi and queued for OPD.'
          : 'Matched existing patient record ${patientToSave.fullName} (MPI: $effectiveMpi) and queued appointment.',
    );
  }

  /// Exports a completed clinical encounter to a portable continuity bundle for myHealth.
  /// The patient can scan this QR code or import the JSON file directly into their myHealth app.
  Map<String, dynamic> createMyHealthExportBundle({
    required Facility facility,
    required Patient patient,
    Encounter? encounter,
    String? clinicianName,
    DateTime? nextAppointmentDate,
    String? instructions,
  }) {
    final now = DateTime.now().toUtc();
    final obs = encounter?.observations;
    return {
      'contract': 'myhealth-share-token/v1',
      'version': '1.0.0',
      'exported_at': now.toIso8601String(),
      'facility': {
        'id': facility.id,
        'name': facility.name,
        'tier': facility.tierDisplayName,
        'district': facility.district,
        'region': facility.region,
      },
      'patient': {
        'id': patient.id,
        'mpiId': patient.mpiId,
        'fullName': patient.fullName,
        'dob': patient.dateOfBirth,
        'sex': patient.sex,
        'phone': patient.phone,
        'bloodGroup': patient.bloodGroup,
        'allergies': patient.allergies,
        'nhisNumber': patient.nhisNumber,
      },
      'visit_summary': {
        'date': encounter?.startedAt.toIso8601String().substring(0, 10) ?? now.toIso8601String().substring(0, 10),
        'clinician': clinicianName ?? 'Attending Clinician',
        'triage_vitals': {
          if (obs?.systolic != null) 'systolicBp': obs!.systolic,
          if (obs?.diastolic != null) 'diastolicBp': obs!.diastolic,
          if (obs?.pulseBpm != null) 'pulseRate': obs!.pulseBpm,
          if (obs?.temperatureC != null) 'temperature': obs!.temperatureC,
          if (obs?.weightKg != null) 'weightKg': obs!.weightKg,
          if (obs?.heightCm != null) 'heightCm': obs!.heightCm,
        },
        'primary_diagnosis': encounter?.provisionalDiagnosis ?? encounter?.diagnosis ?? 'Routine Clinical Check-up',
        'prescriptions': encounter?.prescribedMedicines.map((m) => m.toJson()).toList() ?? [],
        'lab_orders': encounter?.investigations.map((i) => i.toJson()).toList() ?? [],
        'disposition': encounter?.outcome ?? 'COMPLETED',
        'instructions': instructions ?? 'Follow prescribed medication schedule. Return immediately if symptoms worsen.',
        if (nextAppointmentDate != null)
          'next_appointment': nextAppointmentDate.toIso8601String().substring(0, 10),
      },
    };
  }
}
