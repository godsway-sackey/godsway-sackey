#!/usr/bin/env python3
"""Build, verify and deploy all nine public GS Flutter apps to ONE Pages project.

    python3 scripts/deploy_gs_app_hub.py plan
    python3 scripts/deploy_gs_app_hub.py build
    python3 scripts/deploy_gs_app_hub.py verify
    python3 scripts/deploy_gs_app_hub.py deploy --skip-build

Canonical wrappers:
    bash scripts/build_gs_app_hub.sh
    bash scripts/deploy_gs_app_hub.sh

The hub excludes GS Console and does not modify the existing website or
individual Church/Store Pages projects. No application source is deleted.
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "dist-gs-apps"
PROJECT = "apps-godsway-sackey"
LOGS_DIR = ROOT / ".build-logs"
APPS = (
    ("church", "church", "Church", "Pilot", "Membership, attendance and cashbook"),
    ("store", "store", "Store", "Pilot", "Point of sale, inventory and credit"),
    ("wealth", "wealth", "Wealth", "Preview", "Pension and tax planning"),
    ("smartsusu", "smartsusu", "SmartSusu", "Preview", "Daily, weekly and monthly savings planner"),
    ("extract", "extract", "Extract", "Preview", "Document extraction and review"),
    ("qualicode", "qualicode", "QualiCode", "Foundation preview", "Research coding; incomplete features remain restricted"),
    ("emr", "emr", "EMR", "Synthetic demo", "Electronic records demonstration; synthetic data only"),
    ("healthos", "HealthOS", "HealthOS", "Training preview", "CHPS and facility EMR; synthetic data only"),
    ("myhealth", "myHealth", "myHealth", "Training preview", "Patient and family companion; synthetic data only"),
)
REQUIRED = ("index.html", "manifest.json", "flutter_bootstrap.js", "main.dart.js", "favicon.png")
MAX_FILES = 20000
MAX_FILE_BYTES = 25 * 1024 * 1024


def command(*args: str, cwd: Path = ROOT, log_file: Path | None = None) -> None:
    cmd_str = " ".join(args)
    print("  $ " + cmd_str, flush=True)
    if log_file:
        with open(log_file, "a", encoding="utf-8") as f:
            f.write(f"\n--- Running: {cmd_str} ---\n")
            f.flush()
            result = subprocess.run(args, cwd=cwd, stdout=f, stderr=subprocess.STDOUT)
            if result.returncode != 0:
                raise RuntimeError(
                    f"Command failed with exit code {result.returncode}: {cmd_str}\n"
                    f"See detailed logs at: {log_file}"
                )
    else:
        subprocess.run(args, cwd=cwd, check=True)


def revision() -> str:
    ignored = subprocess.run(["git", "check-ignore", "-q", "apps/church"],
                             cwd=ROOT, capture_output=True)
    if ignored.returncode == 0:
        return "local-app-source"
    cp = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT,
                        capture_output=True, text=True)
    return cp.stdout.strip() if cp.returncode == 0 else "local"


def worker(slug: str, rev: str) -> str:
    base = "/" + slug + "/"
    cache_prefix = "gs-hub-" + slug + "-"
    text = r"""
