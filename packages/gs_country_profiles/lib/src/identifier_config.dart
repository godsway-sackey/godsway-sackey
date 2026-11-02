/// Configuration for national, regional, or facility-specific identifier schemes.
class IdentifierSystemConfig {
  final String systemUri;
  final String name;
  final String shortCode;
  final String? regexPattern;
  final bool isPrimaryNationalId;
  final bool isInsuranceId;

  const IdentifierSystemConfig({
    required this.systemUri,
    required this.name,
    required this.shortCode,
    this.regexPattern,
    this.isPrimaryNationalId = false,
    this.isInsuranceId = false,
  });

  bool isValid(String value) {
    if (regexPattern == null) return value.trim().isNotEmpty;
    return RegExp(regexPattern!).hasMatch(value);
  }
}
