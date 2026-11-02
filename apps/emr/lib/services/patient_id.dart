import 'package:gs_mpi/gs_mpi.dart' as mpi;
import '../data/models.dart';

/// 13-Character Human-Readable Patient ID Generator and Validator.
///
/// Delegates to canonical [mpi.PatientIdGenerator] in `package:mpi`.
class PatientIdGenerator {
  /// Generates a compliant 13-character ID from a Facility object and patient name.
  static String generate(
    Facility facility,
    String fullName, {
    DateTime? now,
    int? sequenceNumber,
  }) {
    return mpi.PatientIdGenerator.generateWithCodes(
      facilityCode: facility.facilityCode,
      regionCode: facility.regionCode,
      year: (now ?? DateTime.now()).year,
      patientName: fullName,
      sequenceNumber: sequenceNumber,
    );
  }

  /// Generates a compliant 13-character ID directly from code parameters.
  static String generateWithCodes({
    required String facilityCode,
    required String regionCode,
    required int year,
    required String patientName,
    int? sequenceNumber,
  }) {
    return mpi.PatientIdGenerator.generateWithCodes(
      facilityCode: facilityCode,
      regionCode: regionCode,
      year: year,
      patientName: patientName,
      sequenceNumber: sequenceNumber,
    );
  }

  /// Verifies whether a 13-character patient code has a valid checksum.
  static bool validate(String code) => mpi.PatientIdGenerator.validate(code);
}
