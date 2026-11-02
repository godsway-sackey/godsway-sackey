final Map<String, String> _stubSession = <String, String>{};
final Map<String, String> _stubLocal = <String, String>{};

void resetBrowserStubStorage() {
  _stubSession.clear();
  _stubLocal.clear();
}

String browserOrigin() => 'http://localhost';
String browserSearch() => '';
String browserPath() => '/';
String? browserSessionGet(String key) => _stubSession[key];
void browserSessionSet(String key, String value) => _stubSession[key] = value;
void browserSessionRemove(String key) => _stubSession.remove(key);
String? browserLocalGet(String key) => _stubLocal[key];
void browserLocalSet(String key, String value) => _stubLocal[key] = value;
void browserLocalRemove(String key) => _stubLocal.remove(key);
void browserRedirect(String url) {}
void browserReplacePath(String path) {}
void downloadJson(String filename, String content) {}
