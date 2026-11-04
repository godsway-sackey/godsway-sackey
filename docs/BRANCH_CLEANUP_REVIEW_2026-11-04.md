# Branch cleanup review — 4 November 2026

Private repository: `godsway-sackey/godsway-sackey`. Refreshed with `git fetch origin` during this audit. This is a dated snapshot, not a merge approval.

Accepted source baseline: `origin/main` at `205ae0135a52b2cc3d0655fc1d896a4c0dcd3bed`.
Current checkout moved from `chore/local-smartsusu-wealth-assets` (`82ae793`, 86 commits behind main and 2 ahead) to `chore/repo-branch-cleanup-20261104`, based on that main commit. The original branch, commits, safety checkpoint, untracked `branch-audit.txt`, and other worktrees remain intact. Only audit tooling and guidance were edited; application code was not edited.

The final status check also found an unstaged `apps/HealthOS/pubspec.lock` change marking `gs_storage` as a direct dependency rather than transitive. This audit did not run Flutter or edit that file. Its origin is unverified; it was preserved and is outside these audit changes.

## Consolidation findings

- 44 remote branch refs including main; symbolic `origin/HEAD` excluded. Of the other 43, 14 are already contained in main and 29 have unmerged history. Unmerged history is not proof of missing features: some branches contain superseded implementations or changes already implemented differently.
- The pasted audit compared against an old HEAD, which incorrectly made recently merged work look outstanding. `origin/BRANCH_NAME` was a placeholder, not an existing ref. The new script uses actual refs and compares against main.
- The pasted HealthOS execution reports 497 passing and 20 failing tests, followed by a successful web build. That build does not establish test acceptance. The suite was not rerun during this branch-only audit.
- Local `main` at `fc7a116` has one unique commit and lacks 86 main commits; do not reset it. Its commit is also preserved in the old checkpoint branch. The old checkpoint contains SmartSusu analyzer/lockfile changes and HealthOS portal changes in addition to asset history; it must not be merged wholesale.
- `integration/portfolio-consolidated-20261104` already contains current main plus 20 commits. Its worktree has a modified HealthOS lockfile and an untracked audit file; it was inspected only. Its tracked tree matched the refreshed remote HealthOS integration candidate during this audit. This does not verify its uncommitted state.
- PR #61 includes the startup and report QA work. Review this combined current candidate rather than independently merging overlapping #59 and #60. PR #61 still has a failed SonarCloud check and its documented screenshot/restart gates. No production deployment approval is implied.
- PR #43 has six successful reported checks and no reviews, but remains draft with an explicit local app-hub/Flutter build review requirement. It is a separate narrow build-tools candidate, not approval to merge every divergent app branch.
- Preserve PR #14 per the phase-0 hold, PR #44 per its DO NOT MERGE scope, all safety branches, and all worktrees. Other stale security/onboarding/UI branches require selective comparison against current behavior. Do not reintroduce obsolete admin entry routes, combined finance identities, or unsafe clinical exchange.

## Ordered next steps

1. Use current main for new tasks. Start with the AGENTS freshness check; never treat the old local main or checkpoint as the baseline.
2. Reconcile the existing HealthOS candidate lockfile deliberately, resolve failed security/quality checks, run required local tests and builds, and review rendered phone/desktop evidence. Confirm Cloudflare auto-deploy configuration before any main merge; merging must not silently become an unauthorized deployment.
3. Merge accepted candidates one at a time with their reviewed head SHAs. Review #43 independently. Selectively port genuinely missing changes from remaining branches, preserving records, permissions, and app boundaries.
4. After accepted merges and rollback verification, re-run the audit. The contained branches below require no merge. They are deletion candidates only after checking open PRs and active use and retaining a recoverable ref/bundle. No refs or worktrees were deleted in this audit.
5. Distribute this guidance through the accepted main branch so future agents receive it. Local guidance cannot constrain agents already running in other worktrees or older clones. This audit is not portfolio consolidation completion.

## Remote ancestry inventory

`Ahead` counts commits in that branch missing from main; `behind` counts main commits missing from that branch. Ancestry does not assess data safety, code equivalence, CI or active ownership.