const BASE = __BASE__;
const PREFIX = __PREFIX__;
const CACHE = __CACHE__;
const PRECACHE = __PRECACHE__;
self.addEventListener('message', event => {
  if (event.data && event.data.action === 'skipWaiting') self.skipWaiting();
});
self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE)
    .then(cache => cache.addAll(PRECACHE))
    .then(() => self.skipWaiting()));
});
self.addEventListener('activate', event => {
  event.waitUntil(caches.keys().then(keys => Promise.all(
    keys.filter(k => k.startsWith(PREFIX) && k !== CACHE)
        .map(k => caches.delete(k))
  )).then(() => self.clients.claim()));
});
self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin || !url.pathname.startsWith(BASE)) return;
  if (event.request.mode === 'navigate') {
    event.respondWith(fetch(event.request).catch(async () =>
      (await caches.match(BASE + 'index.html')) ||
      new Response('Offline shell not yet cached', {status: 503})
    ));
    return;
  }
  event.respondWith(caches.match(event.request).then(async cached => {
    if (cached) return cached;
    const network = await fetch(event.request);
    if (network.ok && network.type === 'basic') {
      const copy = network.clone();
      event.waitUntil(caches.open(CACHE).then(c => c.put(event.request, copy)));
    }
    return network;
  }));
});
"""
    return (text.replace("__BASE__", json.dumps(base))
                .replace("__PREFIX__", json.dumps(cache_prefix))
                .replace("__CACHE__", json.dumps(cache_prefix + rev))
                .replace("__PRECACHE__", json.dumps([
                    base + "index.html", base + "manifest.json",
                    base + "flutter_bootstrap.js", base + "main.dart.js"
                ])))


def flutter_disables_legacy_service_worker() -> bool:
    help_result = subprocess.run(
        ["flutter", "build", "web", "--help", "--verbose"],
        capture_output=True, text=True, check=False,
    )
    if help_result.returncode != 0:
        raise RuntimeError("Could not inspect installed Flutter web build options: " +
                           (help_result.stderr or help_result.stdout)[-600:])
    return "--pwa-strategy" in (help_result.stdout + help_result.stderr)


def stage_app(stage: Path, slug: str, folder: str, name: str,
              status: str, rev: str, disable_legacy_worker: bool,
              log_file: Path | None = None) -> None:
    source = ROOT / "apps" / folder
    if not (source / "pubspec.yaml").exists():
        raise RuntimeError("Missing application: " + str(source))

    # Never silently create files in tracked app source during hub builds.
    app_bs = source / "web" / "flutter_bootstrap.js"
    if not app_bs.is_file():
        raise RuntimeError(
            f"Missing tracked Flutter bootstrap: {app_bs}. "
            "Restore or review the source file before building."
        )

    command("flutter", "pub", "get", cwd=source, log_file=log_file)
    build_args = [
        "flutter", "build", "web", "--release",
        "--base-href", "/" + slug + "/", "--no-web-resources-cdn",
    ]
    if disable_legacy_worker:
        build_args.append("--pwa-strategy=none")
    if slug in ("healthos", "myhealth"):
        api = os.environ.get("HEALTHOS_API_ORIGIN", "").strip().rstrip("/")
        if api:
            from urllib.parse import urlparse
            parsed = urlparse(api)
            if parsed.scheme != "https" or not parsed.hostname or parsed.username:
                raise RuntimeError("HEALTHOS_API_ORIGIN must be a verified HTTPS origin")
            build_args += [
                "--dart-define=HEALTHOS_API_ORIGIN=" + api,
                "--dart-define=HEALTHOS_CONTROL_PLANE_ORIGIN=" + api,
            ]
    command(*build_args, cwd=source, log_file=log_file)
    built = source / "build" / "web"
    # Add branded icons to ignored release output, not PWA source web/.
    command(
        sys.executable, str(ROOT / "scripts/generate_app_icons.py"),
        "--build-only", "--app", slug,
        cwd=ROOT, log_file=log_file,
    )
    missing = [part for part in REQUIRED if not (built / part).is_file()]
    if missing:
        raise RuntimeError(slug + ": incomplete build " + repr(missing))
    target = stage / slug
    shutil.copytree(built, target)

    # Scoped manifest
    manifest_file = target / "manifest.json"
    manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
    manifest.update({"id": "/" + slug + "/", "scope": "/" + slug + "/",
                     "start_url": "/" + slug + "/", "name": name,
                     "short_name": name})
    for icon in manifest.get("icons", []):
        if not icon.get("purpose"):
            icon["purpose"] = "any"
    manifest_file.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    # Scoped index.html
    page_path = target / "index.html"
    page = page_path.read_text(encoding="utf-8")
    if '<base href="/' + slug + '/">' not in page:
        raise RuntimeError(slug + ": bad Flutter base href")

    registrations = (
        ("navigator.serviceWorker.register('gs-sw.js'",
         "navigator.serviceWorker.register('gs-hub-sw.js'"),
        ("navigator.serviceWorker.register('sw.js'",
         "navigator.serviceWorker.register('gs-hub-sw.js'"),
    )
    replaced = False
    for old, new in registrations:
        if old in page:
            page = page.replace(old, new)
            replaced = True
    if not replaced:
        if "navigator.serviceWorker.register(" in page:
            raise RuntimeError(slug + ": unfamiliar service worker registration; inspect manually")
        inject = ("<script>if ('serviceWorker' in navigator) {"
                  "navigator.serviceWorker.register('gs-hub-sw.js', "
                  "{scope: '/" + slug + "/'}).catch(console.warn);"
                  "}</script>")
        page = page.replace("</body>", inject + "\n</body>")
    if status in ("Foundation preview", "Synthetic demo", "Training preview"):
        page = page.replace("</head>", '<meta name="robots" content="noindex,nofollow">\n</head>')
    page_path.write_text(page, encoding="utf-8")

    # Sanitize flutter_bootstrap.js if Flutter injected legacy serviceWorkerSettings
    bootstrap_path = target / "flutter_bootstrap.js"
    bootstrap = bootstrap_path.read_text(encoding="utf-8")
    if "serviceWorkerSettings" in bootstrap:
        # Normalize loader call to load without serviceWorkerSettings
        bootstrap = re.sub(
            r"""_flutter\.loader\.load\s*\(\s*\{[^}]*serviceWorkerSettings[^}]*\}\s*\)""",
            "_flutter.loader.load()",
            bootstrap,
        )
        bootstrap_path.write_text(bootstrap, encoding="utf-8")

    # Remove unneeded legacy worker files to avoid origin collisions
    for legacy_name in ("sw.js", "gs-sw.js", "flutter_service_worker.js"):
        legacy = target / legacy_name
        if legacy.exists():
            legacy.unlink()

    # Asset hashing for cache busting
    digest = hashlib.sha256()
    for asset in sorted(p for p in target.rglob("*") if p.is_file()):
        digest.update(asset.relative_to(target).as_posix().encode("utf-8"))
        digest.update(hashlib.sha256(asset.read_bytes()).digest())
    asset_version = digest.hexdigest()[:16]

    (target / "gs-hub-sw.js").write_text(worker(slug, asset_version), encoding="utf-8")
    (target / "gs-hub-release.json").write_text(json.dumps(
        {"app": slug, "revision": rev, "asset_version": asset_version,
         "status": status, "scope": "/" + slug + "/"},
        indent=2) + "\n", encoding="utf-8")


def root_page(stage: Path, rev: str) -> None:
    # Copy assets for consistent branding
    assets_src = ROOT / "site" / "assets"
    if assets_src.is_dir():
        assets_dst = stage / "assets"
        if assets_dst.exists():
            shutil.rmtree(assets_dst)
        shutil.copytree(assets_src, assets_dst)

    cards = []
    for slug, folder, name, status, description in APPS:
        cards.append(f'''        <a class="hub-card" href="/{slug}/">
          <span class="hub-pill">{html.escape(status)}</span>
          <h2>{html.escape(name)}</h2>
          <p>{html.escape(description)}</p>
          <span class="hub-path">/{slug}/</span>
        </a>''')

    template_file = ROOT / "site" / "applications" / "index.html"
    if template_file.is_file():
        page = template_file.read_text(encoding="utf-8")
        # The PWA origin is distinct. Public links must return to the profile
        # site, not to nonexistent /applications or /manifesto routes here.
        for route in ("/", "/applications/", "/manifesto/",
                      "/privacy-policy/", "/terms-of-service/"):
            page = page.replace(f'href="{route}"',
                                f'href="https://godsway-sackey.org{route}"')
        page = page.replace("</head>",
                            '<meta name="robots" content="noindex,nofollow">\n</head>')
        # Replace the grid content with local paths
        grid_start = '<div class="hub-grid">'
        grid_end = '<!-- Consultancy and Customisation Section -->'
        if grid_start in page and grid_end in page:
            pre = page[:page.index(grid_start) + len(grid_start)]
            post = page[page.index(grid_end):]
            page = pre + "\n" + "\n".join(cards) + "\n      </div>\n\n      " + post
    else:
        page = r"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<title>Applications — Godsway Sackey</title>
<link rel="stylesheet" href="/assets/css/site.css">
<style>
.hub-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(235px,1fr));gap:16px;margin:24px 0 32px}
.hub-card{display:block;background:#fff;border:1px solid #dbe4e8;border-radius:16px;padding:22px;color:inherit;text-decoration:none;transition:box-shadow .2s ease,border-color .2s ease,transform .15s ease}
.hub-card:focus-visible,.hub-card:hover{outline:2px solid #137184;outline-offset:2px;box-shadow:0 8px 24px rgba(19,113,132,.12);border-color:#137184;transform:translateY(-2px)}
.hub-card h2{margin:12px 0 8px;font-size:1.35rem;color:#1a3040}
.hub-card p{color:#526575;min-height:3em;line-height:1.45;margin:0;font-size:.95rem}
.hub-pill{border-radius:99px;background:#e8eff3;padding:5px 12px;font-size:.76rem;font-weight:600;color:#1e3a5f;display:inline-block}
.hub-path{font-family:ui-monospace,SFMono-Regular,Consolas,monospace;color:#116778;font-size:.85rem;display:inline-block;margin-top:8px}
</style></head><body><main style="max-width:1120px;margin:auto;padding:40px 20px">
<h1>Godsway Sackey Applications</h1>
<p style="color:#526575;line-height:1.55;max-width:850px">Nine separate application workspaces in controlled testing. Do not enter real patient, financial, research-participant, or other confidential records into this test environment. Local storage and security capabilities vary by app; never enter real records in previews.</p>
<div class="hub-grid">__CARDS__</div>
</main></body></html>""".replace("__CARDS__", "\n".join(cards))

    (stage / "index.html").write_text(page, encoding="utf-8")
    headers = [
        "/*",
        "  X-Content-Type-Options: nosniff",
        "  Referrer-Policy: strict-origin-when-cross-origin",
        "  X-Frame-Options: DENY",
        "  Strict-Transport-Security: max-age=31536000; includeSubDomains",
        "  X-Robots-Tag: noindex, nofollow",
        "  Content-Security-Policy: default-src 'self' https: data: blob: 'unsafe-inline' 'unsafe-eval'; connect-src 'self' https: wss:; font-src 'self' https: data:; img-src 'self' https: data: blob:;",
        "/",
        "  Cache-Control: no-cache, no-store, must-revalidate",
        "  Pragma: no-cache",
        "/index.html",
        "  Cache-Control: no-cache, no-store, must-revalidate",
        "  Pragma: no-cache",
    ]
    for slug, *_ in APPS:
        headers.extend((
            f"/{slug}/",
            "  Cache-Control: no-cache, no-store, must-revalidate",
            "  Pragma: no-cache",
        ))
        for part in ("index.html", "manifest.json", "flutter_bootstrap.js",
                     "gs-hub-sw.js", "main.dart.js", "gs-hub-release.json"):
            headers.extend((
                f"/{slug}/{part}",
                "  Cache-Control: no-cache, no-store, must-revalidate",
                "  Pragma: no-cache",
            ))
    for path_str in ("/auth/action/", "/auth/action/index.html",
                     "/healthos/auth/action/", "/healthos/auth/action/index.html"):
        headers.extend((
            path_str,
            "  Cache-Control: no-cache, no-store, must-revalidate",
            "  Pragma: no-cache",
        ))
    (stage / "_headers").write_text("\n".join(headers) + "\n", encoding="utf-8")
    (stage / "gs-hub-release.json").write_text(json.dumps(
        {"project": PROJECT, "revision": rev, "apps": [a[0] for a in APPS]},
        indent=2) + "\n", encoding="utf-8")


