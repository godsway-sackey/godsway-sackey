# Local SoOS Arena preview (no deployment)

This command builds the **current** anonymous Flutter Arena from
`apps/0_SoOSID`, not the tracked legacy web artifacts in `site/apps/soosid`.

From the repository root:

```bash
git fetch origin
git status --short
git pull --ff-only origin main
bash scripts/preview_arena.sh
```

Open `http://127.0.0.1:8080` in Safari. The script runs
`flutter pub get`, `flutter analyze`, `flutter test`, then
`flutter build web --release --base-href /`. The generated site goes only
to the **ignored** `.local-preview/arena/` directory. It does not overwrite
`site/apps`, deploy to Cloudflare, seed a database, enable identity, or
expose a financial function. `bash scripts/preview_arena.sh build` only
tests and builds without starting a server.

For an **explicitly temporary** remote preview, keep the local server
running, install `cloudflared` on your Mac, and in a second terminal run:

```bash
cloudflared tunnel --url http://localhost:8080
```

The resulting `trycloudflare.com` URL is public to anyone with the link
unless restricted. For a restricted preview, consult Cloudflare's
`--allowed-mail` option. Stop the tunnel to close access. Do not provide
sensitive data in the demo, and do not tunnel the identity API.

## Known stale files / scripts

- `scripts/build_web_apps.sh` still references the old
  `apps/5_SoOSID` location. **Do not use it as a current release build.**
- `scripts/deploy_cloudflare.sh` invokes that obsolete script and publishes
  the entire `site/` tree. **Do not run it for this preview.**
- `site/apps/index.html` advertises old PIN / DID / wallet behaviors
  that are not in the current anonymous Arena. Its claims and the compiled
  `site/apps/**` web artifacts must be reconciled before any full-site
  public release.
- Files under `node_modules/`, `.dart_tool/`, `.wrangler/`, `build/`
  and `.local-preview/` are generated; ignore them when counting source.
- The current SoOSID backend is local-only and not suitable for a live route
  until the provider, authorization, data, observability and release gates
  are approved.

### See what is different locally without deleting anything

```bash
git status -sb
git rev-parse --short HEAD
git rev-parse --short origin/main
git status --short --untracked-files=normal
git clean -nd
git clean -ndX
```

The two `git clean` examples above use `-n` for a **preview only**.
They do not delete anything. Do not run `git clean -fdx`: it can remove
non-repository work, device data and local secrets.

The checked-in public site remains a separate review task. This preview
is not a claim of production readiness.
