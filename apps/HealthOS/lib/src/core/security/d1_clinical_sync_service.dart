import 'dart:convert';

import 'package:http/http.dart' as http;

import 'facility_oidc_service.dart';

/// OIDC-authenticated client for the D1 clinical event protocol.
///
/// Local repositories remain the source of truth while offline. Callers queue
/// immutable upsert events and retry the same idempotency key until accepted;
/// the server returns explicit revision conflicts for human reconciliation.
class D1ClinicalSyncService {
  D1ClinicalSyncService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> push({
    required FacilityOidcSession session,
    required String facilityId,
    required List<Map<String, dynamic>> events,
  }) async {
    final uri = FacilityOidcService.shared
        .configurationEndpoint('/v1/facilities/$facilityId/sync');
    final response = await _client.post(
      uri,
      headers: {
        'authorization': 'Bearer ${session.accessToken}',
        'content-type': 'application/json',
      },
      body: jsonEncode({'events': events}),
    );
    return _decode(response, allowConflict: true);
  }

  Future<List<Map<String, dynamic>>> pull({
    required FacilityOidcSession session,
    required String facilityId,
    int cursor = 0,
  }) async {
    final uri = FacilityOidcService.shared.configurationEndpoint(
      '/v1/facilities/$facilityId/sync?cursor=$cursor',
    );
    final response = await _client.get(
      uri,
      headers: {'authorization': 'Bearer ${session.accessToken}'},
    );
    final body = _decode(response);
    return (body['events'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((event) => Map<String, dynamic>.from(event))
        .toList(growable: false);
  }

  Map<String, dynamic> _decode(http.Response response, {bool allowConflict = false}) {
    final body = jsonDecode(response.body);
    if (body is! Map) throw StateError('Clinical sync returned invalid JSON.');
    if ((response.statusCode < 200 || response.statusCode >= 300) &&
        !(allowConflict && response.statusCode == 409)) {
      final error = body['error'];
      throw StateError(
          error is Map ? '${error['code']}' : 'clinical_sync_failed');
    }
    return Map<String, dynamic>.from(body);
  }
}
