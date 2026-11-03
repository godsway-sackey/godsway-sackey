#!/usr/bin/env python3
"""Generate crisp, distinctive, anti-aliased PWA icons and favicons for Godsway Sackey apps.

When called manually, replaces the default Flutter favicons and generic Icon-*.png
with bespoke, branded iconography for:
  - Church (Royal Purple #7C3AED with Church & Cross silhouette)
  - Store (Vibrant Teal #0D9488 with Retail Storefront & Register Bag)
  - Wealth (Rich Emerald #059669 with Financial Growth & Coin Vault)
  - Extract (Royal Blue #1D4ED8 with Document & Optical Data Grid)
  - QualiCode (Deep Indigo #4338CA with Qualitative Tag & Research Nodes)
  - EMR (Clinical Crimson #BE123C with Health Cross & Patient Shield)

Renders at 2048x2048 supersampled canvas and downscales with Lanczos for razor-sharp edges
at 512x512, 192x192, and 64x64 favicon sizes.
"""
from __future__ import annotations

import argparse
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]

# Palette definitions
PALETTE = {
    'church': {'bg': '#7C3AED', 'accent': '#A78BFA', 'fg': '#FFFFFF'},
    'store': {'bg': '#0D9488', 'accent': '#2DD4BF', 'fg': '#FFFFFF'},
    'wealth': {'bg': '#2563EB', 'accent': '#93C5FD', 'fg': '#FFFFFF'},
    'smartsusu': {'bg': '#059669', 'accent': '#34D399', 'fg': '#FFFFFF'},
    'extract': {'bg': '#1D4ED8', 'accent': '#60A5FA', 'fg': '#FFFFFF'},
    'qualicode': {'bg': '#4338CA', 'accent': '#818CF8', 'fg': '#FFFFFF'},
    'emr': {'bg': '#BE123C', 'accent': '#FB7185', 'fg': '#FFFFFF'},
    'healthos': {'bg': '#0D9488', 'accent': '#5EEAD4', 'fg': '#FFFFFF'},
    'myhealth': {'bg': '#FF4B00', 'accent': '#FED7AA', 'fg': '#FFFFFF'},
}


def create_supersampled_icon(app_id: str, maskable: bool = False, is_favicon: bool = False) -> Image.Image:
    # 2048x2048 canvas for 4x supersampling relative to 512
    size = 2048
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    theme = PALETTE.get(app_id, {'bg': '#14B8A6', 'accent': '#5EEAD4', 'fg': '#FFFFFF'})
    bg_color = theme['bg']
    fg_color = theme['fg']
    accent_color = theme['accent']

    if is_favicon:
        # Favicons in browser tabs: gentle rounded rectangle
        margin = int(size * 0.05)
        radius = int(size * 0.22)
        rect = [margin, margin, size - margin, size - margin]
        draw.rounded_rectangle(rect, radius=radius, fill=bg_color)
        inner_margin = margin + 24
        inner_rect = [inner_margin, inner_margin, size - inner_margin, size - inner_margin]
        draw.rounded_rectangle(inner_rect, radius=max(10, radius - 20), outline=accent_color, width=16)
        scale = 0.95
    else:
        # Full bleed background for all PWA icons (standard & maskable).
        # Any transparent pixel in a PWA icon triggers Android to wrap it in an ugly white badge.
        # Edge-to-edge solid brand color guarantees Android clips the launcher icon cleanly without white.
        draw.rectangle([0, 0, size, size], fill=bg_color)
        # Maskable safe zone is central 80% circle (radius 0.4 * size)
        scale = 0.65 if maskable else 0.75

    cx, cy = size // 2, size // 2

    if app_id == 'church':
        _draw_church_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'store':
        _draw_store_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'wealth' or app_id == 'smartsusu':
        _draw_wealth_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'extract':
        _draw_extract_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'qualicode':
        _draw_qualicode_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'emr':
        _draw_emr_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'healthos':
        _draw_healthos_icon(draw, cx, cy, scale, fg_color, accent_color)
    elif app_id == 'myhealth':
        _draw_myhealth_icon(draw, cx, cy, scale, fg_color, accent_color)

    return img


