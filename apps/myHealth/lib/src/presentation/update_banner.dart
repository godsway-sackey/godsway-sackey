import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// Keep in sync with pubspec.yaml `version` and the version published to the HealthOS site.
const myHealthVersion = '1.0.1';
const _releasesUrl = 'https://healthos-site.geesackey.workers.dev';

bool _isNewer(String a, String b) {
  final pa = a.split('.').map(int.tryParse).toList(), pb = b.split('.').map(int.tryParse).toList();
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? (pa[i] ?? 0) : 0, y = i < pb.length ? (pb[i] ?? 0) : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// myHealth is free forever. Native builds check the HealthOS site for a newer
/// release and offer the download; the web build updates through its service worker.
class UpdateBanner extends StatefulWidget {
  final Widget child;
  const UpdateBanner({super.key, required this.child});

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  String? _latest;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _check();
  }

  Future<void> _check() async {
    try {
      final res = await http.get(Uri.parse('$_releasesUrl/release.json')).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return;
      final v = (jsonDecode(res.body) as Map<String, dynamic>)['apps']?['myhealth']?['version'];
      if (v is String && _isNewer(v, myHealthVersion) && mounted) setState(() => _latest = v);
    } catch (_) {/* offline: try next launch */}
  }

  @override
  Widget build(BuildContext context) {
    if (_latest == null) return widget.child;
    return Column(children: [
      SafeArea(
        bottom: false,
        child: MaterialBanner(
          content: Text('myHealth $_latest is available.'),
          actions: [
            TextButton(onPressed: () => setState(() => _latest = null), child: const Text('Later')),
            FilledButton(
              onPressed: () => launchUrl(Uri.parse('$_releasesUrl/myhealth/#myhealth'), mode: LaunchMode.externalApplication),
              child: const Text('Download update'),
            ),
          ],
        ),
      ),
      Expanded(child: widget.child),
    ]);
  }
}
