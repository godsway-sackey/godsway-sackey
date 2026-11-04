#!/usr/bin/env python3
"""Dependency/ownership smoke check for HealthOS (no third-party packages).

Checks only the repository source tree, not Dart type checking or app runtime.
Run from any working directory: python3 apps/HealthOS/tool/check_structure.py
"""

from pathlib import Path
import re
import sys

APP = Path(__file__).resolve().parents[1]
LIB = APP / "lib"
ROOT_BARRRELS = {
    "gs_country_profiles": "country_profiles/country_profiles",
    "gs_domain_common": "domain_common/domain_common",
    "gs_facility_domain": "facility_domain/facility_domain",
    "gs_healthos_client_portal": "client_portal/main",
    "gs_healthos_core": "core/healthos_core",
    "gs_healthos_health_promotion": "health_promotion/healthos_health_promotion",
    "gs_healthos_hts": "hts/healthos_hts",
    "gs_healthos_onboarding": "onboarding/healthos_onboarding",
    "gs_healthos_rch": "rch/healthos_rch",
    "gs_healthos_ui": "ui/healthos_ui",
    "gs_patient_identity": "patient_identity/patient_identity",
    "gs_reporting_engine": "reporting_engine/reporting_engine",
    "gs_screening_domain": "screening_domain/screening_domain",
}
STALE_MODULES = (
    "community",
    "diagnostics",
    "maternal_child",
    "medicines_stores",
    "nhis_billing",
    "opd",
    "reports",
)
STALE_LEGACY_THEMES = (
    "gs_brand.dart",
    "gs_brand_theme.dart",
    "gs_spacing.dart",
    "gs_typography.dart",
)
IMPORT_RE = re.compile(r"\\b(?:import|export)\\s+['\\\"]([^'\\\"]+)['\\\"]")
CONDITIONAL_RE = re.compile(r"\\bif\\s*\\([^)]*\\)\\s*['\\\"]([^'\\\"]+)['\\\"]")


def run() -> int:
    problems: list[str] = []
    checked = 0

    for public, target in ROOT_BARRRELS.items():
        facade = LIB / f"{public}.dart"
        expected = f"src/modules/{target}.dart"
        if not facade.is_file():
            problems.append(f"Missing public compatibility export: {facade}")
        elif f"export '{expected}';" not in facade.read_text(encoding="utf-8"):
            problems.append(f"{facade}: must directly export {expected}")
        module = target.split("/")[0]
        obsolete = LIB / "src" / "modules" / module / f"{public}.dart"
        if obsolete.exists():
            problems.append(f"Redundant secondary barrel returned: {obsolete}")

    for name in STALE_MODULES:
        stale = LIB / "src" / "features" / name / "module.dart"
        if stale.exists():
            problems.append(f"Unused placeholder returned: {stale}")

    if (LIB / "src/theme/gs_theme.dart").exists():
        problems.append("Old alternative GsTheme file returned")

    legacy_dir = LIB / "src/modules/ui/src/theme"
    if not (legacy_dir / "healthos_legacy_theme.dart").is_file():
        problems.append("Missing single legacy UI compatibility theme")
    for name in STALE_LEGACY_THEMES:
        if (legacy_dir / name).exists():
            problems.append(f"Redundant legacy UI theme returned: {name}")

    for folder in (LIB, APP / "test"):
        if not folder.is_dir():
            continue
        for file in folder.rglob("*.dart"):
            checked += 1
            data = file.read_text(encoding="utf-8")
            uris = [*IMPORT_RE.findall(data), *CONDITIONAL_RE.findall(data)]
            for uri in uris:
                if uri.startswith("dart:"):
                    continue
                if uri.startswith("package:"):
                    name, sep, child = uri[8:].partition("/")
                    if name != "health_centre_app":
                        continue  # shared packages and third-party imports
                    candidate = LIB / child
                else:
                    candidate = file.parent / uri
                if not candidate.is_file():
                    problems.append(
                        f"{file.relative_to(APP)}: missing local import {uri}"
                    )

    if problems:
        for problem in sorted(set(problems)):
            print("FAIL", problem)
        print(f"{len(set(problems))} issue(s); {checked} Dart files inspected.")
        return 1

    print(
        f"PASS: {checked} Dart files checked; shared-package boundary "
        "and direct HealthOS public exports preserved."
    )
    return 0


if __name__ == "__main__":
    sys.exit(run())
