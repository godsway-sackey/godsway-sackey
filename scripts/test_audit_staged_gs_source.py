"""Regression tests for staged-source secret scanner (synthetic strings only)."""
import unittest

from audit_staged_gs_source import SECRET_PATTERNS
from verify_staged_templates import REVIEWED, verify


class StageGateTests(unittest.TestCase):
    @staticmethod
    def detected(value: bytes) -> bool:
        return any(pattern.search(value) for pattern in SECRET_PATTERNS)

    def test_ghs_clinical_field_ids_are_not_credentials(self):
        self.assertFalse(self.detected(b"ghs_maternal_referral_projection"))
        self.assertFalse(self.detected(b"ghs_midwives_form_a_report_snapshot"))
        self.assertFalse(self.detected(b"ghs_pregnancy_loss_care_event"))

    def test_synthetic_github_credential_pattern_is_still_blocked(self):
        self.assertTrue(self.detected(b"ghp_" + b"A" * 36))
        self.assertTrue(self.detected(b"github_pat_" + b"B" * 65))

    def test_unreviewed_structured_files_are_blocked(self):
        self.assertEqual(verify("clinical_patient_export.csv", b"a,b\n1,2\n"),
                         "unreviewed structured data path")

    def test_expected_reviewed_templates_are_explicit(self):
        self.assertEqual(len(REVIEWED), 7)


if __name__ == "__main__":
    unittest.main()
