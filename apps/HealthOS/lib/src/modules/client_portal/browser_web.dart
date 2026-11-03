import 'dart:js_interop';

import 'package:web/web.dart' as web;

void resetBrowserStubStorage() {}

String browserOrigin() => web.window.location.origin;
String browserSearch() => web.window.location.search;
String browserPath() => web.window.location.pathname;
String? browserSessionGet(String key) =>
    web.window.sessionStorage.getItem(key);
void browserSessionSet(String key, String value) =>
    web.window.sessionStorage.setItem(key, value);
void browserSessionRemove(String key) =>
    web.window.sessionStorage.removeItem(key);
String? browserLocalGet(String key) =>
    web.window.localStorage.getItem(key);
void browserLocalSet(String key, String value) =>
    web.window.localStorage.setItem(key, value);
void browserLocalRemove(String key) =>
    web.window.localStorage.removeItem(key);
void browserRedirect(String url) => web.window.location.href = url;
void browserReplacePath(String path) =>
    web.window.history.replaceState(null, '', path);

void downloadJson(String filename, String content) {
  final blob = web.Blob(
    [content.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  anchor.style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
