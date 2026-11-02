# 02 — SoOS Arena and application experience

## Arena purpose
Arena is the optional universal entry point into the SoOS ecosystem: identify, discover apps, see community contributions and barter activity, manage permissions, and—after launch authorization—access the OC wallet and participating commerce. Existing Flutter apps remain independently installable and offline-capable; Arena is not a mandatory runtime dependency.

## Information architecture — four-item maximum
**Bottom tabs:** `Home` · `Explore` · `Wallet` · `Profile`  
**Settings:** labelled header or accessible Profile menu, not a fifth tab.  
**Home:** recent apps, action shortcuts, voluntary verified community contributions, barter offers and pending items; show no sensitive app data without an authorized, explicit integration.  
**Explore:** Apps, Games, Barter/Market, Community Tasks, Challenges filters.  
**Wallet:** for pilot, `Contribution Credits` (non-transferable recognition, never money) and a clearly marked *OC wallet not yet available* state; never display pretend spendable balances. Later OC available, pending, held, statements and dispute receipts.  
**Profile:** display name, organization memberships, credentials, consent, devices, privacy, logout.

### Universal SoOS mobile design requirements
- Reuse `packages/soos_brand` and `packages/soos_ui`. Open Canvas `#F4F7F5`, surface white `#FFFFFF`, teal `#14B8A6`, emerald `#10B981`, blue `#2563EB`, ink `#24332F`, active bottom-nav red `#B42318` plus underline/semantic selection.
- 2–4 bottom destinations, icons >=34 logical px, labels always visible >=15sp, bar >=92 logical px plus safe area; targets >=48×48 logical px (SoOS preferred >=56 high), body text >=17sp; test 200% scaling.
- Large click/tap controls, minimal typing, understandable currency/reward terminology, no overloaded dashboards or artificial complexity. Every action must have a working state, offline message or an explicitly disabled availability state.
- Do not use red as the only warning/active indicator. Localize currency (GHS) separately from OC. Support low-end Android phones, screen readers and low-bandwidth conditions.

## User journeys
**Visitor to user:** Launch Arena → browse public listings anonymously → sign up with passkey or secure alternative → optional profile/handle → opt in to each connected app. Do not require KYC for nonfinancial ordinary app discovery unless separately justified.

**User opens Church/openQual:** Select listed app → local launch/install link → app asks whether to link soosID → user sees permission summary → identity-only scoped token issued; no automatic data upload or access to records.

**User logs community contribution:** Choose an activity/volunteer program (any accepted sector) → consent and record evidence proportionate to its risks → awaiting review → authorized reviewer verifies or returns for correction → CC recognized once with evidence receipt → member sees decision and appeal path. No wallet credit, no automatic OC.

**Player completes learning game:** select game → achievements stored in game scope → XP awarded under published rules → optional verified educational challenge earns CC only if specifically authorized, inclusive and protected against exploitation. No wagers, loot boxes for money, or OC cash prizes by default.

**Barter today (pilot):** member lists an item or service and what they seek → counterpart proposes direct or mixed exchange → both accept → optionally agree on handoff → each confirms fulfillment or opens a dispute. No wallet, ranking, or OC.

**Vendor (future):** seller registers shop organization → accepted published listing → priced in normal fiat or qualified OC mode, clearly labelled → buyer agrees → OC payment only after permitted live wallet launch and online confirmation; offline draft is not paid.

## Games charter
Games may teach environmental awareness, community knowledge, mathematics, health literacy, or offer simple entertainment. Store their own saves locally, optionally sync to an opted-in account. XP, leaderboards and badges are distinct from wallet value. Separate adult/child experiences, guardian permissions when appropriate, age-appropriate privacy, no manipulation, no pay-to-win financial rewards, no random outcomes with prizes of monetary value unless separately reviewed and licensed. Focus on fair play and prevention of exploit farming.

## App registry and security
Developer submits signed app metadata, platform package/release references, support/terms URLs, public source/repository license status if relevant, permissions, privacy summary, API scope requests, content/game age classification, screenshots and version. Automated checks + human review approve publication. Revocation/removal does not silently uninstall previously installed apps; security advisory flows and update notices are required. Use publisher identity separate from citizen handle.

### Example scoped app permissions
`profile:basic:read`, `organization:membership:read`, `wallet:balance:read` (gated), `wallet:payment_request:create` (gated), `impact:summary:read`, `notifications:send` (rate-limited). Never offer broad `read_all_user_data` or `read_all_apps`. Allow revoke and audit.

## Public pages
A public directory can be statically served from `site/` or a web portal. Marketplace listings and apps may be indexed with no personal/private data. Wallet history and account management require authentication, authorization and TLS. Offline Arena PWA can cache public metadata but must label it as potentially stale.

## Open-source policy
An app may be free software, open-core, proprietary, or dual-licensed only if accurately labelled; do not use "open source" for merely downloadable software. For truly open-source apps, respect OSS licenses. Financial support may take the form of donations, paid support, hosted services or lawful premium extras, not a false claim that purchasing an OSS license limits rights granted by the underlying license.

## Inclusive design for cooperative exchange
- Replace default competitive leaderboards with personal contribution history, community-wide aggregate impact summaries, and non-ranked community milestones.
- Never sort members by wallet balance or portray wealth as merit. Search results may prioritize distance, availability, relevance or accessibility with explainable controls, not user wealth.
- A user can post **I have**, **I need**, or **I can help** with large labelled actions; the entry flow works without pricing an item.
- A community facilitator can help someone who lacks a smartphone post or respond to an offer with delegated, revocable, scoped consent. No silent impersonation.
