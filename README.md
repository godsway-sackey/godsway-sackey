# godsway-sackey.org

Unified static source repository for **https://godsway-sackey.org** — the personal professional profile, consultancy overview, software applications catalogue, manifesto, and canonical legal notices of **Godsway Sackey**.

## Repository Structure

```text
├── site/                       # One canonical static website source
│   ├── index.html              # Consultant homepage /
│   ├── applications/           # Public applications catalogue
│   ├── manifesto/              # Principles and approach
│   ├── church/ store/ ...      # Public app information pages
│   ├── privacy-policy/         # Canonical legal pages
│   ├── terms-of-service/
│   └── assets/                 # Shared CSS and profile photograph
├── apps/                       # Separately hosted Flutter PWAs
└── scripts/
    ├── build_pages.py          # site/ -> dist/ (no deploy)
    ├── verify_pages.py         # Canonicals, links, redirects and assets
    └── deploy_gs_app_hub.py    # Separate opt-in PWA hub
```

The public domain always serves the profile at `/` and the catalogue at
`/applications/`. The separate PWA hub is hosted at
`apps.godsway-sackey.org` and links back to the public profile.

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
