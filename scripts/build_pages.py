#!/usr/bin/env python3
"""Build godsway-sackey.org from its single site/ source directory.

The consultant profile is /; the independent GS applications catalogue is
/applications/. This script never connects to Cloudflare or deploys.
"""

from __future__ import annotations

import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE_DIR = ROOT / "site"
DIST_DIR = ROOT / "dist"
BASE_URL = "https://godsway-sackey.org"

PUBLISH_FILES = [
    "index.html", "404.html", "_headers", "_redirects", "robots.txt",
    "googlecb724b6f125ef1ff.html",
    "assets/css/profile.css", "assets/css/site.css", "assets/css/tokens.css",
    "assets/images/profile.png", "privacy-policy/index.html",
    "terms-of-service/index.html", "applications/index.html",
    "manifesto/index.html", "church/index.html", "store/index.html",
    "qualicode/index.html", "extract/index.html", "emr/index.html",
    "wealth/index.html",
]
CANONICAL_ROUTES = [
    "/", "/applications/", "/manifesto/", "/church/", "/store/",
    "/qualicode/", "/extract/", "/emr/", "/wealth/",
    "/privacy-policy/", "/terms-of-service/",
]


def main() -> None:
    if (ROOT / "profile").exists() or (ROOT / "website").exists():
        raise RuntimeError("Legacy profile/ or website/ source still present; use site/ only.")
    if not (SITE_DIR / "index.html").is_file():
        raise FileNotFoundError("Missing consultant homepage at site/index.html")
    if DIST_DIR.exists():
        shutil.rmtree(DIST_DIR)
    DIST_DIR.mkdir(parents=True)
    for rel in PUBLISH_FILES:
        src = SITE_DIR / rel
        if not src.is_file():
            raise FileNotFoundError(f"Missing required site input: {src}")
        dst = DIST_DIR / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    for route in CANONICAL_ROUTES:
        lines.append(f'  <url><loc>{BASE_URL}{route}</loc></url>')
    lines.append("</urlset>")
    (DIST_DIR / "sitemap.xml").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Built {len(PUBLISH_FILES) + 1} static files from site/ to dist/; / = consultant profile.")


if __name__ == "__main__":
    main()
