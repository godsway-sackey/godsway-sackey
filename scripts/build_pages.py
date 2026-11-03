#!/usr/bin/env python3
"""Minimal dependency-free static builder for godsway-sackey.org (Cloudflare Pages).

Builds one canonical `site/` source into `dist/` without changing the source files:
- Preserves the original profile homepage, catalogue, legal pages, assets and metadata.
- Publishes canonical legal pages at `/privacy-policy/` and `/terms-of-service/`.
- Generates unified, valid `dist/sitemap.xml` for all 11 published canonical pages.
- Excludes obsolete `website/privacy/` and `website/terms/`.
- Rewrites `/privacy/` and `/terms/` links to canonical URLs in `dist/` output only.
- Removes only the conflicting `/applications/` redirect from generated `dist/_redirects`
  and appends permanent 301 redirects for `/privacy`, `/privacy/`, `/terms`, `/terms/`.
"""

from __future__ import annotations

import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE_DIR = ROOT / "site"
PROFILE_DIR = SITE_DIR
WEBSITE_DIR = SITE_DIR
DIST_DIR = ROOT / "dist"

PROFILE_RAW_FILES = [
    ("index.html", "index.html"),
    ("404.html", "404.html"),
    ("_headers", "_headers"),
    ("robots.txt", "robots.txt"),
    ("googlecb724b6f125ef1ff.html", "googlecb724b6f125ef1ff.html"),
    ("assets/css/profile.css", "assets/css/profile.css"),
    ("assets/images/profile.png", "assets/images/profile.png"),
    ("privacy-policy/index.html", "privacy-policy/index.html"),
    ("terms-of-service/index.html", "terms-of-service/index.html"),
]

WEBSITE_RAW_ASSETS = [
    ("assets/css/site.css", "assets/css/site.css"),
    ("assets/css/tokens.css", "assets/css/tokens.css"),
]

WEBSITE_HTML_ROUTES = [
    ("applications/index.html", "applications/index.html"),
    ("manifesto/index.html", "manifesto/index.html"),
    ("church/index.html", "church/index.html"),
    ("store/index.html", "store/index.html"),
    ("qualicode/index.html", "qualicode/index.html"),
    ("extract/index.html", "extract/index.html"),
    ("emr/index.html", "emr/index.html"),
    ("wealth/index.html", "wealth/index.html"),
]

CANONICAL_LEGAL_REDIRECTS = [
    "/privacy/                /privacy-policy/    301",
    "/privacy                 /privacy-policy/    301",
    "/terms/                  /terms-of-service/  301",
    "/terms                   /terms-of-service/  301",
]

BASE_URL = "https://godsway-sackey.org"

CANONICAL_SITEMAP_ROUTES = [
    "/",
    "/applications/",
    "/manifesto/",
    "/church/",
    "/store/",
    "/qualicode/",
    "/extract/",
    "/emr/",
    "/wealth/",
    "/privacy-policy/",
    "/terms-of-service/",
]


def copy_file(src: Path, dst: Path) -> None:
    if not src.is_file():
        raise FileNotFoundError(f"Missing required build input: {src}")
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)


def copy_website_html_with_canonical_links(src: Path, dst: Path) -> None:
    if not src.is_file():
        raise FileNotFoundError(f"Missing required website page: {src}")
    html = src.read_text(encoding="utf-8")
    html = html.replace('href="/privacy/"', 'href="/privacy-policy/"')
    html = html.replace('href="/terms/"', 'href="/terms-of-service/"')
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(html, encoding="utf-8")


def build_sitemap(dst_sitemap: Path) -> None:
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
    ]
    for route in CANONICAL_SITEMAP_ROUTES:
        url = f"{BASE_URL}{route}"
        lines.append("  <url>")
        lines.append(f"    <loc>{url}</loc>")
        lines.append("  </url>")
    lines.append("</urlset>")
    dst_sitemap.parent.mkdir(parents=True, exist_ok=True)
    dst_sitemap.write_text("\n".join(lines) + "\n", encoding="utf-8")


def build_redirects(src_redirects: Path, dst_redirects: Path) -> None:
    if not src_redirects.is_file():
        raise FileNotFoundError(f"Missing profile redirects file: {src_redirects}")

    preserved_lines: list[str] = []
    for raw_line in src_redirects.read_text(encoding="utf-8").splitlines():
        stripped = raw_line.strip()
        if stripped:
            source_path = stripped.split()[0]
            if source_path in ("/applications", "/applications/"):
                continue
        preserved_lines.append(raw_line)

    existing_sources = {
        line.strip().split()[0] for line in preserved_lines if line.strip() and not line.strip().startswith("#")
    }
    for rule in CANONICAL_LEGAL_REDIRECTS:
        rule_source = rule.split()[0]
        if rule_source not in existing_sources:
            preserved_lines.append(rule)

    dst_redirects.write_text("\n".join(preserved_lines) + "\n", encoding="utf-8")


def main() -> None:
    if DIST_DIR.exists():
        shutil.rmtree(DIST_DIR)
    DIST_DIR.mkdir(parents=True, exist_ok=True)

    for rel_src, rel_dst in PROFILE_RAW_FILES:
        copy_file(PROFILE_DIR / rel_src, DIST_DIR / rel_dst)

    for rel_src, rel_dst in WEBSITE_RAW_ASSETS:
        copy_file(WEBSITE_DIR / rel_src, DIST_DIR / rel_dst)

    for rel_src, rel_dst in WEBSITE_HTML_ROUTES:
        copy_website_html_with_canonical_links(WEBSITE_DIR / rel_src, DIST_DIR / rel_dst)

    build_sitemap(DIST_DIR / "sitemap.xml")
    build_redirects(PROFILE_DIR / "_redirects", DIST_DIR / "_redirects")

    for forbidden in ("privacy", "terms"):
        if (DIST_DIR / forbidden).exists():
            raise RuntimeError(f"Obsolete legal directory must not exist in dist/: {forbidden}")

    built_files = sorted(p.relative_to(DIST_DIR).as_posix() for p in DIST_DIR.rglob("*") if p.is_file())
    print(f"Built {len(built_files)} static files into {DIST_DIR}:")
    for rel in built_files:
        print(f"  - {rel}")


if __name__ == "__main__":
    main()