def stage_auth_action_handler(stage: Path) -> None:
    source_action = ROOT / "apps" / "HealthOS" / "web" / "action" / "index.html"
    if not source_action.is_file():
        raise RuntimeError(f"Missing action handler template at {source_action}")
    
    # 1. Global /auth/action/
    global_target = stage / "auth" / "action"
    global_target.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source_action, global_target / "index.html")

    # 2. Scoped /healthos/auth/action/
    healthos_target = stage / "healthos" / "auth" / "action"
    healthos_target.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source_action, healthos_target / "index.html")


def verify(path: Path) -> None:
    if not (path / "index.html").is_file():
        raise RuntimeError("Missing app hub root page")
    if not (path / "_headers").is_file():
        raise RuntimeError("Missing edge _headers file")
    if not (path / "auth" / "action" / "index.html").is_file():
        raise RuntimeError("Missing /auth/action/index.html handler")
    for slug, folder, name, status, description in APPS:
        target = path / slug
        for f in (*REQUIRED, "gs-hub-sw.js", "gs-hub-release.json"):
            if not (target / f).is_file():
                raise RuntimeError(f"{slug}: missing {f} in build stage")
        manifest = json.loads((target / "manifest.json").read_text(encoding="utf-8"))
        for k in ("id", "scope", "start_url"):
            if manifest.get(k) != "/" + slug + "/":
                raise RuntimeError(f"{slug}: incorrect manifest {k} = {manifest.get(k)!r}")
        page = (target / "index.html").read_text(encoding="utf-8")
        if '<base href="/' + slug + '/">' not in page:
            raise RuntimeError(f"{slug}: bad base href")
        if "gs-hub-sw.js" not in page:
            raise RuntimeError(f"{slug}: PWA service worker not registered")
    files = [p for p in path.rglob("*") if p.is_file()]
    if len(files) > MAX_FILES:
        raise RuntimeError("Cloudflare Pages file count exceeded: " + str(len(files)))
    oversized = [p for p in files if p.stat().st_size > MAX_FILE_BYTES]
    if oversized:
        raise RuntimeError("Cloudflare Pages 25MiB/file limit: " + repr(oversized))
    print(f"PASS: all {len(APPS)} path-scoped apps and hub verified; total files: {len(files)}")


