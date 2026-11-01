# GS workspace audit — 2026-11-01

This evidence comes from the owner's read-only audit of the actual Mac workspace. **No local files or Cloudflare resources were changed by this report.**

## Verified local Git layout

- Active project: `/Users/gee/Projects/godsway-sackey`, current branch `main`, origin `git@github.com:godsway-sackey/godsway-sackey.git`.
- Second Git clone: `/Users/gee/Projects/gs-app-platform`, origin `git@github.com:godsway-sackey/gs-app-platform.git`.
- Main project `git status --short` showed `?? contracts/`.
- Second clone contained staged additions:
  - `contracts/HEALTHOS_ADMIN_CONTROL_PLANE_V1.md`
  - `scripts/audit_healthos_authority.py`
  - `scripts/test_audit_healthos_authority.py`.
- **Do not reset, delete, bulk-copy or merge either clone before reconciling these changes.**

## Why application changes do not push to the intended GitHub repo

The current main-branch website-only `.gitignore` excludes entire source trees:

`apps/`, `packages/`, `services/`, `cloudflare/`, `functions/`, `docs/`, `AGENTS.md`, `GEMINI.md`, and most application deployment scripts.

These are real, populated source directories; being ignored does **not** mean they are safe to delete. The draft monorepo `.gitignore` removes these whole-tree exclusions while keeping caches, secrets, local databases and generated builds excluded.

## Infrastructure classification grounded in actual local paths

| Current folder | Evidence | Decision |
| --- | --- | --- |
| `apps/` | All the Flutter applications, including HealthOS/myHealth | Keep and track |
| `packages/` | Shared app libraries | Keep and track |
| `services/gs-api/` | Live-targeted Worker config, `gs-core` D1, existing portfolio API | Keep as a separate service within the one monorepo |
| `services/identity-api/` | Legacy standalone SoOS/OIDC **local-only** prototype and migrations | Quarantine from active GS deployment; move only after verifying SoOS ownership and refs |
| `functions/api/submissions.js` | Single Pages Function source | Inspect call sites and deployment route; not safe to delete or merge solely based on folder name |
| `cloudflare/` | `apps.json` legacy per-app config, old tunnel example and Pages headers | Keep active configuration, retire obsolete per-app config after caller audit |
| `contracts/` | Untracked HealthOS control-plane contract in both clones | Reconcile content, then track one canonical source |
| `dist/`, `dist-gs-apps/` | Generated site and multi-app web deployment outputs | Keep locally when useful, ignore in Git; never source-of-truth |
| `website/`, `profile/` | Website authored source | Keep and track |
| `scripts/` | Both active and obsolete build/deploy entrypoints | Keep verified active scripts; mark obsolete ones after caller audit |

The list of `wrangler.toml` files includes independent examples under `ideas/`; those do not make them live Workers. Only actual deployment configuration plus Cloudflare route/binding inspection proves production use.

**A single Git repository does not mean one giant Worker or one shared clinical database.** HealthOS management can use restricted control-plane tables inside the reviewed backend; separate clinical data remain protected offline.

## Next changes, in order

1. Confirm Gemini is no longer changing the repository; capture both clones' branch/status/source backup references (no reset or delete).
2. Apply the reviewed monorepo `.gitignore` to the active working folder; use `git status` and a read-only source inventory to preview what would newly become trackable. Do not `git add -A` yet.
3. Inspect all untracked file paths, symlinks, nested Git repositories, oversized artifacts and possible credentials; refine ignore rules without hiding source.
4. Reconcile `contracts/`, staged source in the second clone, the latest Gemini local Flutter changes, and PR #2 D1 code by **individual file/content**. Prefer importing only reviewed content from the correct branch.
5. Run website build/verification, all eight app build/verification, and relevant Worker typecheck/tests; establish the final source tree.
6. Commit source safely in `godsway-sackey/godsway-sackey`, push and verify paths/branch on GitHub. Distinct Cloudflare Pages projects (website/app hub) can still build from the same repository.
7. Only then archive `gs-app-platform` and move the duplicate local clone out of the everyday working folder using a reversible archive; do not lose its git history or draft PRs.

No production migration, Worker deploy, D1 remote schema update or deletion is part of this preparation.
