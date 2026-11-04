# HealthOS local QA — 04 November 2026

## Source control baseline

- Repository: `godsway-sackey/godsway-sackey` (private).
- Pinned code baseline: `205ae0135a52b2cc3d0655fc1d896a4c0dcd3bed` (`main` after PR #58).
- QA branch: `test/healthos-local-qa-20261104`; it contains this checklist and the pinned code baseline, not an unreviewed integration of historical local changes.
- PRs already merged into baseline: #54 (PWA assets), #55 (regression guard), #56 (finance date form), #58 (synthetic ANC histories). Do not re-cherry-pick them.
- The separate checkpoint `82ae79363d64c46be1ef5b9317bccc8f8c69d2e9` remains protected as `safety/healthos-checkpoint-82ae793-20261104`. Its four local client-portal modifications were **not automatically included**, since this branch diverged from the latest main. Review differences before selecting any needed part.
- This is **local QA only**. Do not auto-merge, deploy production, purge local storage, reset working trees, or use real patient data.

## Mac checkout — retain existing local work

Run on the user's Mac, not inside GitHub Actions or an agent container:

```bash
cd /Users/gee/Projects/godsway-sackey
git status --short
git branch --show-current
# Review/stage and commit intentional local edits on the CURRENT branch first.
# Do not use git clean, reset --hard, force-push or indiscriminate git add -A.
git fetch origin --prune
git worktree add -b qa/healthos-local-20261104 \
  ../godsway-healthos-local-qa origin/test/healthos-local-qa-20261104
cd ../godsway-healthos-local-qa
git rev-parse HEAD
git status --short
```

The new sibling worktree holds the QA snapshot; the original checkout and its untracked files remain untouched. If a worktree or branch with that name exists, inspect `git worktree list` before choosing a new unique name; never force-overwrite.

## Required automated gates

```bash
cd /Users/gee/Projects/godsway-healthos-local-qa/apps/HealthOS
flutter pub get
flutter analyze
flutter test test/finance_retrospective_entry_test.dart
flutter test test/finance_period_cashflow_test.dart
flutter test test/modules/onboarding/training_cohort_test.dart
flutter test test/modules/onboarding/training_store_test.dart
flutter test test/modules/rch/form_a_anc_disaggregation_test.dart
flutter test
flutter build web --release
```

Record each command's exact pass/fail and any failing test name. Do not silently skip unrelated failures. Confirm checked-out SHA and verify Git stays clean after Flutter builds (`git status --short`).

## Manual QA (synthetic data only)

1. 320px, 390px, tablet, desktop and 2x text: forms, keyboard, save, cancel, no overflow; dual Orange/Teal themes and returning-user PIN login.
2. Finance: both income and expenditure can be backdated with DD-MM-YYYY entry/calendar; invalid/leap/future dates behave as expected; transaction date affects period and export; `recordedAt` retains actual audit timestamp. Review any other legacy date display using slashes/ISO before claiming portfolio-wide consistency.
3. ANC training: each fictional pregnancy has one booking, chronological visits and no skipped sequence; 8th-visit pregnancy set is a subset of 4th-visit pregnancy set. Registrations are attendances; trimester registration groups do not exceed registrations. **Do not claim typed Form A projection or unsupported other report disaggregation is complete merely from training encounter tests.** See #50.
4. Local network: the actual 2–3 physical-device OPD → consultation → lab → result workflow, offline operation, authentication, retry and conflicts **remain blocked** by #52/#29/#30. Multiple devices opening the same web origin does not prove LAN synchronization.

## Release gate

Staging-only Cloudflare preview may follow only after the relevant source test/build outputs, security review, commit SHA, affected app list, deployment route and rollback path are recorded under #53. Verify Git-based auto-production deployment triggers before any PR merge. Never touch client websites `ghnc-store`, `ghnc-app` or `rfen`. Do not use production patient records in preview. No automatic Cloudflare deploy from this QA branch.
