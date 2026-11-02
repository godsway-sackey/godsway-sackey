import 'print_service_stub.dart'
    if (dart.library.js_interop) 'print_service_web.dart'
    as platform;

/// Unified print service for HealthOS.
abstract final class PrintService {
  /// Opens the platform print dialog (e.g. prints the window/page).
  static Future<void> openPrintDialog() => platform.openPrintDialog();

  /// Opens the print dialog for an isolated A4 HTML document string.
  static Future<void> printHtmlDocument(String html, {String? jobTitle}) =>
      platform.printHtmlDocument(html, jobTitle: jobTitle);
}

/// Opens the platform print dialog. In a browser, the user can select
/// "Save to PDF" directly from the native dialog.
Future<void> openPrintDialog() => PrintService.openPrintDialog();

/// Prints or exports to PDF an HTML document string.
Future<void> printHtmlDocument(String html, {String? jobTitle}) =>
    PrintService.printHtmlDocument(html, jobTitle: jobTitle);
