import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web bootstrap uses the release loader and a scoped offline worker', () {
    final root = Directory.current;
    final index = File('${root.path}/web/index.html').readAsStringSync();
    final worker = File('${root.path}/web/sw.js').readAsStringSync();

    expect(index, contains(r'<base href="$FLUTTER_BASE_HREF">'));
    expect(index, contains('flutter_bootstrap.js'));
    expect(index, contains("scope: document.baseURI"));
    expect(index, contains("updateViaCache: 'none'"));
    expect(worker, contains('healthos-emr-shell-v2'));
    expect(worker, contains("url.pathname.includes('/v1/')"));
    expect(worker, contains("url.pathname.includes('/oidc/')"));
  });
}
