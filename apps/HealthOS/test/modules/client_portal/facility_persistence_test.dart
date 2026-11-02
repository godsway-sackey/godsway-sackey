import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/modules/client_portal/main.dart';

void main() {
  setUp(() {
    resetBrowserStubStorage();
  });

  group('HealthOS Facility Persistence and Activities', () {
    test('facility self-onboarding persists locally and is retrieved on onboarding status', () async {
      final api = PortalApi(origin: '');

      expect(api.getLocalFacilities(), isEmpty);
      expect(api.getRecentActivities(), isEmpty);

      final registered = await api.request(
        '/facilities/self-onboarding',
        method: 'POST',
        body: {
          'display_name': 'Godsway CHPS',
          'facility_identifier': 'Godsway CHPS',
          'facility_type': 'CHPS_COMPOUND',
          'region': 'Eastern',
          'district': 'Birim South',
          'subdistrict': 'Swedru',
          'location': {'country': 'Ghana', 'community': 'Coppon'},
        },
      );

      final facility = registered['facility'] as Map<String, dynamic>;
      expect(facility['display_name'], 'Godsway CHPS');
      expect(facility['facility_type'], 'CHPS_COMPOUND');
      expect(facility['district'], 'Birim South');

      // Verify immediate local persistence
      final localFacilities = api.getLocalFacilities();
      expect(localFacilities.length, 1);
      expect(localFacilities.first['display_name'], 'Godsway CHPS');

      // Verify onboarding status returns the persisted facility
      final status = await api.request('/onboarding/status');
      final returnedFacilities = status['facilities'] as List;
      expect(returnedFacilities.length, 1);
      expect(returnedFacilities.first['display_name'], 'Godsway CHPS');

      // Verify activity was recorded
      final activities = api.getRecentActivities();
      expect(activities.length, 1);
      expect(activities.first['title'], 'Facility Registered');
      expect(activities.first['description'], contains('Godsway CHPS'));
    });

    test('staff invitations and devices persist and log activities', () async {
      final api = PortalApi(origin: '');

      final fac = await api.request(
        '/facilities/self-onboarding',
        method: 'POST',
        body: {
          'display_name': 'Coppon Health Centre',
          'facility_identifier': 'COPPON-01',
          'facility_type': 'HEALTH_CENTRE',
        },
      );
      final facId = fac['facility']['id'] as String;

      // Invite staff
      final invitation = await api.request(
        '/facilities/$facId/invitations',
        method: 'POST',
        body: {
          'email': 'nurse@coppon.health',
          'role': 'Staff Nurse',
        },
      );
      expect(invitation['invitation_token'], isNotNull);

      // Verify staff list contains invitation
      final staff = await api.request('/facilities/$facId/staff');
      final staffList = staff['items'] as List;
      expect(staffList.any((s) => s['email'] == 'nurse@coppon.health'), isTrue);

      // Enroll device
      final device = await api.request(
        '/facilities/$facId/devices',
        method: 'POST',
        body: {
          'label': 'Consultation Tablet A',
        },
      );
      expect(device['status'], 'enrolled');

      // Verify devices list
      final devices = await api.request('/facilities/$facId/devices');
      final deviceList = devices['items'] as List;
      expect(deviceList.any((d) => d['label'] == 'Consultation Tablet A'), isTrue);

      // Verify activities were recorded in chronological order
      final activities = api.getRecentActivities();
      expect(activities.length, 3);
      expect(activities[0]['title'], 'Workstation Enrolled');
      expect(activities[1]['title'], 'Staff Invited');
      expect(activities[2]['title'], 'Facility Registered');
    });
  });
}

