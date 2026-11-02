#!/usr/bin/env python3
"""Build and deploy Godsway Sackey Flutter PWAs to Cloudflare Pages.

One Pages project per app (gs-<app>.pages.dev), driven by cloudflare/apps.json.
Static asset requests on Cloudflare Pages are free and unlimited and never
invoke a Worker, so this layout costs zero Worker requests and zero KV/D1
reads or writes.

Usage:
  python3 scripts/deploy_apps.py list
  python3 scripts/deploy_apps.py build   [app ...]
  python3 scripts/deploy_apps.py deploy  [app ...] [--skip-build] [--dry-run]
  python3 scripts/deploy_apps.py domains [app ...] [--dry-run]

With no app ids, every app whose release is not "blocked" is selected.
`domains` needs CLOUDFLARE_API_TOKEN (Pages:Edit + DNS:Edit on the zone);
wrangler cannot attach Pages custom domains on its own.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / 'backend/cloudflare/apps.json'
HEADERS_TEMPLATE = ROOT / 'backend/cloudflare/pwa/_headers'
SW_TEMPLATE = ROOT / 'backend/cloudflare/pwa/gs-sw.js'
CF_API = 'https://api.cloudflare.com/client/v4'
REQUIRED_OUTPUT = ('index.html', 'flutter_bootstrap.js', 'main.dart.js', 'manifest.json')


def load_registry() -> dict:
    return json.loads(REGISTRY.read_text(encoding='utf-8'))


def select(registry: dict, ids: list[str], allow_blocked: bool) -> list[dict]:
    apps = {a['id']: a for a in registry['apps']}
    if not ids:
        return [a for a in registry['apps'] if a['release'] != 'blocked']
    unknown = [i for i in ids if i not in apps]
    if unknown:
        sys.exit(f'Unknown app id(s): {", ".join(unknown)}. Known: {", ".join(apps)}')
    chosen = [apps[i] for i in ids]
    for app in chosen:
        if app['release'] == 'blocked' and not allow_blocked:
            sys.exit(f"{app['id']} is blocked: {app.get('blocked_reason', '')}\n"
                     'Re-run with --allow-blocked only after the blocker is resolved.')
    return chosen


def run(cmd: list[str], cwd: Path | None = None, dry: bool = False) -> subprocess.CompletedProcess:
    print('  $ ' + ' '.join(cmd))
    if dry:
        return subprocess.CompletedProcess(cmd, 0, '', '')
    return subprocess.run(cmd, cwd=cwd, check=True, text=True)


def output_dir(app: dict) -> Path:
    return ROOT / app['path'] / 'build/web'


def build(app: dict, dry: bool) -> None:
    print(f"\n>>> Building {app['name']} ({app['path']})")
    cwd = ROOT / app['path']
    run(['flutter', 'pub', 'get'], cwd=cwd, dry=dry)
    # --no-web-resources-cdn bundles CanvasKit so the PWA works fully offline
    # and never calls Google's CDN on first load.
    run(['flutter', 'build', 'web', '--release', '--base-href', '/',
         '--no-web-resources-cdn', '--no-wasm-dry-run'], cwd=cwd, dry=dry)
    if not dry:
        stage(app)


def stage(app: dict) -> None:
    out = output_dir(app)
    if SW_TEMPLATE.is_file():
        shutil.copy2(SW_TEMPLATE, out / 'gs-sw.js')
        shutil.copy2(SW_TEMPLATE, out / 'flutter_service_worker.js')
    missing = [f for f in REQUIRED_OUTPUT if not (out / f).is_file()]
    if missing:
        sys.exit(f"{app['id']}: build output incomplete, missing {missing}")
    headers = HEADERS_TEMPLATE.read_text(encoding='utf-8')
    if app['visibility'] == 'owner-only':
        headers += '\n/*\n  X-Robots-Tag: noindex, nofollow\n'
        (out / 'robots.txt').write_text('User-agent: *\nDisallow: /\n', encoding='utf-8')
    (out / '_headers').write_text(headers, encoding='utf-8')
    release = {
        'app': app['id'],
        'project': app['project'],
        'commit': git_commit(),
        'release': app['release'],
    }
    (out / 'gs-release.json').write_text(json.dumps(release, indent=2), encoding='utf-8')
    print(f"  staged {out.relative_to(ROOT)} (_headers, gs-release.json)")


def git_commit() -> str:
    try:
        return subprocess.check_output(['git', 'rev-parse', '--short', 'HEAD'], cwd=ROOT, text=True).strip()
    except Exception:
        return 'unknown'


def ensure_project(app: dict, branch: str, dry: bool) -> None:
    cmd = ['wrangler', 'pages', 'project', 'create', app['project'], '--production-branch', branch]
    print('  $ ' + ' '.join(cmd))
    if dry:
        return
    result = subprocess.run(cmd, cwd=ROOT, text=True, capture_output=True)
    combined = (result.stdout + result.stderr).lower()
    if result.returncode == 0:
        print(f"  created Pages project {app['project']}")
    elif 'already exists' in combined or 'already in use' in combined or '8000002' in combined:
        print(f"  Pages project {app['project']} already exists")
    else:
        print(result.stdout + result.stderr)
        sys.exit(f"Could not create Pages project {app['project']}")


def deploy(app: dict, registry: dict, skip_build: bool, dry: bool) -> None:
    if not skip_build:
        build(app, dry)
    elif not dry:
        stage(app)
    print(f"\n>>> Deploying {app['name']} -> https://{app['project']}.pages.dev")
    ensure_project(app, registry['production_branch'], dry)
    run(['wrangler', 'pages', 'deploy', str(output_dir(app)),
         '--project-name', app['project'],
         '--branch', registry['production_branch'],
         '--commit-hash', git_commit(),
         '--commit-message', f"{app['id']} release {git_commit()}",
         '--commit-dirty=true'], cwd=ROOT, dry=dry)


def cf_request(method: str, path: str, token: str, body: dict | None = None) -> dict:
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(CF_API + path, data=data, method=method, headers={
        'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read())
    except urllib.error.HTTPError as err:
        return json.loads(err.read() or b'{}') | {'success': False, 'status': err.code}


def attach_domains(apps: list[dict], registry: dict, dry: bool) -> None:
    token = os.environ.get('CLOUDFLARE_API_TOKEN')
    if not token:
        print('CLOUDFLARE_API_TOKEN is not set. Attach each domain in the dashboard instead:')
        for app in apps:
            print(f"  Workers & Pages > {app['project']} > Custom domains > {app['domain']}")
        return
    account = registry['account_id']
    zones = cf_request('GET', f"/zones?name={registry['zone']}", token)
    if not zones.get('success') or not zones.get('result'):
        sys.exit(f"Zone {registry['zone']} not visible to this token: {zones.get('errors')}")
    zone_id = zones['result'][0]['id']
    for app in apps:
        target = f"{app['project']}.pages.dev"
        print(f"\n>>> {app['domain']} -> {target}")
        if dry:
            print('  [dry-run] would add Pages domain and proxied CNAME')
            continue
        added = cf_request('POST', f"/accounts/{account}/pages/projects/{app['project']}/domains",
                           token, {'name': app['domain']})
        print('  pages domain: ' + ('added' if added.get('success') else f"{added.get('errors')}"))
        existing = cf_request('GET', f"/zones/{zone_id}/dns_records?name={app['domain']}", token)
        records = existing.get('result') or []
        if any(r['type'] == 'CNAME' and r['content'] == target for r in records):
            print('  dns: CNAME already correct')
        elif records:
            print(f"  dns: {app['domain']} already has records {[(r['type'], r['content']) for r in records]}; "
                  'not overwriting. Fix manually.')
        else:
            made = cf_request('POST', f'/zones/{zone_id}/dns_records', token, {
                'type': 'CNAME', 'name': app['domain'], 'content': target, 'proxied': True,
                'comment': f"Pages: {app['project']}"})
            print('  dns: ' + ('CNAME created' if made.get('success') else f"{made.get('errors')}"))


def main() -> None:
    print(
        "WARNING: scripts/deploy_apps.py is DEPRECATED. The multi-project layout has been "
        "consolidated into ONE Cloudflare Pages project ('apps-godsway-sackey').\n"
        "Please use canonical entry points:\n"
        "  - Build:  bash scripts/build_gs_app_hub.sh\n"
        "  - Deploy: bash scripts/deploy_gs_app_hub.sh\n",
        file=sys.stderr,
    )
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('command', choices=['list', 'build', 'deploy', 'domains'])
    parser.add_argument('apps', nargs='*')
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--skip-build', action='store_true')
    parser.add_argument('--allow-blocked', action='store_true')
    args = parser.parse_args()

    registry = load_registry()
    if args.command == 'list':
        for a in registry['apps']:
            print(f"{a['id']:<10} {a['project']:<14} {a['domain']:<32} {a['visibility']:<11} {a['release']}")
        return
    if args.command != 'build' and not args.dry_run and shutil.which('wrangler') is None:
        sys.exit("'wrangler' not found on PATH (npm install -g wrangler)")

    apps = select(registry, args.apps, args.allow_blocked)
    for app in apps:
        if args.command == 'build':
            build(app, args.dry_run)
        elif args.command == 'deploy':
            deploy(app, registry, args.skip_build, args.dry_run)
    if args.command == 'domains':
        attach_domains(apps, registry, args.dry_run)

    if args.command == 'deploy':
        print('\nDone. Live preview URLs:')
        for app in apps:
            print(f"  https://{app['project']}.pages.dev   (custom: https://{app['domain']})")


if __name__ == '__main__':
    main()

