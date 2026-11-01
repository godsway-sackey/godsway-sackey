# Godsway Sackey — unified software workspace

**Status:** Source consolidation is in progress on `chore/one-workspace-migration`.
The main branch is still the website-only repository. This branch changes source
tracking rules and adds a read-only inventory; it does **not** yet contain the
latest eight Flutter apps and must not be deployed as an app release.

## Authoritative destinations

- **Mac:** `/Users/gee/Projects/godsway-sackey`
- **Private GitHub:** `godsway-sackey/godsway-sackey`
- **Applications hub:** `https://apps.godsway-sackey.org/`
- **Professional site:** `https://godsway-sackey.org/`

`gs-app-platform` is a **temporary source/history backup**, not a second active
workspace once complete and verified. It must not be deleted until all its
unmerged changes, pull requests, test fixtures and history are accounted for.

## Intended single-repository structure

```text
godsway-sackey/
├── apps/            Flutter applications (HealthOS, myHealth, Church, Store, etc.)
├── packages/        Shared Flutter/Dart libraries and interfaces
├── services/        Actual Cloudflare Workers, D1 migrations, tests
├── cloudflare/      Deployment configurations only (no duplicate app source)
├── functions/       Cloudflare Pages Functions only if genuinely used; audit first
├── profile/         Main website profile and legal source
├── website/         Public applications catalogue / website pages
├── scripts/         Build, test, deployment and read-only audit entrypoints
├── docs/            Documentation and reviewed design/architecture contracts
├── contracts/       Transitional location; reconcile after dependency inventory
├── ideas/           LOCAL ONLY — never pushed to this GitHub repository
├── AGENTS.md
├── GEMINI.md
└── README.md
```

`dist/`, `dist-gs-apps/`, caches, logs, local clinical databases and secrets are
**generated/private outputs, not source folders to push to Git**.

### Backend responsibility boundaries

A single **repository** does not mean a single process or database with access to
every application's records. `services/gs-api` is the existing GS portfolio
Worker and its `gs-core` D1 database. HealthOS administrative control-plane
tables can have a separate `ho_` namespace; encrypted facility clinical records
must remain in their own protected storage.

`services/identity-api` is an older, local-only SoOS/OIDC prototype. Audit whether
any GS application still depends on it before deciding whether to move it to its
own SoOS repository or retire it. Do not silently merge identity providers.

`cloudflare/` contains infrastructure/configuration, and `functions/` might
contain Pages Functions. The latter requires a file-by-file inventory to decide
whether an endpoint belongs in the existing Worker. Different names alone do
not prove duplicated functionality.

### Website and app deployment remain separate

Keep both deployments in the **same source repository** but with separate
build output directories:

- Website: `python3 scripts/build_pages.py` → `dist/`.
- Eight-app hub: `bash scripts/build_gs_app_hub.sh` → `dist-gs-apps/`.
- Hub deployment: `bash scripts/deploy_gs_app_hub.sh` after build verification.

The above app scripts are part of the intended merged source; they may not yet
be present in this branch. Do not attempt deployment from this preliminary PR.

## Consolidation scope
`ideas/` stays on the Mac, excluded by `.gitignore` and not transferred to GitHub.
Any separate Git history the user maintains specifically for `ideas/` remains local.

The guarded importer `scripts/merge_gs_platform_backend.sh` fetches the approved
HealthOS control-plane backend branch, saves a local Git bundle and staged patch
of the older clone, and uses a three-way merge for backend files that may have
changed in Gemini's workspace. It **never** stages, commits, pushes, deploys,
applies D1 migrations, deletes the sibling clone, or touches `ideas/`.
Unexpected conflicts stop the import, preserving both copies for manual review.

Legacy `cloudflare/apps.json` / old per-app deploy scripts are not the new
one-project hub authority. Identify all callers, disable obsolete entrypoints
after verification, and preserve historical configs in Git history.

## Before migration or deletion

Run the read-only inventory:

```sh
cd /Users/gee/Projects/godsway-sackey
bash scripts/audit_single_workspace.sh
```

Then: capture clean/safe snapshots of both repositories; inspect Git status and
uncommitted Gemini changes; reconcile divergent files by content rather than
directory name; stage only reviewed source, not logs or data; verify Flutter,
TypeScript, website and Cloudflare builds; publish to the **one** target
repository; verify deployed assets and branch history; only then retire the
duplicate local clone and archive the former private GitHub repository.

**Never use `rm -rf`, `git reset --hard`, or a bulk overwrite to do this.**
