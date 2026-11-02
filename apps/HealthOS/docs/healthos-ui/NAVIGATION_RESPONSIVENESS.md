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
