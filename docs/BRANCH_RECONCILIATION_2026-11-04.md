# Branch reconciliation — entire GS portfolio (4 November 2026)

**Repository:** [godsway-sackey/godsway-sackey](https://github.com/godsway-sackey/godsway-sackey) (private)

**Main baseline:** `205ae0135a52b2cc3d0655fc1d896a4c0dcd3bed` at inventory time.

**Source:** connected GitHub branch listing and branch-to-`main` commit comparisons. The first 42 branch names existed at enumeration; the final integration branch was created during this audit, bringing the total to 43. Counts are approximate live snapshots; don't use them as a substitute for a fresh comparison before merging.

**Meanings:** *behind* (0 ahead) = main already contains the branch's ancestry, so merging it would add no unique commits; *ahead* = unmerged commits with latest main as ancestor; *diverged* = branch has independent commits and lacks newer main work; *identical* = main. This does NOT mean every changed file should be merged or that clinical/business verification is complete.

**Totals:** 22 diverged, 14 behind, 6 ahead, 1 identical.

## All remote branches, reviewed against main

| Branch | Graph | Ahead | Behind | Recommended treatment |
|---|---|---:|---:|---|
| `architecture/universal-offline-licensing-healthos-20261103` | diverged | 5 | 126 | High-risk stale HealthOS branch; selective review only |
| `audit/issue16-pr14-audit-20261103` | behind | 0 | 123 | Already contained; archive after owners confirm |
| `chore/bring-local-pwa-icons-to-main-20261104` | behind | 0 | 18 | Already contained; archive after owners confirm |
| `chore/healthos-no-regression-guard-20261104` | behind | 0 | 16 | Already contained; archive after owners confirm |
| `chore/local-smartsusu-wealth-assets` | diverged | 2 | 86 | Preserve icons/portal checkpoint; manually port only needed edits |
| `chore/one-workspace-migration` | diverged | 17 | 145 | Diverged; compare changed files individually |
| `feat/emr-date-private-exchange-myhealth-ui-20261103` | diverged | 35 | 125 | Diverged; compare changed files individually |
| `feat/healthos-finance-retrospective-dates-20261104` | behind | 0 | 14 | Already contained; archive after owners confirm |
| `feat/issue18-emr-dob-age-20261103` | behind | 0 | 104 | Already contained; archive after owners confirm |
| `feat/issue19-emr-register-dates-20261103` | behind | 0 | 100 | Already contained; archive after owners confirm |
| `feat/review-gs-site-healthos-icons-20261103` | diverged | 23 | 86 | DO NOT MERGE #44 |
| `feature/healthos-simple-local-onboarding-20261103` | diverged | 4 | 125 | High-risk stale HealthOS branch; selective review only |
| `feature/separate-wealth-smartsusu-20261103` | diverged | 38 | 129 | Diverged; compare changed files individually |
| `fix/emr-xlsform-field-editor-20261103` | diverged | 26 | 130 | Diverged; compare changed files individually |
| `fix/healthos-admin-first-simplified-20261104` | behind | 0 | 24 | Already contained; archive after owners confirm |
| `fix/healthos-enrolled-login-routing-20261103` | behind | 0 | 61 | Already contained; archive after owners confirm |
| `fix/healthos-facility-reporting-metadata-20261104` | behind | 0 | 20 | Already contained; archive after owners confirm |
| `fix/healthos-finance-retrospective-entry-20261104` | diverged | 4 | 19 | High-risk stale HealthOS branch; selective review only |
| `fix/healthos-local-qa-failures-20261104` | ahead | 8 | 0 | Review and test as separate PR |
| `fix/healthos-local-station-login-route-20261103` | diverged | 4 | 86 | High-risk stale HealthOS branch; selective review only |
| `fix/healthos-report-no-fabricated-indicators-20261104` | ahead | 3 | 0 | Review and test as separate PR |
| `fix/healthos-training-anc-sequences-20261104` | behind | 0 | 13 | Already contained; archive after owners confirm |
| `fix/issue38-gs-nav-brand-ci-20261103` | behind | 0 | 118 | Already contained; archive after owners confirm |
| `fix/persistent-settings-navbar-20261103` | diverged | 15 | 126 | Diverged; compare changed files individually |
| `fix/pwa-hub-build-no-source-icon-mutations-20261103` | diverged | 4 | 86 | Diverged; compare changed files individually |
| `fix/settings-persistent-navigation-20261103` | diverged | 19 | 127 | Diverged; compare changed files individually |
| `fix/wealth-planner-home-navigation-20261103` | diverged | 18 | 127 | Diverged; compare changed files individually |
| `main` | identical | 0 | 0 | Protected production reference |
| `perf/healthos-fast-first-screen-20261104` | ahead | 5 | 0 | Review and test as separate PR |
| `preview-healthos-fast-20261104` | ahead | 10 | 0 | Preview-only infrastructure; never merge deployment automation blindly |
| `refactor/public-site-one-source-20261103` | behind | 0 | 82 | Already contained; archive after owners confirm |
| `refactor/site-single-source-profile-home-20261103` | diverged | 22 | 86 | Diverged; compare changed files individually |
| `safety/healthos-checkpoint-82ae793-20261104` | diverged | 2 | 86 | PROTECT checkpoint; never delete |
| `security/healthos-fail-closed-module-activation-20261103` | behind | 0 | 126 | Already contained; archive after owners confirm |
| `security/healthos-reject-unsigned-activation-20261103` | diverged | 4 | 125 | High-risk stale HealthOS branch; selective review only |
| `test/healthos-local-qa-20261104` | ahead | 1 | 0 | Keep pinned QA baseline |
| `ui/church-store-grouped-homes-20261103` | diverged | 7 | 133 | Diverged; compare changed files individually |
| `ui/emr-compact-home-20261103` | diverged | 7 | 134 | Diverged; compare changed files individually |
| `ui/emr-register-workspaces-summary-reports-20261103` | diverged | 56 | 131 | Diverged; compare changed files individually |
| `ui/extract-qualicode-myhealth-grouped-homes-20261103` | diverged | 14 | 129 | Diverged; compare changed files individually |
| `ui/healthos-unified-workstations-20261103` | diverged | 27 | 133 | High-risk stale HealthOS branch; selective review only |
| `ui/issue17-emr-patients-20261103` | behind | 0 | 120 | Already contained; archive after owners confirm |
| `integration/healthos-current-admin-overview-20261104` | ahead | 8 | 0 | Current Screen-2 integration candidate (draft PR #61) |

## Immediate integration order / release gates

1. **Screen 2 required, Screen 1 forbidden:** [PR #61](https://github.com/godsway-sackey/godsway-sackey/pull/61) replaces obsolete local administrator welcome with the grouped `HealthOS Overview` and four destinations. Still retains local PIN, facility directory, typed reporting fields and primary-site isolation. It inherits [PR #60](https://github.com/godsway-sackey/godsway-sackey/pull/60)'s startup optimization; do not merge #60 a second time. The old `HealthOsLocalAdminHome` class name remains temporarily for compatibility but its obsolete **presentation/text is removed**. Compare actual UI screenshots after CI.
2. **Report errors:** [draft PR #59](https://github.com/godsway-sackey/godsway-sackey/pull/59) CI passed on its own branch; selectively reconcile with #61, not the old QA tree. Independent [report provenance branch](https://github.com/godsway-sackey/godsway-sackey/tree/fix/healthos-report-no-fabricated-indicators-20261104) needs separate clinical review; do not fake unsupported disaggregations.
3. **LAN node:** [issue #52](https://github.com/godsway-sackey/godsway-sackey/issues/52) remains actual unimplemented standalone multi-device authenticated HTTPS service; a local IP, browser tab or hotspot alone is not proof.
4. **Other portfolio work:** Review divergent EMR, Wealth/SmartSusu, public-site, PWA icon/build, security and app UI branches by files/changes. Avoid merging whole branches that are 86–145 commits behind `main`. Keep `ghnc-store`, `ghnc-app`, `rfen` and production domains unchanged during QA.
5. **Production safety:** Before any merge to `main`, confirm Cloudflare Git integrations/production auto-deploy, CI, human screenshot acceptance, synthetic data, and a rollback. Use a separate Pages preview branch for testing.

## Owner's terminal commands (read-only refresh)

```bash
cd /Users/gee/Projects/godsway-sackey
git fetch origin --prune
git branch -r
git log --oneline --decorate -8 origin/main
git rev-list --left-right --count origin/main...origin/integration/healthos-current-admin-overview-20261104
git worktree list
```

**Never** merge every branch in a loop, run `git reset --hard`, use `git clean -fd`, or delete protected safety branches. No branch was deleted during this audit.
