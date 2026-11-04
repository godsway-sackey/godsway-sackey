#!/usr/bin/env python3
"""Fail fast when an older HealthOS branch restores retired setup/login code.

This is a regression guard, not a clinical security audit. UI/widget tests and
real multi-device review remain mandatory. Run from any working directory.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
HEALTHOS = ROOT / "apps" / "HealthOS"
errors = []


def text(relative: str) -> str:
    path = HEALTHOS / relative
    if not path.is_file():
        errors.append(f"Missing baseline file: {relative}")
        return ""
    return path.read_text(encoding="utf-8")


def must_include(source: str, fragment: str, path: str) -> None:
    if fragment not in source:
        errors.append(f"{path}: missing required baseline {fragment!r}")


def must_exclude(source: str, fragment: str, path: str) -> None:
    if fragment in source:
        errors.append(f"{path}: obsolete / unsafe code restored: {fragment!r}")


app_path = "lib/src/app.dart"
app = text(app_path)
for phrase in ("LocalFacilitySetupPage(", "HealthOsLocalAdminHome(",
               "LocalAdminLoginPage(", "_buildLocalAdministration()"):
    must_include(app, phrase, app_path)
for phrase in ("hashPin('000000')", "admin@facility.local"):
    must_exclude(app, phrase, app_path)

setup_path = "lib/src/features/auth/presentation/local_facility_setup_page.dart"
setup = text(setup_path)
for phrase in ("Create administrator", "Worker.hashPin(", "onCompleted(username, pin)"):
    must_include(setup, phrase, setup_path)
must_exclude(setup, "Facility name", setup_path)

home_path = "lib/src/features/auth/presentation/local_admin_home.dart"
home = text(home_path)
for field in ("facility_name", "facility_type", "ownership",
              "region", "district", "subdistrict"):
    must_include(home, f"healthos_admin_{field}", home_path)
for field in ("'ownership': _ownership", "'region': _region.text.trim()",
              "'district': _district.text.trim()",
              "'subdistrict': _subdistrict.text.trim()"):
    must_include(home, field, home_path)
must_include(home, "Directory only", home_path)

portal_path = "lib/src/modules/client_portal/main.dart"
portal = text(portal_path)
must_exclude(portal, "const WorkstationSectionTitle('Quick Actions')", portal_path)

web_path = "lib/src/modules/client_portal/browser_web.dart"
browser = text(web_path)
must_include(browser, "package:web/web.dart", web_path)
must_include(browser, "dart:js_interop", web_path)
must_exclude(browser, "dart:html", web_path)

bridge_path = "lib/src/modules/client_portal/browser.dart"
bridge = text(bridge_path)
must_include(bridge, "dart.library.js_interop", bridge_path)
must_exclude(bridge, "dart.library.html", bridge_path)

test_path = "test/first_launch_screen_test.dart"
tests = text(test_path)
for phrase in ("admin-first setup verifies PIN",
               "healthos_local_admin_home",
               "healthos_admin_region",
               "healthos_admin_subdistrict"):
    must_include(tests, phrase, test_path)

if errors:
    for error in errors:
        print(f"FAIL: {error}", file=sys.stderr)
    sys.exit(1)
print("PASS: HealthOS admin-first, reporting, browser and login baseline")
