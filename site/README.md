# Godsway Sackey — one public website source

The root `site/index.html` is the canonical **professional profile homepage** at `/`.
`site/applications/index.html` is the public catalogue at `/applications/`.
The manifesto, legal pages and public application overview pages use the same source tree.
The separate private Flutter source tree `apps/` is NOT part of this static site.

From the repository root:

```sh
python3 scripts/build_pages.py
python3 scripts/verify_pages.py
python3 -m http.server 8080 --directory dist
```

`dist/` is the generated Cloudflare Pages output; publishing requires a separate release review. The client websites and GS PWA host are not changed. The inactive older source paths `profile/` and `website/` were consolidated into this folder with their original assets preserved.