def _draw_church_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Church architecture: central tower, cross, sanctuary body, arched door
    # Central Cross atop tower
    cross_top = cy - int(560 * s)
    cross_bot = cy - int(240 * s)
    cross_width = int(64 * s)
    draw.rectangle([cx - cross_width // 2, cross_top, cx + cross_width // 2, cross_bot], fill=fg)
    
    cross_bar_y = cy - int(450 * s)
    cross_arm_w = int(240 * s)
    draw.rectangle([cx - cross_arm_w // 2, cross_bar_y - cross_width // 2,
                    cx + cross_arm_w // 2, cross_bar_y + cross_width // 2], fill=fg)

    # Steeple triangle
    steeple_pts = [
        (cx, cy - int(240 * s)),
        (cx - int(180 * s), cy - int(20 * s)),
        (cx + int(180 * s), cy - int(20 * s)),
    ]
    draw.polygon(steeple_pts, fill=fg)

    # Central Tower Body
    tower_rect = [cx - int(160 * s), cy - int(20 * s), cx + int(160 * s), cy + int(480 * s)]
    draw.rectangle(tower_rect, fill=fg)

    # Main Sanctuary Wings
    wing_w = int(480 * s)
    wing_top = cy + int(120 * s)
    wing_bot = cy + int(480 * s)
    draw.rectangle([cx - wing_w, wing_top, cx + wing_w, wing_bot], fill=fg)

    # Roof slopes for wings
    left_roof = [(cx - wing_w, wing_top), (cx - int(160 * s), wing_top - int(100 * s)), (cx - int(160 * s), wing_top)]
    right_roof = [(cx + wing_w, wing_top), (cx + int(160 * s), wing_top - int(100 * s)), (cx + int(160 * s), wing_top)]
    draw.polygon(left_roof, fill=fg)
    draw.polygon(right_roof, fill=fg)

    # Arched entrance doorway
    door_w = int(120 * s)
    door_h = int(240 * s)
    door_rect = [cx - door_w // 2, cy + int(480 * s) - door_h, cx + door_w // 2, cy + int(480 * s)]
    draw.rounded_rectangle(door_rect, radius=int(60 * s), fill=accent)

    # Rose window / circular stained glass on tower
    rw_r = int(55 * s)
    draw.ellipse([cx - rw_r, cy + int(80 * s) - rw_r, cx + rw_r, cy + int(80 * s) + rw_r], fill=accent)


def _draw_store_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Modern Storefront Awning & Shopping Bag
    # Awning Canopy
    awn_top = cy - int(480 * s)
    awn_bot = cy - int(260 * s)
    awn_w = int(520 * s)

    # Scalloped awning stripes
    draw.rounded_rectangle([cx - awn_w, awn_top, cx + awn_w, awn_bot], radius=int(30 * s), fill=fg)
    
    # Store Building / Bag Body
    body_top = awn_bot + int(40 * s)
    body_bot = cy + int(480 * s)
    body_w = int(440 * s)
    draw.rounded_rectangle([cx - body_w, body_top, cx + body_w, body_bot], radius=int(40 * s), fill=fg)

    # Wide display window / counter
    win_margin = int(60 * s)
    win_rect = [cx - body_w + win_margin, body_top + win_margin, cx + body_w - win_margin, body_bot - win_margin]
    draw.rounded_rectangle(win_rect, radius=int(30 * s), fill=accent)

    # Central Shopping Bag Handles / Cash Tag
    tag_w = int(180 * s)
    tag_h = int(240 * s)
    draw.rounded_rectangle([cx - tag_w // 2, cy - int(40 * s), cx + tag_w // 2, cy - int(40 * s) + tag_h],
                           radius=int(25 * s), fill=fg)
    
    # Barcode lines on tag
    line_y = cy + int(30 * s)
    for i in range(4):
        draw.rectangle([cx - int(50 * s) + i * int(30 * s), line_y,
                        cx - int(35 * s) + i * int(30 * s), line_y + int(100 * s)], fill=accent)


def _draw_wealth_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Upward Growth Arrow & Vault Shield with Cedi Symbol
    shield_pts = [
        (cx, cy - int(460 * s)),
        (cx + int(420 * s), cy - int(260 * s)),
        (cx + int(340 * s), cy + int(240 * s)),
        (cx, cy + int(500 * s)),
        (cx - int(340 * s), cy + int(240 * s)),
        (cx - int(420 * s), cy - int(260 * s)),
    ]
    draw.polygon(shield_pts, fill=fg)

    # Inner shield cutout
    inner_pts = [
        (cx, cy - int(380 * s)),
        (cx + int(340 * s), cy - int(220 * s)),
        (cx + int(270 * s), cy + int(190 * s)),
        (cx, cy + int(410 * s)),
        (cx - int(270 * s), cy + int(190 * s)),
        (cx - int(340 * s), cy - int(220 * s)),
    ]
    draw.polygon(inner_pts, fill=accent)

    # Upward trending bold dynamic arrow
    arr_w = int(100 * s)
    draw.polygon([
        (cx, cy - int(260 * s)),
        (cx + int(180 * s), cy - int(80 * s)),
        (cx + int(80 * s), cy - int(80 * s)),
        (cx + int(80 * s), cy + int(200 * s)),
        (cx - int(80 * s), cy + int(200 * s)),
        (cx - int(80 * s), cy - int(80 * s)),
        (cx - int(180 * s), cy - int(80 * s)),
    ], fill=fg)


def _draw_extract_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Document sheet with folded corner & scanner extraction beam
    doc_w = int(360 * s)
    doc_h = int(480 * s)
    fold = int(120 * s)
    
    # Document polygon with top-right fold
    doc_pts = [
        (cx - doc_w, cy - doc_h),
        (cx + doc_w - fold, cy - doc_h),
        (cx + doc_w, cy - doc_h + fold),
        (cx + doc_w, cy + doc_h),
        (cx - doc_w, cy + doc_h),
    ]
    draw.polygon(doc_pts, fill=fg)

    # Folded flap
    flap_pts = [
        (cx + doc_w - fold, cy - doc_h),
        (cx + doc_w - fold, cy - doc_h + fold),
        (cx + doc_w, cy - doc_h + fold),
    ]
    draw.polygon(flap_pts, fill=accent)

    # Structured data row slots
    row_y = cy - int(220 * s)
    for i in range(4):
        draw.rounded_rectangle([cx - int(260 * s), row_y + i * int(120 * s),
                                cx + int(260 * s), row_y + i * int(120 * s) + int(50 * s)],
                               radius=int(12 * s), fill=accent)

    # Active scanning highlight beam
    draw.rectangle([cx - int(440 * s), cy + int(20 * s), cx + int(440 * s), cy + int(60 * s)], fill=fg)


def _draw_qualicode_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Conversation bubble with code taxonomy bracket / tags
    r = int(380 * s)
    draw.rounded_rectangle([cx - r, cy - r, cx + r, cy + r - int(120 * s)], radius=int(80 * s), fill=fg)
    
    # Speech tail
    tail_pts = [
        (cx - int(180 * s), cy + r - int(120 * s)),
        (cx - int(280 * s), cy + r + int(80 * s)),
        (cx - int(60 * s), cy + r - int(120 * s)),
    ]
    draw.polygon(tail_pts, fill=fg)

    # Qualitative Code brackets `{ }` or tag inside bubble
    inner_w = int(260 * s)
    inner_h = int(160 * s)
    draw.rounded_rectangle([cx - inner_w, cy - int(220 * s), cx + inner_w, cy - int(220 * s) + inner_h],
                           radius=int(30 * s), fill=accent)
    draw.rounded_rectangle([cx - inner_w, cy - int(10 * s), cx + inner_w, cy - int(10 * s) + inner_h],
                           radius=int(30 * s), fill=accent)


def _draw_emr_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Medical Cross inside Clinical Dossier Shield
    shield_pts = [
        (cx, cy - int(480 * s)),
        (cx + int(400 * s), cy - int(280 * s)),
        (cx + int(320 * s), cy + int(220 * s)),
        (cx, cy + int(480 * s)),
        (cx - int(320 * s), cy + int(220 * s)),
        (cx - int(400 * s), cy - int(280 * s)),
    ]
    draw.polygon(shield_pts, fill=fg)

    # Medical cross in center
    bar_w = int(140 * s)
    bar_l = int(460 * s)
    draw.rectangle([cx - bar_w // 2, cy - bar_l // 2 + int(20 * s),
                    cx + bar_w // 2, cy + bar_l // 2 + int(20 * s)], fill=accent)
    draw.rectangle([cx - bar_l // 2, cy - bar_w // 2 + int(20 * s),
                    cx + bar_l // 2, cy + bar_w // 2 + int(20 * s)], fill=accent)


def _draw_healthos_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # CHPS Clinical Health Center Pavilion with Central Medical Cross & Care Ring
    # Outer Care Ring
    ring_r = int(500 * s)
    draw.ellipse([cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r], outline=accent, width=int(28 * s))

    # Health Center Pavilion / Clinic Structure
    pav_w = int(400 * s)
    pav_h = int(320 * s)
    draw.rounded_rectangle([cx - pav_w, cy - int(80 * s), cx + pav_w, cy + int(380 * s)],
                           radius=int(40 * s), fill=fg)

    # Sloped clinic canopy
    roof = [
        (cx, cy - int(380 * s)),
        (cx - int(450 * s), cy - int(70 * s)),
        (cx + int(450 * s), cy - int(70 * s)),
    ]
    draw.polygon(roof, fill=fg)

    # Bold Medical Cross in center of pavilion
    cross_w = int(100 * s)
    cross_l = int(300 * s)
    cross_cy = cy + int(140 * s)
    draw.rectangle([cx - cross_w // 2, cross_cy - cross_l // 2,
                    cx + cross_w // 2, cross_cy + cross_l // 2], fill=accent)
    draw.rectangle([cx - cross_l // 2, cross_cy - cross_w // 2,
                    cx + cross_l // 2, cross_cy + cross_w // 2], fill=accent)


def _draw_myhealth_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, s: float, fg: str, accent: str):
    # Patient & Family Companion: Heart Shield with Crisp ECG Pulse Line
    r = int(240 * s)
    top_y = cy - int(140 * s)
    draw.ellipse([cx - int(210 * s) - r, top_y - r, cx - int(210 * s) + r, top_y + r], fill=fg)
    draw.ellipse([cx + int(210 * s) - r, top_y - r, cx + int(210 * s) + r, top_y + r], fill=fg)
    poly = [
        (cx - int(430 * s), top_y + int(30 * s)),
        (cx + int(430 * s), top_y + int(30 * s)),
        (cx, cy + int(480 * s)),
    ]
    draw.polygon(poly, fill=fg)

    # Dynamic ECG Heartbeat line in accent color through center
    line_y = cy + int(20 * s)
    ecg_pts = [
        (cx - int(360 * s), line_y),
        (cx - int(160 * s), line_y),
        (cx - int(100 * s), line_y - int(160 * s)),
        (cx - int(20 * s), line_y + int(180 * s)),
        (cx + int(60 * s), line_y - int(80 * s)),
        (cx + int(120 * s), line_y),
        (cx + int(360 * s), line_y),
    ]
    draw.line(ecg_pts, fill=accent, width=int(36 * s), joint='curve')


APP_DIRS = {
    'church': 'church',
    'store': 'store',
    'wealth': 'wealth',
    'smartsusu': 'smartsusu',
    'extract': 'extract',
    'qualicode': 'qualicode',
    'emr': 'emr',
    'healthos': 'HealthOS',
    'myhealth': 'myHealth',
}


def generate_for_app(app_id: str, *, build_only: bool = False):
    folder = APP_DIRS.get(app_id, app_id)
    print(f"\n>>> Generating branded icons for {app_id} (apps/{folder})...")
    app_web = ROOT / f"apps/{folder}/web"
    app_icons = app_web / "icons"
    app_build_web = ROOT / f"apps/{folder}/build/web"
    app_build_icons = app_build_web / "icons"

    # Build mode is deliberately read-only with respect to apps/<app>/web/.
    # Flutter's generated build/web/ is ignored by Git and exists only after
    # the release build. Do not silently make it, or hide a broken build step.
    if build_only and not app_build_web.is_dir():
        raise FileNotFoundError(
            f"Build output is absent for {app_id}: {app_build_web}"
        )
    if not build_only:
        app_icons.mkdir(parents=True, exist_ok=True)
    if app_build_web.is_dir():
        app_build_icons.mkdir(parents=True, exist_ok=True)

    # 1. Standard Icons (512, 192, 64)
    hi_res = create_supersampled_icon(app_id, maskable=False)
    icon_512 = hi_res.resize((512, 512), Image.Resampling.LANCZOS)
    icon_192 = hi_res.resize((192, 192), Image.Resampling.LANCZOS)
    fav_res = create_supersampled_icon(app_id, maskable=False, is_favicon=True)
    favicon = fav_res.resize((64, 64), Image.Resampling.LANCZOS)

    # 2. Maskable Icons (512, 192)
    hi_mask = create_supersampled_icon(app_id, maskable=True)
    mask_512 = hi_mask.resize((512, 512), Image.Resampling.LANCZOS)
    mask_192 = hi_mask.resize((192, 192), Image.Resampling.LANCZOS)

    # Explicit manual source regeneration is opt-in. Automatic hub builds
    # use --build-only and MUST NOT modify tracked or untracked web/ files.
    if not build_only:
        favicon.save(app_web / "favicon.png", "PNG", optimize=True)
        favicon.save(app_web / "favicon.ico", format="ICO", sizes=[(64, 64), (32, 32), (16, 16)])
        icon_192.save(app_icons / "Icon-192.png", "PNG", optimize=True)
        icon_512.save(app_icons / "Icon-512.png", "PNG", optimize=True)
        mask_192.save(app_icons / "Icon-maskable-192.png", "PNG", optimize=True)
        mask_512.save(app_icons / "Icon-maskable-512.png", "PNG", optimize=True)

    # Save to build/web/ if build exists
    if app_build_web.is_dir():
        favicon.save(app_build_web / "favicon.png", "PNG", optimize=True)
        favicon.save(app_build_web / "favicon.ico", format="ICO", sizes=[(64, 64), (32, 32), (16, 16)])
        icon_192.save(app_build_icons / "Icon-192.png", "PNG", optimize=True)
        icon_512.save(app_build_icons / "Icon-512.png", "PNG", optimize=True)
        mask_192.save(app_build_icons / "Icon-maskable-192.png", "PNG", optimize=True)
        mask_512.save(app_build_icons / "Icon-maskable-512.png", "PNG", optimize=True)

    print(f"  ✓ {app_id}: Generated favicon.png, favicon.ico and Icon-192/512 (standard & maskable).")


def main():
    parser = argparse.ArgumentParser(
        description="Generate GS app icons. Hub builds use --build-only, never writing into source web/."
    )
    parser.add_argument(
        "--app", action="append", choices=tuple(APP_DIRS),
        help="Select one or more app IDs; omit for all nine apps."
    )
    parser.add_argument(
        "--build-only", action="store_true",
        help="Write exclusively to existing ignored app build/web/ output; source web/ stays unchanged."
    )
    args = parser.parse_args()
    apps = args.app or list(APP_DIRS)
    for app in apps:
        generate_for_app(app, build_only=args.build_only)
    print(f"\nGenerated icons for {len(apps)} app(s) to " +
          ("build output only." if args.build_only else "source web/ and existing build output."))


if __name__ == '__main__':
    main()
