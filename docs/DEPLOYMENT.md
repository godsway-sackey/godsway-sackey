# Deployment — Godsway Sackey PWAs

**Status:** Active · **Owner:** Godsway Sackey · **Updated:** November 2026

## 1. What deploys where

| Surface | Cloudflare resource | URL | Managed by |
|---|---|---|---|
| Website + app landing pages | Pages project `godsway-sackey` (existing) | `godsway-sackey.org` | unchanged, static |
| Profile | static (unchanged) | — | unchanged |
| Church PWA | Pages project `gs-church` | `gs-church.pages.dev` → `church.godsway-sackey.org` | `scripts/deploy_apps.py` |
| Store PWA | Pages project `gs-store` | `gs-store.pages.dev` → `store.godsway-sackey.org` | `scripts/deploy_apps.py` |
| QualiCode PWA | Pages project `gs-qualicode` | `gs-qualicode.pages.dev` → `qualicode.godsway-sackey.org` | `scripts/deploy_apps.py` |
| Extract PWA | Pages project `gs-extract` | `gs-extract.pages.dev` → `extract.godsway-sackey.org` | `scripts/deploy_apps.py` |
| EMR PWA | Pages project `gs-emr` | `gs-emr.pages.dev` → `emr.godsway-sackey.org` | `scripts/deploy_apps.py` |
| Wealth PWA | Pages project `gs-wealth` | `gs-wealth.pages.dev` → `wealth.godsway-sackey.org` | `scripts/deploy_apps.py` |
| GS Console (owner only) | Pages project `gs-console` + Cloudflare Access | `console.godsway-sackey.org` | **blocked**, see §5 |
| Backend API | Worker `gs-api` + D1 `gs-core` | `api.godsway-sackey.org` | planned, see `BACKEND_PLAN.md` |

The single source of truth is [`cloudflare/apps.json`](../cloudflare/apps.json). Add a
new app there and every command picks it up.

## 2. Why one Pages project per app (not one Worker for all)

| Option | Cost per page view | Dashboard entries | Verdict |
|---|---|---|---|
| **One Pages project per app** | Static requests are free and unlimited. No Worker runs, no KV/D1 reads. | 6 (+1 console) | **Chosen** |
| One Worker serving all apps by hostname | Hostname → folder routing means the Worker script runs on every navigation, and those runs count against the 100k requests/day free limit | 1 | Rejected: spends the request allowance that the API needs |
| One Pages project, path based (`/church/`) | Free | 1 | Rejected: breaks per-app subdomains, shares one origin (and one `localStorage`), so the apps' private data would no longer be isolated |

Keeping each app on its own origin is also a **privacy requirement**: browser storage is
isolated per origin, so Church member data can never be read by Store or Wealth
(AGENTS.md: independent application boundaries).

## 3. Commands

```bash
python3 scripts/deploy_apps.py list                       # registry overview
python3 scripts/deploy_apps.py build                      # build all deployable apps
python3 scripts/deploy_apps.py deploy church              # build + deploy one app
python3 scripts/deploy_apps.py deploy --skip-build        # redeploy existing builds
python3 scripts/deploy_apps.py deploy --dry-run           # show every command, run nothing
CLOUDFLARE_API_TOKEN=... python3 scripts/deploy_apps.py domains   # bind custom domains + CNAMEs
```

Build flags: `--release --base-href / --no-web-resources-cdn`. CanvasKit is bundled
so each PWA loads and runs **fully offline** and makes no Google CDN calls.

Every build is staged with:
- `_headers` from [`cloudflare/pwa/_headers`](../cloudflare/pwa/_headers): entry points `no-cache`
  so new releases are picked up immediately; engine/assets cached for a day; security headers.
- `gs-release.json`: app id, Pages project, git commit, release class.
- Owner-only apps also get `X-Robots-Tag: noindex` and a deny-all `robots.txt`.

`wrangler pages deploy` uploads only changed files (content hashed), so redeploys are fast.

## 4. Custom domains (one-time)

`wrangler` cannot attach Pages custom domains. Choose one:

- **Dashboard:** Workers & Pages → `gs-<app>` → Custom domains → add `<app>.godsway-sackey.org`.
- **Script:** create an API token with *Account › Cloudflare Pages: Edit* and
  *Zone › DNS: Edit* (zone `godsway-sackey.org`), then run the `domains` command. It adds the
  Pages domain and a proxied `CNAME <app> → gs-<app>.pages.dev`, and **never overwrites**
  an existing DNS record.

Leftover: `emra.godsway-sackey.org` still points at the old `emr-a-ehr` project. Remove it once `gs-emr` is live.

## 5. GS Console — owner only

Deploying the console is blocked until all three layers below are in place:

1. **Cloudflare Access (edge):** a Zero Trust application for `console.godsway-sackey.org`
   (and `gs-console.pages.dev`) with a single *Allow* policy for the owner's email and a
   one-time PIN / Google login. Requests never reach the app without it.
2. **Firebase Authentication (app):** email/password sign in. The owner account carries a
   custom claim `gs_owner: true`, set once with the Admin SDK and never from a client.
3. **gs-api (server):** every `/v1/owner/*` route verifies the Firebase ID token *and*
   that `sub` equals the `OWNER_UID` secret *and* that the claim is present. Hiding UI is not
   authorization.

The console is not linked from the website. It also needs: rename the package from
`healthos_owner_console` to `gs_console`, remove the build script that points at the missing
`tools/release/build-portal-web.mjs`, and stop the API origin defaulting to `127.0.0.1`.

## 6. Native apps (later)

PWAs first. The same Flutter code bases later produce Play Store (Android), App Store
(iOS) and Microsoft Store (MSIX or PWA packaging via PWABuilder) builds. Each app's
`web/manifest.json` already holds the name, theme colour and maskable icons the stores need.

