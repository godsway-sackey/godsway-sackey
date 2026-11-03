# Navigation, density and responsive rules

## Shared visual flow, role-specific information architecture

- **myHealth:** source uses four bottom tabs — Home, Records, Services, More. These names and navigation functions are **NOT a cross-app requirement**.
- **CHPS:** organise the field worker's core tasks around context, patient registration/search, home/community visits, maternal/child services, screening, stocks/referrals and reporting as the existing app supports. Only display permitted facility capabilities.
- **Health Centre:** arrange role-aware OPD/queue, consultations, triage, medications/dispensing, referrals, diagnostics, clinic services and reporting **only if implemented**. Prefer information architecture that reduces switching patients and losing encounter context.
- In both clinical apps: stable patient/encounter context in header or sticky context strip while navigating form steps. Clear Back and Cancel boundaries; protect unsaved changes.
- Avoid arbitrary nested tabs and duplicated settings cards. Use a smaller mobile destination set; on wide layouts transition to rail/sidebar without hiding critical tasks.

## Responsive verification targets (illustrative, not screenshots' exact source viewport)

- Small phone: ~360x800 logical viewport.
- Standard phone: ~390x844 or 414x896.
- Tablet: ~768x1024.
- Desktop/large landscape web: ~1280x800.
- Verify 1.0x, 1.3x and ~2.0x text scaling, keyboard open, landscape, long option labels, device notch/safe areas.

## Layout rules

- At phone width use single-column form fields and full-width actions; minimal horizontal scrolling. Horizontal scroll is acceptable for genuine wide reporting tables with frozen label/headers where supported.
- On tablets use a bounded column or multiple responsive columns **only when relationships stay clear** and keyboard/assistive tech reading order stays logical.
- For dense registers use a list/detail or compact table view with drill-down form, not shrunken 18px text and tiny controls.
- Controls must never overflow, become clipped, or be hidden behind the bottom bar/keyboard. Long dropdown selected text must wrap, ellipsize with a full-label accessibility alternative, or use a different selection pattern.
- Every status and colour state needs readable text, not colour alone. Retain usable error/empty/offline/loading states.

## Implemented workstation destination contract (2026-11-03)

- **HealthOS admin portal:** four destinations `Overview / Facilities / Analytics / Settings`; rounded mobile navigation and labelled wide rail. The Clinical shortcut may appear only when a facility exists, and must pass through current authorisation.
- **Facility administration:** seven management sections are visible in a grouped phone menu; tapping opens a focused page with Back to sections. Wide layout uses the same grouped section list in a bounded sidebar. Embedded focused modules retain their previous behavior.
- **Clinical workstation:** mobile retains `Home / Patients / Services / Settings / Sign out`, including the working sign-out callback. It may be rendered in a rounded, padded navigation bar. Wide rail remains `Home / Patients / Services` with settings/sign-out trailing controls. Do not arbitrarily reduce this to the EMR app's four-tab list.
- **Quick actions:** cap at four per primary home. Use labelled circular icons; wrap to two columns if less than 280 logical px of available width. Keep the actual route and security checks unchanged.
- Verify reachability, session semantics, long labels and no overflow at 320, 390, 768 and 1280 logical px. The selected accent and focus visuals derive from the live theme.
