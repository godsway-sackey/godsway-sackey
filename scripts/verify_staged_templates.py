#!/usr/bin/env python3
"""Read-only verification for seven reviewed GS example and schema-mapping templates.

A template passes only if its staged bytes match the original tracked source
in the retired-platform candidate clone. New/modified data files still fail
and require separate manual review. No template data is printed.
"""
from __future__ import annotations

import csv
import io
from pathlib import Path
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE_CLONE = ROOT.parent / "gs-app-platform"
REVIEWED = frozenset({
    "apps/extract/resources/examples/sample_register.csv",
    "apps/qualicode/templates/codebook_template.csv",
    "apps/qualicode/templates/transcript_import_example.csv",
    "apps/store/resources/templates/SnapPOS_Inventory_Import_Template_v1.xlsx",
    "packages/gs_healthos_rch/assets/family_planning/reporting/FP_INDICATOR_CROSSWALK.csv",
    "packages/gs_healthos_rch/assets/family_planning/reporting/SOURCE_FIELD_INVENTORY.csv",
    "packages/gs_healthos_rch/assets/maternal_health/ghs_summary_form/midwifery_report_form_a/FORM_A_ALL_INDICATORS_COVERAGE.csv",
})


def verify(name: str, staged: bytes) -> str | None:
    """Return a blocking issue for risky content, otherwise None."""
    if name not in REVIEWED:
        return "unreviewed structured data path"
    if not (SOURCE_CLONE / ".git").exists():
        return "reference repository unavailable"
    try:
        baseline = subprocess.check_output(
            ["git", "-C", str(SOURCE_CLONE), "show", "HEAD:" + name],
            stderr=subprocess.DEVNULL,
        )
    except subprocess.CalledProcessError:
        return "reference source not found in original Git history"
    if staged != baseline:
        return "staged content differs from reviewed source; manual review required"
    if name.lower().endswith(".csv"):
        try:
            row = next(csv.reader(io.StringIO(staged.decode("utf-8-sig"))), [])
            if len(row) < 2:
                return "CSV lacks a multicolumn header"
        except (UnicodeError, csv.Error):
            return "invalid CSV encoding or header"
    elif name.lower().endswith(".xlsx"):
        b = io.BytesIO(staged)
        if not zipfile.is_zipfile(b):
            return "malformed XLSX package"
        with zipfile.ZipFile(b) as z:
            entries = z.namelist()
            lower = [x.lower() for x in entries]
            if "xl/workbook.xml" not in lower:
                return "XLSX is missing workbook"
            if any(("vbaproject" in p or "externallinks" in p or
                    "/embeddings/" in p or "activex" in p)
                   for p in lower):
                return "XLSX includes external or active content"
            for name_in_zip in entries:
                if name_in_zip.lower().endswith(".rels"):
                    if b'TargetMode="External"' in z.read(name_in_zip):
                        return "XLSX includes external relationship"
    return None
