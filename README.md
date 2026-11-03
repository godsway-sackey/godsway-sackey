# godsway-sackey.org

One public site source: **`site/`**.

- `site/index.html` → professional profile homepage `/`
- `site/applications/index.html` → GS applications catalogue `/applications/`
- `site/manifesto/index.html` → manifesto
- `site/privacy-policy/index.html`, `site/terms-of-service/index.html` → canonical legal pages
- `site/assets/` → existing original profile photo and both design styles
- `site/church/`, `site/store/`, `site/emr/`, `site/wealth/`, `site/qualicode/`, `site/extract/` → existing public app overview routes
- `apps/` → Flutter applications, deliberately NOT copied into the public site
- `scripts/build_pages.py` → build `dist/`; `scripts/verify_pages.py` → static verification

Run without deploying:

```sh
python3 scripts/build_pages.py
python3 scripts/verify_pages.py
python3 -m http.server 8080 --directory dist
```

Existing Cloudflare Pages project `godsway-sackey` keeps build command `python3 scripts/build_pages.py` and output `dist`. Git-linked deployments must be reviewed before merging this change into the production branch; do not automatically publish unreviewed changes. Client Cloudflare projects and `apps.godsway-sackey.org` are not part of this source consolidation.

Contact: info@godsway-sackey.org
