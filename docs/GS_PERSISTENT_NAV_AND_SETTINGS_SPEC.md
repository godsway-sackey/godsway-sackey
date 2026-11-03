# GS persistent navigation and simple Settings standard

**Date:** 2026-11-03

## Rule

Settings is a destination **within the authenticated app shell**, not an external page that removes the bottom navigation. On phones, show the app's same 3–5 primary destinations after selecting Settings, with clear current page identification and a return path. On tablets/desktops, preserve the left rail/sidebar. Settings → Profile, Settings → Account, Settings → Facility, Settings → Users, Settings → Licence and Settings → Local Node may open full-screen routed detail editors; the root app shell must retain context and prevent double navigation bars. Never create a modal multi-field settings form.

## App-specific audit

- **Wealth / SmartSusu**: PR #9 uses a shell-level `_settingsOpen` view for fixed-mode apps so the 4-tab Home / Planner / Growth / Support bar remains. Keep this pattern and keyboard-stable form controllers.
- **HealthOS**: the clinical `ResponsiveScaffold` creates a bottom bar for the root Settings workspace. However, routed nested Settings tools use independent Scaffolds and can hide it. Make root Settings simplified and use either a shell navigator with shared bar or an explicit persistent Settings-tab context; do not accidentally show two bars.
- **EMR / Extract / QualiCode / myHealth / Church / Store / GS Console**: review each app's actual Settings route. Apps that push a full-screen Settings route and lose their primary navigation should move its root Settings to the shell's selected content or use a persistent tab navigator. Do not alter authenticated navigation or data permissions while addressing visual persistence.
- **GS Console**: owner-only profile and key management must never become publicly reachable simply by placing it in common navigation.

## UX

Use four or fewer ordinary navigation items whenever possible; put less-used but permitted actions in Settings or More rather than duplicating the same actions in circular shortcut rows. Preserve each app theme colour. In SmartSusu, prefer large plain-language prompts with one action at a time and a visible Save; avoid finance jargon, surprise calculations and hidden buttons below the fold. In Wealth, focus must stay on salary/amount until the user moves it; do not recalculate/save while incomplete text is being entered.

## Tests

For each app: open Settings from every tab; assert primary nav remains visible on phones; switch tabs while Settings is open without an orphan route; verify Android back, deep links, sign out, profile/facility switch, keyboard and ≥200% text scaling. Test under 320/390/768/1280 logical px. A Settings nested detail editor may intentionally show a clear Back control if the shell bar remains accessible through its parent.
