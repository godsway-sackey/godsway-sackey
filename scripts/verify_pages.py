#!/usr/bin/env python3
"""Verification gate for the unified godsway-sackey.org Cloudflare Pages build."""

from __future__ import annotations

import hashlib
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST_DIR = ROOT / "dist"

PRESERVED_SOURCE_HASHES = {
    "profile/404.html": "4e2d119343c33b7f0ad94909c764623cfccea573f6389c6594160aa92823075c",
    "profile/_headers": "e04a7e12d33ebdaa2bb96990188cae30b7530cb7d4772d3e9d12a427cf70634b",
    "profile/_redirects": "074f030190e3857bfed62aae522ad052dc4c52df9df34653f4996f08a9af677f",
    "profile/assets/css/profile.css": "ba79e2e7f0fed4323b052ffb7dfe089c4b7b2bc084a45f2aa62df49661be5967",
    "profile/assets/images/profile.png": "2167d53da1b984b4cb2caef772b4b51d86ba6f58b152b80b7bad1e4c6d5058c2",
    "profile/googlecb724b6f125ef1ff.html": "36b1aca2ebbe793ecaa8c883727b38512b5711fbeca1526825e08e0a67b4337b",
    "profile/index.html": "38d2df5fe05c5557079b52a07f9b766d4e418d7a5bbf3a076f12bf432511bd33",
    "profile/robots.txt": "a5e6af084bf3869ffa86ebe96aa13834c55aa6a4abaf6dedad42ba08bad2cbd6",
    "profile/sitemap.xml": "41c6e60df3d5bcd3c0938fd2c298932b805ce8101cbbe94b301273215ac48dd6",
    "website/assets/css/site.css": "2a98335c0a9781e56f1a02aba02f097f92d79c3e478966fede5c811bbc665522",
    "website/assets/css/tokens.css": "ebba0a9975e1a073503b7aa3483ab5d85463e9582d2fbba59a424a2a382a2fef",
    "website/church/index.html": "84768b764bf80fd23ea75aff3c3c7069984c4d1a6db463fb7859f662d0b86269",
    "website/emr/index.html": "6ec6dd894c86d83bc425eac245b424da4bb02a4a8fe3356701060b0cebe5cf52",
    "website/extract/index.html": "a532270b0e8d88c0c2e6aaa2829cfc99938bbc8a45e4f1f2700036d5ff402780",
    "website/index.html": "a660f68e9c47745c71bdabb32ec5a15c0fce1ed7e82048f147aea5158c4d0f3b",
    "website/manifesto/index.html": "f717f33fcb294f5737045ea56bf7307a2a0ca8e7f878b95494cf00a94a575101",
    "website/qualicode/index.html": "e646634c18393f60f3533a44acd337bc76b6b608436183e4a81b7a51c836f04e",
    "website/store/index.html": "e12e97c6324131e89943640fa4261517d23f768777fff2d70449bd0217ca62d7",
    "website/wealth/index.html": "c029cd30af2fe5bc1f9ee56b95fe8e90ca0e8092b989b437b2b785e8459e1b86",
}

REQUIRED_DIST_FILES = [
    "index.html",
    "404.html",
    "_headers",
    "_redirects",
    "robots.txt",
    "sitemap.xml",
    "googlecb724b6f125ef1ff.html",
    "assets/css/profile.css",
    "assets/css/site.css",
    "assets/css/tokens.css",
    "assets/images/profile.png",
    "privacy-policy/index.html",
    "terms-of-service/index.html",
    "applications/index.html",
    "manifesto/index.html",
    "church/index.html",
    "store/index.html",
    "qualicode/index.html",
    "extract/index.html",
    "emr/index.html",
    "wealth/index.html",
]

REQUIRED_REDIRECT_RULES = {
    "/privacy/": ("/privacy-policy/", "301"),
    "/privacy": ("/privacy-policy/", "301"),
    "/terms/": ("/terms-of-service/", "301"),
    "/terms": ("/terms-of-service/", "301"),
    "/privacy-policy.html": ("/privacy-policy/", "301"),
    "/terms-of-service.html": ("/terms-of-service/", "301"),
}

