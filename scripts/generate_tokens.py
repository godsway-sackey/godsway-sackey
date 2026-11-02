#!/usr/bin/env python3
"""Regenerate Flutter and web design tokens from a single canonical JSON file."""
from pathlib import Path
import json

root = Path(__file__).resolve().parents[1]
packages_dir = root / 'packages'
source = packages_dir / 'gs_brand/tokens/soos.tokens.json'
data = json.loads(source.read_text(encoding='utf-8'))
colors = data['colors']
sizes = data['layout']

out = [
    "// GENERATED FILE — edits are overwritten by scripts/generate_tokens.py.",
    "import 'package:flutter/material.dart';",
    "",
    "abstract final class GsColors {",
]
for k, value in colors.items():
    out.append(f"  static const Color {k} = Color(0xFF{value.lstrip('#').upper()});")
out += [
    "}",
    "",
    "abstract final class GsSizes {",
]
for k, val in sizes.items():
    out.append(f"  static const double {k} = {val}.0;")
out += [
    "}",
    "",
    "// Backward compatibility aliases",
    "typedef SoosColors = GsColors;",
    "typedef SoosSizes = GsSizes;",
    "typedef gsColors = GsColors;",
    "typedef gsSizes = GsSizes;",
    "",
]
(packages_dir / 'gs_brand/lib/src/generated_tokens.dart').write_text('\n'.join(out), encoding='utf-8')

css = ["/* GENERATED FILE — edits are overwritten by scripts/generate_tokens.py. */", ":root {"]
for k, val in colors.items():
    import re
    name = re.sub(r'(?<!^)(?=[A-Z])', '-', k).lower()
    css.append(f"  --gs-{name}: {val};")
    css.append(f"  --soos-{name}: {val};")
for k, val in sizes.items():
    import re
    name = re.sub(r'(?<!^)(?=[A-Z])', '-', k).lower()
    css.append(f"  --gs-{name}: {val}px;")
    css.append(f"  --soos-{name}: {val}px;")
css += ["}", ""]
tokens_css_path = root / 'website/assets/css/tokens.css' if (root / 'website/assets/css').is_dir() else root / 'site/tokens.css'
tokens_css_path.parent.mkdir(parents=True, exist_ok=True)
tokens_css_path.write_text('\n'.join(css), encoding='utf-8')
print('Synced Flutter and CSS SoOS tokens')
