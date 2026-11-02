/// Native platform stub for file download.
Future<bool> downloadJsonFile(String filename, String content) async {
  // On native platforms, return false so the caller can fall back to clipboard or local saving.
  return false;
}

/// Native platform stub for opening a download URL.
Future<bool> openDownloadUrl(String url) async {
  return false;
}