EXPECTED_CANONICAL_URLS = [
    "https://godsway-sackey.org/",
    "https://godsway-sackey.org/applications/",
    "https://godsway-sackey.org/manifesto/",
    "https://godsway-sackey.org/church/",
    "https://godsway-sackey.org/store/",
    "https://godsway-sackey.org/qualicode/",
    "https://godsway-sackey.org/extract/",
    "https://godsway-sackey.org/emr/",
    "https://godsway-sackey.org/wealth/",
    "https://godsway-sackey.org/privacy-policy/",
    "https://godsway-sackey.org/terms-of-service/",
]

URL_TO_DIST_FILE = {
    "https://godsway-sackey.org/": "index.html",
    "https://godsway-sackey.org/applications/": "applications/index.html",
    "https://godsway-sackey.org/manifesto/": "manifesto/index.html",
    "https://godsway-sackey.org/church/": "church/index.html",
    "https://godsway-sackey.org/store/": "store/index.html",
    "https://godsway-sackey.org/qualicode/": "qualicode/index.html",
    "https://godsway-sackey.org/extract/": "extract/index.html",
    "https://godsway-sackey.org/emr/": "emr/index.html",
    "https://godsway-sackey.org/wealth/": "wealth/index.html",
    "https://godsway-sackey.org/privacy-policy/": "privacy-policy/index.html",
    "https://godsway-sackey.org/terms-of-service/": "terms-of-service/index.html",
}

DISALLOWED_SITEMAP_SUBSTRINGS = [
    "/privacy/",
    "/privacy",
    "/terms/",
    "/terms",
    ".html",
    "http://",
    "localhost",
    "pages.dev",
    "console",
    "portal",
    "api.",
    "workspace",
]


