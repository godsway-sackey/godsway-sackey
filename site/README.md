# Godsway Sackey public website — single source

The public homepage at `https://godsway-sackey.org/` is **always the consultant profile**, not a PWA launcher.

- `index.html` — profile at `/`
- `applications/index.html` — catalogue for the nine separate GS apps at `/applications/`
- `manifesto/` and product-overview routes — supporting public pages
- `privacy-policy/` and `terms-of-service/` — one canonical legal source
- `assets/` — styles, design tokens and unchanged profile photograph
- `_redirects`, `_headers`, `robots.txt` — delivery rules

From the repo root: `python3 scripts/build_pages.py && python3 scripts/verify_pages.py`. The result is `dist/` and nothing is deployed.

The separately hosted `apps.godsway-sackey.org` keeps nine path-scoped PWAs. Its root catalogue links back to this site; it must not absorb the public profile into the app origin or expose GS Console/private records. The former `profile/` and `website/` source folders are preserved in Git history rather than as competing active trees.
