#!/usr/bin/env python3
"""Build and deploy *only HealthOS* to a non-production Cloudflare Pages branch.

From the repo root (in the isolated preview worktree):
    python3 scripts/deploy_healthos_preview.py build
    npx wrangler whoami
    python3 scripts/deploy_healthos_preview.py deploy --skip-build

Never deploys to main, changes DNS, or modifies other Pages projects.
Only synthetic/training data should be used in this unauthenticated preview.
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
from pathlib import Path

from deploy_gs_app_hub import stage_app, flutter_disables_legacy_service_worker

ROOT = Path(__file__).resolve().parents[1]
STAGE = ROOT / ".healthos-pages-preview"
PROJECT = "apps-godsway-sackey"
PREVIEW_BRANCH = "preview-healthos-overview-20261104"
REQUIRED = (
    "healthos/index.html",
    "healthos/manifest.json",
    "healthos/flutter_bootstrap.js",
    "healthos/main.dart.js",
    "healthos/gs-hub-sw.js",
    "healthos/gs-hub-release.json",
    "healthos/auth/action/index.html",
    "auth/action/index.html",
)


def git(*args: str) -> str:
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def check_source() -> str:
    head = git("rev-parse", "HEAD")
    source_ref = "refs/remotes/origin/" + PREVIEW_BRANCH
    try:
        expected = git("rev-parse", source_ref)
    except subprocess.CalledProcessError as error:
        raise RuntimeError(
            f"Missing {source_ref}. Run 'git fetch origin --prune' first."
        ) from error
    if head != expected:
        raise RuntimeError(
            f"Refusing to deploy unreviewed revision {head[:12]}. "
            f"Check out {source_ref} in a separate QA worktree first."
        )
    return head


def verify_stage() -> None:
    if not STAGE.is_dir():
        raise RuntimeError("No staged preview. Run the build action first.")
    missing = [rel for rel in REQUIRED if not (STAGE / rel).is_file()]
    if missing:
        raise RuntimeError(f"Incomplete HealthOS preview: {missing}")
    manifest = json.loads((STAGE / "healthos/manifest.json").read_text())
    for key in ("id", "scope", "start_url"):
        if manifest.get(key) != "/healthos/":
            raise RuntimeError(f"Wrong {key}: {manifest.get(key)!r}")
    if '<base href="/healthos/">' not in (
        STAGE / "healthos/index.html"
    ).read_text():
        raise RuntimeError("HealthOS build base href is not /healthos/")
    unexpected = [
        item.name for item in STAGE.iterdir()
        if item.name not in {"healthos", "auth", "index.html", "_headers"}
    ]
    if unexpected:
        raise RuntimeError(f"Unexpected files/apps in preview root: {unexpected}")


def build(head: str) -> None:
    if STAGE.exists():
        shutil.rmtree(STAGE)
    STAGE.mkdir(parents=True)
    try:
        stage_app(
            STAGE, "healthos", "HealthOS", "HealthOS", "Training preview",
            head[:12], disable_legacy_worker=flutter_disables_legacy_service_worker()
        )
        action = ROOT / "apps/HealthOS/web/action/index.html"
        if not action.is_file():
            raise RuntimeError("Missing HealthOS authentication action handler")
        for rel in ("auth/action/index.html", "healthos/auth/action/index.html"):
            destination = STAGE / rel
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(action, destination)
        (STAGE / "index.html").write_text(
            '<!doctype html><html lang="en"><head><meta charset="utf-8">'
            '<meta name="robots" content="noindex,nofollow">'
            '<title>HealthOS test preview</title></head><body>'
            '<a href="/healthos/">Open HealthOS</a></body></html>',
            encoding="utf-8"
        )
        (STAGE / "_headers").write_text(
            "/*\n  X-Robots-Tag: noindex, nofollow\n"
            "  X-Content-Type-Options: nosniff\n"
            "/healthos/index.html\n  Cache-Control: no-cache\n",
            encoding="utf-8"
        )
        verify_stage()
    except Exception:
        # Leave diagnostics/built output accessible, but never deploy it if
        # verification did not finish.
        raise
    print(f"Verified isolated HealthOS preview build at {STAGE}")


def deploy(head: str) -> None:
    verify_stage()
    if not shutil.which("npx"):
        raise RuntimeError("npx is unavailable. Install Node.js first.")
    command = [
        "npx", "--yes", "wrangler@4", "pages", "deploy", str(STAGE),
        "--project-name", PROJECT,
        "--branch", PREVIEW_BRANCH,
        "--commit-hash", head,
        "--commit-message", "HealthOS current admin Overview preview",
    ]
    print("Deploying ONLY to Pages PREVIEW branch:", PREVIEW_BRANCH, flush=True)
    subprocess.run(command, cwd=ROOT, check=True)
    print("Read Wrangler output for the confirmed unique Cloudflare preview URL.")
    print("Expected branch alias after successful deploy:")
    print(f"https://{PREVIEW_BRANCH}.{PROJECT}.pages.dev/healthos/")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("plan", "build", "deploy"))
    parser.add_argument(
        "--skip-build", action="store_true",
        help="Deploy already verified local stage rather than rebuilding"
    )
    args = parser.parse_args()
    head = check_source()
    print(f"Source verified: {head[:12]}; project: {PROJECT}; preview: {PREVIEW_BRANCH}")
    if args.action == "plan":
        print("Root staging: .healthos-pages-preview; app route /healthos/")
        print("No other app or production branch is built or deployed.")
        return
    if args.action == "build" or not args.skip_build:
        build(head)
    if args.action == "deploy":
        deploy(head)


if __name__ == "__main__":
    main()