def sha256_of(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def fail(msg: str) -> None:
    print(f"FAIL: {msg}", file=sys.stderr)
    sys.exit(1)


def verify_sitemap() -> None:
    sitemap_path = DIST_DIR / "sitemap.xml"
    if not sitemap_path.is_file():
        fail("Missing dist/sitemap.xml")

    raw_xml = sitemap_path.read_text(encoding="utf-8")
    try:
        root = ET.fromstring(raw_xml)
    except ET.ParseError as e:
        fail(f"dist/sitemap.xml is not valid XML: {e}")

    ns = "http://www.sitemaps.org/schemas/sitemap/0.9"
    if root.tag != f"{{{ns}}}urlset":
        fail(f"dist/sitemap.xml root tag must be {{{ns}}}urlset, got: {root.tag}")

    loc_elements = root.findall(f"{{{ns}}}url/{{{ns}}}loc")
    if len(loc_elements) != 11:
        fail(f"dist/sitemap.xml must contain exactly 11 URLs, found {len(loc_elements)}")

    extracted_urls = [loc.text.strip() if loc.text else "" for loc in loc_elements]

    if len(set(extracted_urls)) != len(extracted_urls):
        fail("dist/sitemap.xml contains duplicate URLs")

    if extracted_urls != EXPECTED_CANONICAL_URLS:
        fail(f"dist/sitemap.xml URLs do not match expected 11 canonical pages.\nExpected: {EXPECTED_CANONICAL_URLS}\nGot: {extracted_urls}")

    # Verify exclusion of legacy redirects, private routes, non-HTTPS protocols
    for url in extracted_urls:
        if not url.startswith("https://godsway-sackey.org/"):
            fail(f"Invalid non-HTTPS or foreign origin URL in sitemap: {url}")
        if not url.endswith("/"):
            fail(f"Canonical URL in sitemap missing trailing slash: {url}")
        for disallowed in DISALLOWED_SITEMAP_SUBSTRINGS:
            # Special check for disallowed substrings (accounting for valid legal names)
            if disallowed in ("/privacy/", "/privacy") and url.endswith("/privacy-policy/"):
                continue
            if disallowed in ("/terms/", "/terms") and url.endswith("/terms-of-service/"):
                continue
            if disallowed in url:
                fail(f"Disallowed or noncanonical token '{disallowed}' found in sitemap URL: {url}")

    # Ensure every URL in sitemap matches an existing HTML file in dist/ with exact canonical tag
    for url, rel_file in URL_TO_DIST_FILE.items():
        html_file = DIST_DIR / rel_file
        if not html_file.is_file():
            fail(f"Sitemap URL {url} targets missing deployment file: dist/{rel_file}")
        html_content = html_file.read_text(encoding="utf-8")
        canonical_tag = f'<link rel="canonical" href="{url}">'
        if canonical_tag not in html_content:
            fail(f"Matching canonical tag not found in dist/{rel_file}: expected '{canonical_tag}'")


def verify_robots_txt() -> None:
    robots_path = DIST_DIR / "robots.txt"
    if not robots_path.is_file():
        fail("Missing dist/robots.txt")

    content = robots_path.read_text(encoding="utf-8")
    lines = [line.strip() for line in content.splitlines() if line.strip() and not line.strip().startswith("#")]

    has_sitemap = False
    has_allow = False
    for line in lines:
        if line.lower() == "allow: /":
            has_allow = True
        if line.lower() == "disallow: /":
            fail("dist/robots.txt incorrectly blocks public pages with 'Disallow: /'")
        if line == "Sitemap: https://godsway-sackey.org/sitemap.xml":
            has_sitemap = True

    if not has_sitemap:
        fail("dist/robots.txt must advertise 'Sitemap: https://godsway-sackey.org/sitemap.xml'")
    if not has_allow:
        fail("dist/robots.txt must contain 'Allow: /' for public crawling")


def main() -> None:
    # 1. Verify single-source legal files in active source directories
    for canonical in ("profile/privacy-policy/index.html", "profile/terms-of-service/index.html"):
        if not (ROOT / canonical).is_file():
            fail(f"Missing canonical legal source: {canonical}")

    for obsolete in ("website/privacy", "website/terms"):
        if (ROOT / obsolete).exists():
            fail(f"Obsolete duplicate legal directory still present in active source: {obsolete}")

    # 2. Verify SHA-256 preservation of all non-legal source files (including profile/sitemap.xml)
    for rel_path, expected_hash in PRESERVED_SOURCE_HASHES.items():
        path = ROOT / rel_path
        if not path.is_file():
            fail(f"Missing original source file: {rel_path}")
        actual_hash = sha256_of(path)
        if actual_hash != expected_hash:
            fail(f"Hash mismatch on preserved source file {rel_path}: expected {expected_hash}, got {actual_hash}")

    # 3. Verify dist/ output exists and contains exact required routes
    if not DIST_DIR.is_dir():
        fail("dist/ directory not found; run `python3 scripts/build_pages.py` first.")

    for rel_dist in REQUIRED_DIST_FILES:
        if not (DIST_DIR / rel_dist).is_file():
            fail(f"Missing required deployment output file: dist/{rel_dist}")

    for forbidden in ("privacy", "terms"):
        if (DIST_DIR / forbidden).exists():
            fail(f"Obsolete legal directory must not exist in dist/: dist/{forbidden}")

    # 4. Verify dist/_redirects rules
    redirects_map: dict[str, tuple[str, str]] = {}
    for line in (DIST_DIR / "_redirects").read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        parts = stripped.split()
        if len(parts) != 3:
            fail(f"Malformed redirect rule in dist/_redirects: {line!r}")
        redirects_map[parts[0]] = (parts[1], parts[2])

    for conflict in ("/applications", "/applications/"):
        if conflict in redirects_map:
            fail(f"Conflicting {conflict} redirect was not removed from dist/_redirects")

    for src, expected_target in REQUIRED_REDIRECT_RULES.items():
        if redirects_map.get(src) != expected_target:
            fail(f"Missing or invalid redirect for {src}: expected {expected_target}, got {redirects_map.get(src)}")

    # 5. Verify canonical legal links across all generated HTML pages (excluding google verification token)
    obsolete_href_pattern = re.compile(r'href=["\']/(?:privacy|terms)/?["\']')
    for html_file in sorted(DIST_DIR.rglob("*.html")):
        if html_file.name.startswith("google"):
            continue
        content = html_file.read_text(encoding="utf-8")
        if obsolete_href_pattern.search(content):
            fail(f"Obsolete /privacy/ or /terms/ link found in dist/{html_file.relative_to(DIST_DIR)}")
        if "/privacy-policy/" not in content or "/terms-of-service/" not in content:
            fail(f"Missing canonical legal links in dist/{html_file.relative_to(DIST_DIR)}")

    # 6. Verify sitemap.xml structure, URLs, exclusions, and canonical mappings
    verify_sitemap()

    # 7. Verify robots.txt configuration and sitemap advertisement
    verify_robots_txt()

    print("PASS — All source hashes, single-source legal pages, canonical links, sitemap (11 URLs), and robots.txt verified.")


if __name__ == "__main__":
    main()
