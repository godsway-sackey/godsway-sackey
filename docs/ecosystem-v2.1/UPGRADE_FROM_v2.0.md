# Upgrade note — v2.0 → v2.1

## Why
Founder's requirement: do not restrict social contribution to ecology; make direct barter foundational; treat OC as a fair, noncompetitive common exchange system.

## Changed files
`README.md`, `01_PRODUCT_VISION_AND_PRINCIPLES.md`, `02_ARENA_APP_AND_EXPERIENCE.md`, `04_OPENCOINS_ECONOMY_AND_LEDGER.md`, `05_OPENORACLE_AND_MARKETPLACE.md`, `06_SYSTEM_ARCHITECTURE_AND_SECURITY.md`, `07_REGULATORY_GOVERNANCE_AND_RISKS.md`, `08_ROADMAP_TESTS_AND_DECISIONS.md`, `AGENTS.md`, `SOURCES.md`, Mermaid diagrams and `decisions/ADR-001.md`. New `09`, `10`, and `ADR-002` docs. Includes new v1 barter and community claim JSON schemas and example events; **do not misapply ledger transaction schema to pure barter**.

## Data migration
Legacy `impact_points` should remain internally identifiable until a versioned migration to `contribution_credits`, preserving original event evidence, policy version, unit and dates. No migration or mapping can turn these into OC. Keep game XP separate.

## Release status
Specification only. No live currency has been issued or authorized.
