#!/usr/bin/env python3
"""Verification gate for the unified godsway-sackey.org Cloudflare Pages build.

Audits source preservation, single-source legal pages, dist routes, canonical links,
redirect rules (loops & collisions), internal link integrity, robots.txt, and sitemap.
Pass `--live` to also audit live production HTTP status codes, headers, and canonical tags.
"""

from __future__ import annotations

import hashlib
import re
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST_DIR = ROOT / "dist"

PRESERVED_SOURCE_HASHES = {
    "site/404.html": "4e2d119343c33b7f0ad94909c764623cfccea573f6389c6594160aa92823075c",
    "site/_headers": "e04a7e12d33ebdaa2bb96990188cae30b7530cb7d4772d3e9d12a427cf70634b",
    "site/assets/css/profile.css": "ba79e2e7f0fed4323b052ffb7dfe089c4b7b2bc084a45f2aa62df49661be5967",
    "site/assets/images/profile.png": "2167d53da1b984b4cb2caef772b4b51d86ba6f58b152b80b7bad1e4c6d5058c2",
    "site/googlecb724b6f125ef1ff.html": "36b1aca2ebbe793ecaa8c883727b38512b5711fbeca1526825e08e0a67b4337b",
    "site/robots.txt": "a5e6af084bf3869ffa86ebe96aa13834c55aa6a4abaf6dedad42ba08bad2cbd6",
    "site/assets/css/site.css": "2a98335c0a9781e56f1a02aba02f097f92d79c3e478966fede5c811bbc665522",
    "site/assets/css/tokens.css": "dc7a0b00cb8c12dfab23b96e894a5d8567dba6355680f8819c8d08ac0388f926",
    "site/church/index.html": "84768b764bf80fd23ea75aff3c3c7069984c4d1a6db463fb7859f662d0b86269",
    "site/emr/index.html": "6ec6dd894c86d83bc425eac245b424da4bb02a4a8fe3356701060b0cebe5cf52",
    "site/extract/index.html": "a532270b0e8d88c0c2e6aaa2829cfc99938bbc8a45e4f1f2700036d5ff402780",
    "site/manifesto/index.html": "f717f33fcb294f5737045ea56bf7307a2a0ca8e7f878b95494cf00a94a575101",
    "site/qualicode/index.html": "e646634c18393f60f3533a44acd337bc76b6b608436183e4a81b7a51c836f04e",
    "site/store/index.html": "e12e97c6324131e89943640fa4261517d23f768777fff2d70449bd0217ca62d7",
    "site/wealth/index.html": "c029cd30af2fe5bc1f9ee56b95fe8e90ca0e8092b989b437b2b785e8459e1b86",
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


def verify_internal_links() -> None:
    """Verify that every relative internal link across all HTML files resolves to an existing file."""
    for html_file in sorted(DIST_DIR.rglob("*.html")):
        if html_file.name.startswith("google"):
            continue
        content = html_file.read_text(encoding="utf-8")
        links = re.findall(r'href=[\"\']([^\"\']+)[\"\']', content)
        for link in links:
            if link.startswith("/") and not link.startswith("//"):
                clean = link.split("#")[0].split("?")[0]
                if not clean:
                    continue
                if clean == "/":
                    target = DIST_DIR / "index.html"
                elif clean.endswith("/"):
                    target = DIST_DIR / clean.lstrip("/") / "index.html"
                else:
                    target = DIST_DIR / clean.lstrip("/")
                if not target.exists():
                    fail(f"Broken internal link '{link}' found in dist/{html_file.relative_to(DIST_DIR)}")


def verify_redirect_safety() -> None:
    """Verify that redirect rules do not contain self-redirects, conflicting duplicate sources, or loops."""
    redirects_map: dict[str, str] = {}
    for line in (DIST_DIR / "_redirects").read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        parts = stripped.split()
        if len(parts) >= 2:
            src, dst = parts[0], parts[1]
            if src == dst:
                fail(f"Self-redirect loop detected in dist/_redirects: {src} -> {dst}")
            redirects_map[src] = dst

    for start in redirects_map:
        visited: set[str] = set()
        curr = start
        while curr in redirects_map:
            if curr in visited:
                fail(f"Redirect loop detected in dist/_redirects involving: {curr}")
            visited.add(curr)
            curr = redirects_map[curr]


def verify_live() -> None:
    """Audit live production deployment on https://godsway-sackey.org."""
    print("Auditing live production deployment (https://godsway-sackey.org)...")

    # 1. Check live sitemap.xml
    sitemap_url = "https://godsway-sackey.org/sitemap.xml"
    req = urllib.request.Request(sitemap_url, headers={"User-Agent": "Mozilla/5.0 (SEO-Audit)"})
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            if resp.status != 200:
                fail(f"Live sitemap returned HTTP {resp.status}")
            xml_data = resp.read().decode("utf-8")
            root = ET.fromstring(xml_data)
            ns = "http://www.sitemaps.org/schemas/sitemap/0.9"
            locs = [loc.text.strip() for loc in root.findall(f"{{{ns}}}url/{{{ns}}}loc") if loc.text]
            if len(locs) != 11:
                fail(f"Live sitemap must contain 11 URLs, found {len(locs)}")
            print("  ✓ Live sitemap.xml contains all 11 canonical URLs")
    except Exception as e:
        fail(f"Failed to fetch live sitemap: {e}")

    # 2. Check all 11 canonical pages return HTTP 200 with matching canonical tag
    for u in EXPECTED_CANONICAL_URLS:
        req = urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0 (SEO-Audit)"})
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                if resp.status != 200:
                    fail(f"Live canonical page {u} returned HTTP {resp.status}")
                body = resp.read().decode("utf-8")
                canonical_match = re.search(r'<link\s+rel=[\"\']canonical[\"\']\s+href=[\"\']([^\"\']+)[\"\']', body)
                found = canonical_match.group(1) if canonical_match else ""
                if found != u:
                    fail(f"Live canonical tag mismatch on {u}: found '{found}'")
                print(f"  ✓ {resp.status} {u} [Canonical OK]")
        except Exception as e:
            fail(f"Failed to fetch live canonical page {u}: {e}")

    # 3. Check intentional redirects return HTTP 301
    class NoRedirectHandler(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, req, fp, code, msg, headers, newurl):
            return None

    opener = urllib.request.build_opener(NoRedirectHandler)
    sample_redirects = [
        ("https://godsway-sackey.org/privacy/", "/privacy-policy/"),
        ("https://godsway-sackey.org/terms/", "/terms-of-service/"),
        ("https://godsway-sackey.org/about/", "/"),
    ]
    for src, expected_dst in sample_redirects:
        req = urllib.request.Request(src, headers={"User-Agent": "Mozilla/5.0 (SEO-Audit)"})
        try:
            opener.open(req, timeout=10)
            fail(f"Expected redirect for {src}, got 200")
        except urllib.error.HTTPError as e:
            if e.code != 301:
                fail(f"Expected 301 for {src}, got {e.code}")
            loc = e.headers.get("Location", "")
            if loc != expected_dst:
                fail(f"Expected redirect {src} -> {expected_dst}, got {loc}")
            print(f"  ✓ {e.code} {src} -> {loc}")

    # 4. Check 404 response for genuinely removed content
    nonexistent = "https://godsway-sackey.org/_audit_nonexistent_check_"
    req = urllib.request.Request(nonexistent, headers={"User-Agent": "Mozilla/5.0 (SEO-Audit)"})
    try:
        opener.open(req, timeout=10)
        fail("Expected HTTP 404 for nonexistent path, but request succeeded")
    except urllib.error.HTTPError as e:
        if e.code != 404:
            fail(f"Expected HTTP 404 for missing path, got {e.code}")
        body = e.read().decode("utf-8")
        if "noindex" not in body:
            fail("404 response body missing noindex directive")
        print(f"  ✓ {e.code} {nonexistent} [Genuine 404 with noindex]")


def main() -> None:
    # 1. Verify single-source legal files in active source directories
    for canonical in ("site/privacy-policy/index.html", "site/terms-of-service/index.html"):
        if not (ROOT / canonical).is_file():
            fail(f"Missing canonical legal source: {canonical}")

    for obsolete in ("site/privacy", "site/terms", "profile", "website"):
        if (ROOT / obsolete).exists():
            fail(f"Obsolete duplicate legal directory still present in active source: {obsolete}")

    # 2. Verify SHA-256 preservation of all non-legal source files (excluding the generated sitemap.xml)
    for rel_path, expected_hash in PRESERVED_SOURCE_HASHES.items():
        path = ROOT / rel_path
        if not path.is_file():
            fail(f"Missing original source file: {rel_path}")
        actual_hash = sha256_of(path)
        if actual_hash != expected_hash:
            fail(f"Hash mismatch on preserved source file {rel_path}: expected {expected_hash}, got {actual_hash}")

    profile = ROOT / "site/index.html"
    if not profile.is_file():
        fail("Missing profile homepage site/index.html")
    profile_html = profile.read_text(encoding="utf-8")
    for link in ('href="/applications/"', 'href="/manifesto/"'):
        if link not in profile_html:
            fail(f"Profile homepage must link to {link}")

    catalogue = ROOT / "site/applications/index.html"
    if not catalogue.is_file() or 'href="/"' not in catalogue.read_text(encoding="utf-8"):
        fail("The catalogue must exist under site/ and link to the profile homepage")

    # 3. Verify dist/ output exists and contains exact required routes
    if not DIST_DIR.is_dir():
        fail("dist/ directory not found; run `python3 scripts/build_pages.py` first.")

    for rel_dist in REQUIRED_DIST_FILES:
        if not (DIST_DIR / rel_dist).is_file():
            fail(f"Missing required deployment output file: dist/{rel_dist}")

    for forbidden in ("privacy", "terms"):
        if (DIST_DIR / forbidden).exists():
            fail(f"Obsolete legal directory must not exist in dist/: dist/{forbidden}")

    # 4. Verify dist/_redirects rules and redirect safety
    redirects_map: dict[str, tuple[str, str]] = {}
    for line in (DIST_DIR / "_redirects").read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        parts = stripped.split()
        if len(parts) != 3:
            fail(f"Malformed redirect rule in dist/_redirects: {line!r}")
        redirects_map[parts[0]] = (parts[1], parts[2])

    for line in (ROOT / "site/_redirects").read_text(encoding="utf-8").splitlines():
        parts = line.split()
        if parts and parts[0] in ("/applications", "/applications/"):
            fail("site/_redirects must not redirect the applications catalogue")

    for conflict in ("/applications", "/applications/"):
        if conflict in redirects_map:
            fail(f"Conflicting {conflict} redirect was not removed from dist/_redirects")

    for src, expected_target in REQUIRED_REDIRECT_RULES.items():
        if redirects_map.get(src) != expected_target:
            fail(f"Missing or invalid redirect for {src}: expected {expected_target}, got {redirects_map.get(src)}")

    verify_redirect_safety()

    # 5. Verify internal link integrity across all HTML files
    verify_internal_links()

    # 6. Verify canonical legal links across all generated HTML pages (excluding google verification token)
    obsolete_href_pattern = re.compile(r'href=["\']/(?:privacy|terms)/?["\']')
    for html_file in sorted(DIST_DIR.rglob("*.html")):
        if html_file.name.startswith("google"):
            continue
        content = html_file.read_text(encoding="utf-8")
        if obsolete_href_pattern.search(content):
            fail(f"Obsolete /privacy/ or /terms/ link found in dist/{html_file.relative_to(DIST_DIR)}")
        if "/privacy-policy/" not in content or "/terms-of-service/" not in content:
            fail(f"Missing canonical legal links in dist/{html_file.relative_to(DIST_DIR)}")

    # 7. Verify sitemap.xml structure, URLs, exclusions, and canonical mappings
    verify_sitemap()

    # 8. Verify robots.txt configuration and sitemap advertisement
    verify_robots_txt()

    print("PASS — Local build verified: source hashes, legal pages, canonical links, internal links, redirect safety, sitemap (11 URLs), and robots.txt.")

    # 9. Optional live production audit
    if "--live" in sys.argv:
        verify_live()
        print("PASS — Live production audit completed successfully.")


if __name__ == "__main__":
    main()
