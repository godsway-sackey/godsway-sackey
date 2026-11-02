import 'nhis_print_service_stub.dart'
    if (dart.library.js_interop) 'nhis_print_service_web.dart'
    as platform;

/// Opens the browser / system print dialog for the generated NHIS Claim HTML document.
Future<void> printNhisClaimHtml(String html) => platform.printNhisClaimHtml(html);

