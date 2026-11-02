"""Regression tests for HealthOS control-plane authority audit.

Run from scripts: python3 -m unittest discover -s scripts -p 'test_audit_healthos_authority.py'
"""
import unittest
from pathlib import Path

from audit_healthos_authority import PORTAL, CLINICAL, RULES, audit_source


class HealthOsAuthorityAuditTests(unittest.TestCase):
    def test_flags_fictitious_device(self):
        example = """return {'items': [
          {'id': 'dev_primary', 'public_key_fingerprint': 'fp-$facilityId'}
        ]}"""
        found = audit_source(PORTAL, example)
        self.assertTrue(any("fictitious enrolled device" in item for item in found))
        self.assertTrue(any("fake public-key fingerprint" in item for item in found))

    def test_flags_local_facility_list(self):
        found = audit_source(PORTAL, "return {'facilities': getLocalFacilities()};")
        self.assertTrue(any("cloud facility list" in item for item in found))

    def test_flags_invitation_timestamp(self):
        example = "final token = 'inv_\u0024{DateTime.now().millisecondsSinceEpoch}';"
        found = audit_source(PORTAL, example)
        self.assertTrue(any("invitation token" in item for item in found))

    def test_does_not_flag_legitimate_empty_result(self):
        self.assertEqual([], audit_source(PORTAL, "return {'items': []};"))

    def test_scope_does_not_include_unrelated_code(self):
        self.assertIn(PORTAL, RULES)
        self.assertIn(CLINICAL, RULES)
        self.assertEqual([], audit_source(Path("unrelated.dart"), "dev_primary"))


if __name__ == "__main__":
    unittest.main()
