# Controlled migration plan for each HealthOS application

## Phase 0 — inventory, baseline (no modifications)

Inspect `git status`, branch, app root, framework, theme, UI component library, routes, forms, reporting, data stores, access controls, user roles and test commands. Snapshot 5–10 representative screens with **synthetic data**. Produce `UI_AUDIT.md` including a source-file map and an explicit list of clinical invariants.

## Phase 1 — design tokens and primitives

Choose the right adapter: local-path Flutter package for Flutter; CSS variables and existing HTML/TS UI primitives for web; retain all existing dependencies and architecture unless separately approved. Implement semantic tokens, common fields, section headers, banners, primary/secondary buttons and responsive scaffold. Do not modify backend/data models.

## Phase 2 — controlled vertical slice

Migrate exactly one representative workflow: **CHPS** e.g. simple vitals entry or patient registration; **Health Centre** e.g. triage/OPD vitals or patient registration. Select the actual existing module after inventory. Test create → validate → save → restart/reopen → review → report downstream where applicable. Approve parity before expanding.

## Phase 3 — module batches

Prioritise entry screens with repeated usage and high friction, then dashboard/navigation, then view screens/settings, then print/report layouts (preserve official templates). Every batch includes before/after comparison, functional tests, and rollback note. Do not silently introduce features.

## Phase 4 — integration and rollout

Test Android and iOS simulators/devices for Flutter, relevant mobile browsers/tablets/desktops for web, offline, text scaling, keyboard, input types and access controls. Commit only approved files with clear message and verification log. Update a central migration table of app, module, commit, parity and outstanding issues.

## App-by-app policy

- CHPS app: only configured/authorised facility services; do not assume deliveries are always performed at CHPS; preserve ANC, PNC, child immunisation, stock and referral logic, facility permissions, and national reporting forms.
- Health Centre app: preserve applicable clinic/Health Centre services and role-based operations; do not introduce hospital-only workflows simply for feature symmetry with other applications.
- myHealth: is visual reference; not a mandate to rewrite its persistence or consent model.
- DiagnosticsOS/PharmacyOS/other apps: adopt style and primitives incrementally; keep their specialised safety workflow intact.

## Pending dependencies

CHPS and Health Centre source repositories were not included in reference upload. Therefore **do not pre-select file paths, architecture, target widget names or dependencies** for those apps yet; agent must inspect them first. Do not claim integration complete from this specification alone.
