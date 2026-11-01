# godsway-sackey.org

Unified static source repository for **https://godsway-sackey.org** — the personal professional profile, consultancy overview, software applications catalogue, manifesto, and canonical legal notices of **Godsway Sackey**.

## Repository Structure

```text
├── profile/                    # Homepage (/), 404, headers, redirects, robots, sitemap, assets
│   ├── privacy-policy/         # Single canonical Privacy Policy (/privacy-policy/)
│   └── terms-of-service/       # Single canonical Terms of Service (/terms-of-service/)
├── website/                    # Applications catalogue (/applications/), manifesto, and app overview pages
└── scripts/
    ├── build_pages.py          # Dependency-free static builder -> dist/
    └── verify_pages.py         # Source-preservation, canonical-link, and redirect verification
```

## Build & Verification

Requires Python 3 (standard library only, zero external dependencies):

```bash
python3 scripts/build_pages.py
python3 scripts/verify_pages.py
```

The generated `dist/` directory is the Cloudflare Pages output directory and is excluded from version control.

## Cloudflare Pages Settings

- **Build command:** `python3 scripts/build_pages.py`
- **Build output directory:** `dist`
- **Production branch:** `main`

## Contact

- **Website:** https://godsway-sackey.org
- **Email:** info@godsway-sackey.org
