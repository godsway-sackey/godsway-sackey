#!/usr/bin/env python3
"""Audit source for forbidden HealthOS control-plane authority fallbacks.

Read-only. Run: python3 scripts/audit_healthos_authority.py [--strict]
This is a migration gate; --strict intentionally fails while known unsafe
production fallbacks remain. It does NOT validate deployed D1 or real RBAC.
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PORTAL = Path("apps/HealthOS/lib/src/modules/client_portal/main.dart")
CLINICAL = Path("apps/HealthOS/lib/src/app.dart")

RULES = {
    PORTAL: (
        ("hardcoded fictitious enrolled device",
         r"""['"]id['"]:\s*['"]dev_primary['"]"""),
        ("facility-ID-derived fake public-key fingerprint",
         r"""fp-\$facilityId"""),
        ("timestamp-derived fake device fingerprint",
         r"""fp-\$\{DateTime\.now\(\)\.millisecondsSinceEpoch\}"""),
        ("timestamp-derived invitation token",
         r"""inv_\$\{DateTime\.now\(\)\.millisecondsSinceEpoch\}"""),
        ("local fallback mistaken for cloud facility list",
         r"""['"]facilities['"]:\s*getLocalFacilities\(\)"""),
        ("fallback administrator identity",
         r"""['"]admin@healthos\.org['"]"""),
        ("locally fabricated active licence",
         r"""['"]status['"]:\s*['"]active-\$facilityId['"]"""),
        ("local browser cache as authoritative invitation store",
         r"""browserLocalSet\(['"]healthos_staff_\$facilityId['"]"""),
        ("local browser cache as authoritative device registry",
         r"""browserLocalSet\(['"]healthos_devices_\$facilityId['"]"""),
    ),
    CLINICAL: (
        ("fabricated default facility identity after cache loss",
         r"""['"]fac_default['"]"""),
    ),
}


def audit_source(path: Path, source: str) -> list[str]:
    violations: list[str] = []
    for label, expression in RULES.get(path, ()):
        matches = list(re.finditer(expression, source, flags=re.MULTILINE))
        for match in matches:
            line = source.count("\n", 0, match.start()) + 1
            violations.append(f"{path}:{line}: {label}")
    return violations


def audit(root: Path) -> list[str]:
    violations = []
    for path in RULES:
        full = root / path
        if not full.is_file():
            violations.append(f"{path}: source file missing; cannot validate")
            continue
        violations.extend(audit_source(path, full.read_text(encoding="utf-8")))
    return violations


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--strict", action="store_true",
                        help="exit nonzero if unsafe fallbacks remain")
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    violations = audit(args.root)
    if violations:
        print(f"HealthOS authority audit: {len(violations)} flagged source pattern(s)")
        for violation in violations:
            print("  " + violation)
        print("These patterns need manual review and replacement with verified "
              "server state; do not remove code blindly to make the check pass.")
        return 1 if args.strict else 0
    print("HealthOS authority audit: no known source fallback patterns found.")
    print("Real D1, invitations, RBAC and device-proof acceptance tests still required.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
