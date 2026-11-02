import 'dart:html' as html;

void resetBrowserStubStorage() {}

String browserOrigin() => html.window.location.origin;
String browserSearch() => html.window.location.search ?? '';
String browserPath() => html.window.location.pathname ?? '/';
String? browserSessionGet(String key) => html.window.sessionStorage[key];
void browserSessionSet(String key, String value) =>
    html.window.sessionStorage[key] = value;
void browserSessionRemove(String key) => html.window.sessionStorage.remove(key);
String? browserLocalGet(String key) => html.window.localStorage[key];
void browserLocalSet(String key, String value) =>
    html.window.localStorage[key] = value;
void browserLocalRemove(String key) => html.window.localStorage.remove(key);
void browserRedirect(String url) => html.window.location.href = url;
void browserReplacePath(String path) =>
    html.window.history.replaceState(null, '', path);
void downloadJson(String filename, String content) {
  final blob = html.Blob([content], 'application/json');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)..download = filename;
  anchor.click();
  html.Url.revokeObjectUrl(url);
}