def build(only_apps: list[str] | None = None) -> None:
    LOGS_DIR.mkdir(parents=True, exist_ok=True)
    # 1. Stage builds. Branded icons are generated per app into ignored
    # build/web/ output, never the tracked apps/*/web/ source.
    stage = Path(tempfile.mkdtemp(prefix=".gs-hub-staging-", dir=ROOT))
    prior = ROOT / ".gs-hub-previous"
    rev = revision()
    disable_legacy_worker = flutter_disables_legacy_service_worker()
    print("Flutter legacy PWA worker flag:", "supported; using none" if
          disable_legacy_worker else "not available; inspecting generated bootstrap")

    build_success = False
    start_total = time.time()
    try:
        for idx, (slug, folder, name, status, _) in enumerate(APPS, 1):
            if only_apps and slug not in only_apps and (OUTPUT / slug).is_dir():
                print(f"\n[{idx}/{len(APPS)}] Reusing existing /{slug}/ from dist-gs-apps...", flush=True)
                shutil.copytree(OUTPUT / slug, stage / slug)
                continue
            app_start = time.time()
            log_path = LOGS_DIR / f"{slug}.log"
            if log_path.exists():
                log_path.unlink()
            print(f"\n[{idx}/{len(APPS)}] Building /{slug}/ (apps/{folder})...", flush=True)
            stage_app(stage, slug, folder, name, status, rev,
                      disable_legacy_worker, log_file=log_path)
            duration = int(time.time() - app_start)
            print(f"  ✓ /{slug}/ built in {duration}s (logs: .build-logs/{slug}.log)", flush=True)

        root_page(stage, rev)
        stage_auth_action_handler(stage)
        verify(stage)

        # Atomic promotion
        if prior.exists():
            shutil.rmtree(prior)
        if OUTPUT.exists():
            OUTPUT.rename(prior)
        stage.rename(OUTPUT)
        build_success = True
        if prior.exists():
            shutil.rmtree(prior)
        total_duration = int(time.time() - start_total)
        print(f"\n✓ GS App Hub successfully built in {total_duration}s: {OUTPUT}")
    except Exception as err:
        print(f"\nERROR: Hub build failed: {err}", file=sys.stderr)
        print(f"Diagnostic note: Staging directory preserved at: {stage}", file=sys.stderr)
        if prior.exists() and not OUTPUT.exists():
            prior.rename(OUTPUT)
        raise
    finally:
        if build_success and stage.exists():
            shutil.rmtree(stage)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("plan", "build", "verify", "deploy"))
    parser.add_argument("--skip-build", action="store_true")
    parser.add_argument("--app", dest="apps", action="append", help="Build/update only specified app slug(s)")
    args = parser.parse_args()
    if args.action == "plan":
        for slug, folder, name, status, _ in APPS:
            print(f"/{slug}/ <- apps/{folder} ({status})")
        return
    if args.action == "build":
        build(only_apps=args.apps)
    elif args.action == "verify":
        verify(OUTPUT)
    elif args.action == "deploy":
        if not args.skip_build:
            build(only_apps=args.apps)
        verify(OUTPUT)
        print(f"\n>>> Deploying {OUTPUT} to Cloudflare Pages project '{PROJECT}'...", flush=True)
        command("npx", "wrangler", "pages", "deploy", str(OUTPUT),
                "--project-name", PROJECT, "--branch", "main")


if __name__ == "__main__":
    main()
