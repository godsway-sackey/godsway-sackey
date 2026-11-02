import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// Keep in sync with pubspec.yaml `version` (without the build number).
const healthOsEmrVersion = '1.0.38';
const _siteUrl = 'https://healthos-site.geesackey.workers.dev';

bool isNewerVersion(String a, String b) {
  final pa = a.split('.').map(int.tryParse).toList();
  final pb = b.split('.').map(int.tryParse).toList();
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? (pa[i] ?? 0) : 0;
    final y = i < pb.length ? (pb[i] ?? 0) : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Checks the HealthOS site for a newer release on every launch.
/// Android/desktop: one tap downloads the latest build.
/// Windows portable `.exe` hub: applies the latest release into `%APPDATA%\HealthOS-EMR\live-pwa` and reloads in-place.
/// Web: one tap reloads the stable /app/emr/ URL, which always serves the latest build.
/// Offline or failed checks are silent; clinical work is never interrupted.
class UpdateBanner extends StatefulWidget {
  final Widget child;
  final Future<String?> Function()? fetchLatest;
  const UpdateBanner({super.key, required this.child, this.fetchLatest});

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  String? _latest;

  bool get _isLocalHubOrigin =>
      kIsWeb &&
      (Uri.base.host == '127.0.0.1' ||
          Uri.base.host == 'localhost' ||
          Uri.base.host.startsWith('192.168.') ||
          Uri.base.host.startsWith('10.'));

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<String?> _defaultFetch() async {
    final base = (kIsWeb && !_isLocalHubOrigin) ? Uri.base.origin : _siteUrl;
    final res = await http
        .get(Uri.parse('$base/release.json'))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final emr = (jsonDecode(res.body) as Map<String, dynamic>)['apps']?['emr']
        as Map<String, dynamic>?;
    Object? v;
    if (kIsWeb) {
      v = emr?['version'];
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      final file = '${(emr?['windows'] as Map?)?['file'] ?? ''}';
      v = RegExp(r'(\d+\.\d+\.\d+)').firstMatch(file)?.group(1) ??
          emr?['version'];
    } else {
      final file = '${(emr?['android'] as Map?)?['file'] ?? ''}';
      v = RegExp(r'(\d+\.\d+\.\d+)').firstMatch(file)?.group(1);
    }
    return v is String ? v : null;
  }

  Future<void> _check() async {
    try {
      final v = await (widget.fetchLatest ?? _defaultFetch)();
      if (v != null && isNewerVersion(v, healthOsEmrVersion) && mounted) {
        setState(() => _latest = v);
      }
    } catch (_) {/* offline: try next launch */}
  }

  Future<void> _update() async {
    if (_isLocalHubOrigin) {
      try {
        await http
            .post(
                Uri.base.replace(path: '/api/lan-node/apply-update', query: ''))
            .timeout(const Duration(seconds: 15));
      } catch (_) {}
      await launchUrl(
        Uri.base.replace(queryParameters: {
          'v': _latest ?? DateTime.now().millisecondsSinceEpoch.toString(),
        }),
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_self',
      );
      return;
    }

    final Uri uri;
    if (kIsWeb) {
      uri = Uri.parse('$_siteUrl/app/emr/');
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      uri = Uri.parse('$_siteUrl/downloads/latest/emr.exe');
    } else {
      uri = Uri.parse('$_siteUrl/downloads/latest/emr.apk');
    }
    await launchUrl(uri,
        mode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
        webOnlyWindowName: '_self');
  }

  @override
  Widget build(BuildContext context) {
    if (_latest == null) return widget.child;
    return Column(children: [
      SafeArea(
          bottom: false,
          child: MaterialBanner(
            key: const Key('update_banner'),
            content: Text('HealthOS EMR $_latest is available.'),
            actions: [
              TextButton(
                  onPressed: () => setState(() => _latest = null),
                  child: const Text('Later')),
              FilledButton(
                  key: const Key('update_banner_action'),
                  onPressed: _update,
                  child:
                      const Text(kIsWeb ? 'Reload to update' : 'Update now')),
            ],
          )),
      Expanded(child: widget.child),
    ]);
  }
}
