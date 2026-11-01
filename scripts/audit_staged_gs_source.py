#!/usr/bin/env python3
"""Fail-closed audit of a staged GS monorepo source import.

Use AFTER selective git add, BEFORE git commit. Outputs paths, NEVER secret values.
Does not stage, commit, push, delete, or deploy any files.
"""
from __future__ import annotations

from pathlib import Path
import re
import subprocess
import sys

from verify_staged_templates import verify as verify_reviewed_template

ROOT = Path(__file__).resolve().parents[1]
BLOCKED_PATH = re.compile(
    r"(^|/)(ideas|\.gemini|dist|dist-gs-apps|node_modules|\.dart_tool|"
    r"\.wrangler|\.firebase|__pycache__|build|coverage|patient-data|"
    r"clinical-backups|local-data)(/|$)|"
    r"(?:^|/)(?:\.env(?:\..*)?|[^/]*\.(?:db|sqlite3?|jks|keystore|"
    r"p12|pfx|pem|key|log|zip|tar|gz|bundle))$",
    re.I,
)
RISKY_EXTENSIONS = {".csv", ".xlsx", ".xls", ".parquet", ".db3", ".bak"}
SECRET_PATTERNS = (
    re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    re.compile(rb"(?<![A-Za-z0-9_])(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{60,})(?![A-Za-z0-9_])"),
    re.compile(rb"\bAKIA[A-Z0-9]{16}\b"),
    re.compile(rb"\bsk_live_[A-Za-z0-9]{16,}\b"),
    re.compile(rb'"private_key"\s*:\s*"-----BEGIN'),
)
MAX_FILE_SIZE = 15 * 1024 * 1024


def git(*args: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(ROOT), *args])


def main() -> int:
    if Path(git("rev-parse", "--show-toplevel").decode().strip()).resolve() != ROOT.resolve():
        print("ERROR: unexpected Git root", file=sys.stderr)
        return 2
    files = [
        p.decode("utf-8", "replace")
        for p in git("diff", "--cached", "--name-only", "--diff-filter=ACMR", "-z").split(b"\0")
        if p
    ]
    if not files:
        print("ERROR: nothing staged; refusing empty source audit.")
        return 2
    errors: list[str] = []
    manual: list[str] = []
    totals = 0
    for name in files:
        if BLOCKED_PATH.search(name):
            errors.append(f"{name}: blocked local-only/generated/secret-like path")
            continue
        raw = git("show", ":" + name)
        if Path(name).suffix.lower() in RISKY_EXTENSIONS:
            issue = verify_reviewed_template(name, raw)
            if issue:
                manual.append(f"{name}: {issue}")
        totals += len(raw)
        if len(raw) > MAX_FILE_SIZE:
            errors.append(f"{name}: staged file > 15 MiB")
        if any(pat.search(raw) for pat in SECRET_PATTERNS):
            errors.append(f"{name}: possible private key or credential")
    print(f"Audited {len(files)} staged files ({totals / 1024 / 1024:.1f} MiB).")
    print("Blocked issues:", len(errors))
    for issue in errors[:80]:
        print("  " + issue)
    print("Structured data files still requiring manual review:", len(manual))
    for issue in manual[:50]:
        print("  " + issue)
    if errors or manual:
        print("Do not commit until every flagged item is reviewed and resolved.")
        return 1
    for required in ("apps/HealthOS/pubspec.yaml", "apps/myHealth/pubspec.yaml",
                     "services/gs-api/src/healthos_admin.ts",
                     "services/gs-api/migrations/0002_healthos_admin.sql"):
        if not (ROOT / required).is_file():
            errors.append("missing required current source: " + required)
    if errors:
        for issue in errors: print("  " + issue)
        return 1
    print("PASS: no blocked files or recognised secrets; reviewed templates match original Git content.")
    print("This is a lightweight guard, not a substitute for dedicated secret scanning.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
