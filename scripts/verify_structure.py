#!/usr/bin/env python3
"""Contract and structure verification for the Godsway Sackey portfolio repository."""
from pathlib import Path
import re, json, sys

root = Path(__file__).resolve().parents[1]
packages_dir = 'packages'

need = [
    'README.md',
    'MANIFEST.json',
    'site/applications/index.html',
    'site/assets/css/site.css',
    'site/manifesto/index.html',
    'site/wealth/index.html',
    'site/index.html',
    'site/brand.md',
    'apps/church/pubspec.yaml',
    'apps/church/lib/main.dart',
    'apps/church/lib/app.dart',
    'apps/church/lib/data/church_demo_store.dart',
    'apps/store/pubspec.yaml',
    'apps/store/lib/main.dart',
    'apps/store/lib/app.dart',
    'apps/qualicode/pubspec.yaml',
    'apps/qualicode/lib/main.dart',
    'apps/extract/pubspec.yaml',
    'apps/extract/lib/main.dart',
    'apps/extract/lib/app.dart',
    'apps/emr/pubspec.yaml',
    'apps/emr/lib/main.dart',
    'apps/emr/lib/app.dart',
    'apps/wealth/pubspec.yaml',
    'apps/wealth/lib/main.dart',
    'apps/wealth/lib/app.dart',
    'apps/smartsusu/pubspec.yaml',
    'apps/smartsusu/lib/main.dart',
    'apps/smartsusu/web/manifest.json',
    f'{packages_dir}/gs_brand/pubspec.yaml',
    f'{packages_dir}/gs_brand/tokens/soos.tokens.json',
    f'{packages_dir}/gs_brand/tokens/gs.tokens.json',
    f'{packages_dir}/gs_brand/lib/src/generated_tokens.dart',
    f'{packages_dir}/gs_ui/lib/src/gs_bottom_nav.dart',
    f'{packages_dir}/gs_ui/lib/src/soos_bottom_nav.dart',
    'backend/wrangler.toml',
    'backend/contracts/HEALTHOS_ADMIN_CONTROL_PLANE_V1.md',
]

errors = []
for f in need:
    if not (root / f).is_file():
        errors.append(f'Missing required file: {f}')

if not errors:
    nav_file = root / f'{packages_dir}/gs_ui/lib/src/gs_bottom_nav.dart'
    if not nav_file.exists():
        nav_file = root / f'{packages_dir}/gs_ui/lib/src/soos_bottom_nav.dart'
    nav = nav_file.read_text()
    church_app = (root / 'apps/church/lib/app.dart').read_text()
    tokens = json.loads((root / f'{packages_dir}/gs_brand/tokens/gs.tokens.json').read_text())

    if 'items.length > 4' not in nav:
        errors.append('Navbar does not reject 5+ items')
    if 'Semantics(' not in nav or 'selected: selected' not in nav:
        errors.append('Navbar missing selection semantics')
    if 'GsSizes.navIcon' not in nav and 'SoosSizes.navIcon' not in nav:
        errors.append('Navbar does not use shared nav icon token')

    for label in ('Home', 'People', 'Attendance', 'Finance'):
        if f"label: '{label}'" not in church_app:
            errors.append(f'Church app nav missing {label}')
    if "label: 'Settings'" in church_app:
        errors.append('Settings must not be a fifth bottom tab')

    if tokens['layout']['navIcon'] < 24 or tokens['layout']['navLabel'] < 12 or tokens['layout']['navHeight'] < 60:
        errors.append('Shared navbar accessibility token below minimum')
    if tokens['colors']['navActiveRed'].lower() != '#b42318':
        errors.append('Selected nav red incorrect')

    for key, value in tokens['colors'].items():
        if value.upper().lstrip('#') not in (root / f'{packages_dir}/gs_brand/lib/src/generated_tokens.dart').read_text():
            errors.append(f'Flutter token not in sync: {key}')

    # Validate website landing page
    site = (root / 'site/applications/index.html').read_text()
    for app_name in ('Church', 'Store', 'QualiCode', 'Extract', 'Wealth', 'SmartSusu', 'EMR', 'HealthOS', 'myHealth'):
        if app_name not in site:
            errors.append(f'Website missing application showcase: {app_name}')

    profile_home = (root / 'site/index.html').read_text()
    if '<h1 class="name-title">Godsway Sackey</h1>' not in profile_home:
        errors.append('Root / must serve consultant profile, not app catalogue')
    if 'href="/applications/"' not in profile_home:
        errors.append('Consultant profile lacks applications link')
    if (root / 'profile').exists() or (root / 'website').exists():
        errors.append('Legacy profile/ or website/ source shadows canonical site/')
    if 'href="https://apps.godsway-sackey.org/smartsusu/"' not in site:
        errors.append('Applications catalogue lacks independent SmartSusu route')

    if 'Godsway Sackey' not in site:
        errors.append('Website missing owner: Godsway Sackey')

if errors:
    print('FAILED:')
    for e in errors:
        print(' -', e)
    sys.exit(1)

print('PASS — Godsway Sackey repository structure, contracts and tokens verified.')
