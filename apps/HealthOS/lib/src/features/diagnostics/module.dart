/// Independent feature entry point. The host screen owns iconography and
/// navigation; domain rules and repositories belong here when ported.
class DiagnosticsModule {
  static const key = 'diagnostics';
  static const title = 'Diagnostics';
  static const implementationStatus = 'synthetic_evaluation_only';
  static const requiredCapability = 'basicDiagnostics';
}
