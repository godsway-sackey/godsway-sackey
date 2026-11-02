# Build one application for review

This repository provides an on-demand GitHub Action called **Selected app test build** to validate individual applications against current source.

## GitHub workflow (no local SDK required)
1. Open **Actions** in the repository.
2. Select **Selected app test build**.
3. Choose **Run workflow** on the desired commit/branch.
4. Select **church**, **store**, **qualicode**, or **extract** and choose **web** or **android**.
5. Once successful, open the run's **Artifacts** and download the app-specific archive. Its `BUILD_INFO.txt` provides the exact Git SHA. Artifacts expire after three days.

`web` is a compiled static bundle that can be served locally with `python3 -m http.server` from the extracted directory. It is not an active production deployment; browser runtime inspection and storage tests are required before claiming persistence.

`android` is a **debug-signed APK**, not a store-ready or production installer. Use a test device or emulator with synthetic data only.

## Local: generate the same artifact from source

```bash
cd /Users/gee/Projects/godsway-sackey
git fetch origin
git pull --ff-only origin main
bash scripts/build_selected_app.sh church web
# Or: bash scripts/build_selected_app.sh store android
```

Outputs are placed under `.local-preview/<app>/<target>/`. Test builds **never deploy to production**, alter DNS, or touch Cloudflare.

**Fastest local interface test:** `bash scripts/preview_app.sh church` to analyze, test, build, and serve at `http://127.0.0.1:8080`.
a localhost web preview. If Flutter is already installed on the Mac, Tera can
run native application source with `flutter run` on a selected supported
device, rather than waiting for GitHub to produce a debug APK.

## Acceptance for each app
Record a real launch on a named test platform; screenshots, observed errors,
local persistence/read-back after restart, exports and permission enforcement.
These are distinct from compilation and unit tests, and belong in the app's
GitHub PR. Do not label an app *pilot-verified* from CI alone.

The first priority remains openHealth issue #11. No additional SoOSID or
game development should displace getting standalone app workflows working.
