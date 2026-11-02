/// Application build and version information.
class AppBuildInfo {
  static const String appName = 'myHealth';
  static const String version = '1.0.3';
  static const String buildNumber = '4';
  static const String gitCommit = '55e1c1f';
  static const String buildDate = '2026-10-19';
  static const String releaseChannel = 'Field Testing Release';
  static const String licenceMode = 'Free Patient Companion (No licence required • 100% Offline-First)';

  static String get fullDisplayVersion =>
      '$appName v$version+$buildNumber ($gitCommit • $buildDate)';
}