| Branch | State | Ahead | Behind | Treatment |
|---|---|---:|---:|---|
| `architecture/universal-offline-licensing-healthos-20261103` | diverged | 5 | 126 | Preserve; review selectively |
| `audit/issue16-pr14-audit-20261103` | contained | 0 | 123 | Already contained; check active use before deletion |
| `chore/bring-local-pwa-icons-to-main-20261104` | contained | 0 | 18 | Already contained; check active use before deletion |
| `chore/healthos-no-regression-guard-20261104` | contained | 0 | 16 | Already contained; check active use before deletion |
| `chore/local-smartsusu-wealth-assets` | diverged | 2 | 86 | Preserve; review selectively |
| `chore/one-workspace-migration` | diverged | 17 | 145 | Preserve; review selectively |
| `feat/emr-date-private-exchange-myhealth-ui-20261103` | diverged | 35 | 125 | HOLD #14; never merge as a unit |
| `feat/healthos-finance-retrospective-dates-20261104` | contained | 0 | 14 | Already contained; check active use before deletion |
| `feat/issue18-emr-dob-age-20261103` | contained | 0 | 104 | Already contained; check active use before deletion |
| `feat/issue19-emr-register-dates-20261103` | contained | 0 | 100 | Already contained; check active use before deletion |
| `feat/review-gs-site-healthos-icons-20261103` | diverged | 23 | 86 | DO NOT MERGE #44 |
| `feature/healthos-simple-local-onboarding-20261103` | diverged | 4 | 125 | Preserve; review selectively |
| `feature/separate-wealth-smartsusu-20261103` | diverged | 38 | 129 | Preserve; review selectively |
| `fix/emr-xlsform-field-editor-20261103` | diverged | 26 | 130 | Preserve; review selectively |
| `fix/healthos-admin-first-simplified-20261104` | contained | 0 | 24 | Already contained; check active use before deletion |
| `fix/healthos-enrolled-login-routing-20261103` | contained | 0 | 61 | Already contained; check active use before deletion |
| `fix/healthos-facility-reporting-metadata-20261104` | contained | 0 | 20 | Already contained; check active use before deletion |
| `fix/healthos-finance-retrospective-entry-20261104` | diverged | 4 | 19 | Preserve; review selectively |
| `fix/healthos-local-qa-failures-20261104` | ahead | 8 | 0 | Preserve; review selectively |
| `fix/healthos-local-station-login-route-20261103` | diverged | 4 | 86 | Preserve; review selectively |
| `fix/healthos-report-no-fabricated-indicators-20261104` | ahead | 3 | 0 | Preserve; review selectively |
| `fix/healthos-training-anc-sequences-20261104` | contained | 0 | 13 | Already contained; check active use before deletion |
| `fix/issue38-gs-nav-brand-ci-20261103` | contained | 0 | 118 | Already contained; check active use before deletion |
| `fix/persistent-settings-navbar-20261103` | diverged | 15 | 126 | Preserve; review selectively |
| `fix/pwa-hub-build-no-source-icon-mutations-20261103` | diverged | 4 | 86 | Preserve; review selectively |
| `fix/settings-persistent-navigation-20261103` | diverged | 19 | 127 | Preserve; review selectively |
| `fix/wealth-planner-home-navigation-20261103` | diverged | 18 | 127 | Preserve; review selectively |
| `integration/healthos-current-admin-overview-20261104` | ahead | 19 | 0 | Preserve; review selectively |
| `main` | identical | 0 | 0 | Protect accepted baseline |
| `perf/healthos-fast-first-screen-20261104` | ahead | 5 | 0 | Preserve; review selectively |
| `preview-healthos-fast-20261104` | ahead | 8 | 0 | Preserve; review selectively |
| `preview-healthos-overview-20261104` | ahead | 20 | 0 | Preserve; review selectively |
| `refactor/public-site-one-source-20261103` | contained | 0 | 82 | Already contained; check active use before deletion |
| `refactor/site-single-source-profile-home-20261103` | diverged | 22 | 86 | Preserve; review selectively |
| `safety/healthos-checkpoint-82ae793-20261104` | diverged | 2 | 86 | Protect safety checkpoint |
| `security/healthos-fail-closed-module-activation-20261103` | contained | 0 | 126 | Already contained; check active use before deletion |
| `security/healthos-reject-unsigned-activation-20261103` | diverged | 4 | 125 | Preserve; review selectively |
| `test/healthos-local-qa-20261104` | ahead | 1 | 0 | Preserve; review selectively |
| `ui/church-store-grouped-homes-20261103` | diverged | 7 | 133 | Preserve; review selectively |
| `ui/emr-compact-home-20261103` | diverged | 7 | 134 | Preserve; review selectively |
| `ui/emr-register-workspaces-summary-reports-20261103` | diverged | 56 | 131 | Preserve; review selectively |
| `ui/extract-qualicode-myhealth-grouped-homes-20261103` | diverged | 14 | 129 | Preserve; review selectively |
| `ui/healthos-unified-workstations-20261103` | diverged | 27 | 133 | Preserve; review selectively |
| `ui/issue17-emr-patients-20261103` | contained | 0 | 120 | Already contained; check active use before deletion |

