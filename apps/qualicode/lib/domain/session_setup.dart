/// First-run validation. No PIN is persisted in this foundation build: durable
/// credentials await an independently reviewed encrypted vault.
String? validateAdministratorName(String? value) {
  if ((value ?? '').trim().isEmpty) return 'Enter the administrator’s name.';
  return null;
}

String? validateSixDigitPin(String? value) {
  if (!RegExp(r'^\d{6}$').hasMatch(value ?? '')) return 'Use exactly 6 digits.';
  return null;
}

String? validateMatchingPin(String? pin, String? confirmation) {
  final formatError = validateSixDigitPin(confirmation);
  if (formatError != null) return formatError;
  if (pin != confirmation) return 'The PINs do not match.';
  return null;
}

class SessionAdministrator {
  const SessionAdministrator({required this.displayName});

  final String displayName;
}