## Open PR snapshot

CI conclusions are reported GitHub results, not local test runs. Draft status and failed checks must not be bypassed for cleanup.

| PR | Head → base | Draft | Failed reported checks |
|---|---|---|---|
| [#61](https://github.com/godsway-sackey/godsway-sackey/pull/61) | `integration/healthos-current-admin-overview-20261104` → `main` | True | SonarCloud Code Analysis |
| [#60](https://github.com/godsway-sackey/godsway-sackey/pull/60) | `perf/healthos-fast-first-screen-20261104` → `main` | True | SonarCloud Code Analysis |
| [#59](https://github.com/godsway-sackey/godsway-sackey/pull/59) | `fix/healthos-local-qa-failures-20261104` → `test/healthos-local-qa-20261104` | True | SonarCloud Code Analysis |
| [#44](https://github.com/godsway-sackey/godsway-sackey/pull/44) | `feat/review-gs-site-healthos-icons-20261103` → `refactor/site-single-source-profile-home-20261103` | True | SonarCloud Code Analysis |
| [#43](https://github.com/godsway-sackey/godsway-sackey/pull/43) | `fix/pwa-hub-build-no-source-icon-mutations-20261103` → `main` | True | None reported |
| [#42](https://github.com/godsway-sackey/godsway-sackey/pull/42) | `fix/healthos-local-station-login-route-20261103` → `main` | True | SonarCloud Code Analysis |
| [#41](https://github.com/godsway-sackey/godsway-sackey/pull/41) | `refactor/site-single-source-profile-home-20261103` → `main` | True | SonarCloud Code Analysis |
| [#14](https://github.com/godsway-sackey/godsway-sackey/pull/14) | `feat/emr-date-private-exchange-myhealth-ui-20261103` → `main` | False | Analyze and test EMR; Flutter apps and shared packages; SonarCloud Code Analysis; Validate myHealth; check (apps/emr, test/app_smoke_test.dart test/patient_date_exchange_test.dart test/emr_store_tes...; check (apps/myHealth, test/myhealth_vertical_slice_test.dart test/app_smoke_test.dart); settings (emr, test/app_smoke_test.dart) |
| [#13](https://github.com/godsway-sackey/godsway-sackey/pull/13) | `security/healthos-reject-unsigned-activation-20261103` → `main` | True | Flutter apps and shared packages; SonarCloud Code Analysis |
| [#12](https://github.com/godsway-sackey/godsway-sackey/pull/12) | `feature/healthos-simple-local-onboarding-20261103` → `main` | False | Flutter apps and shared packages; SonarCloud Code Analysis |
| [#11](https://github.com/godsway-sackey/godsway-sackey/pull/11) | `architecture/universal-offline-licensing-healthos-20261103` → `main` | True | Flutter apps and shared packages |
| [#1](https://github.com/godsway-sackey/godsway-sackey/pull/1) | `chore/one-workspace-migration` → `main` | True | None reported |

## Repeatable checks

```bash
git status --short --branch
git worktree list
git fetch origin
python3 scripts/audit_branches.py --require-current
python3 scripts/audit_branches.py --json
python3 -m unittest discover -s scripts -p 'test_audit_branches.py' -v
```

The audit script is read-only and does not fetch. `--require-current` returns 1 for a stale HEAD, 2 for a Git error, and 0 if HEAD contains the fetched baseline. It cannot prove the server has not advanced since fetch, enforce compliance in another agent, or authorize a merge.

Validation: synthetic isolated Git-history test passed (contained/ahead/diverged/identical refs, symbolic HEAD exclusion, safety-ref marking, stale/current CLI exits, preservation of refs and unsaved files). The stale original checkout correctly failed the freshness check. The fresh cleanup checkout passes. No app tests/builds, UI QA, production changes, commits, pushes, PR merges or branch deletions were performed.
