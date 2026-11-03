# Godsway Sackey Brand Reference

## Status and source

This is the canonical, reusable Godsway Sackey / portfolio brand reference.

**Updated:** The high-precision, Apple-grade minimalist brand design system established in `geesway_studio` (`1209 Studio`) is the confirmed active master design standard across the GEESWAY Ventures projects and the Godsway Sackey profile platform.

---

## 1. Master Godsway Sackey / Portfolio Brand

Use this foundation across public-facing surfaces, consulting advisory channels, and portfolio projects.

### Brand name and positioning

- **Brand name:** Godsway Sackey
- **Established professional context:** digital health architecture, health systems, health informatics, research, evaluation, and evidence-led implementation.
- **Portfolio principle:** precise, modern, calm, credible, durable, and evidence-led.

---

## 2. System Design Language — Studio Minimal Standard (Apple Grey & Graphite)

> **This is the confirmed, active design system matching the `geesway_studio` standard.**
> Implemented across `profile/index.html` and `profile/assets/css/profile.css`.

### 2a. Studio Minimal Palette (Default)

A high-precision, calm, Apple-grade aesthetic. Neutral grey canvas, graphite primary, silver accents, and emerald status indicators.

| Role | CSS variable | Value | Notes |
|---|---|---|---|
| Page canvas | `--bg-main` | `#F5F5F7` | Apple Light Grey |
| Card surface | `--color-card` | `#FFFFFF` | Pure white |
| Body text | `--text-main` | `#1D1D1F` | Deep graphite |
| Primary text & headings | `--color-primary` | `#1D1D1F` | Deep graphite |
| Accent & Dark actions | `--color-accent` | `#1D1D1F` | Obsidian black/graphite |
| Secondary & Muted text | `--color-muted` | `#6E6E73` | Mid grey |
| Borders & Dividers | `--color-border` | `#D2D2D7` | Apple line grey |
| Metallic Silver | `--color-silver` | `#B7B9BD` | Digital silver accent |
| Active Status | `--color-highlight`| `#28A745` | Calm active/available indicator |
| Status Glow / Halo | `--accent-glow` | `rgba(40, 167, 69, 0.16)` | Soft halo on active badges |

**Studio radius & elevation:**
- `--radius-card: 1.5rem` (24px - 32px) — generous, smooth card rounding
- `--radius-btn: 9999px` — high-precision pill buttons
- `--shadow-card: 0 4px 24px rgba(0,0,0,0.04), 0 1px 3px rgba(0,0,0,0.02)` — subtle, calm elevation
- `--shadow-md: 0 20px 50px rgba(0,0,0,0.08)` — lifted floating elevation

**Studio typography:**
- Font family: **Inter** — `400; 500; 600; 700; 800` — `'Inter', -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif`
- Display titles: Tight letter tracking (`-1.5px` to `-2.5px`)
- Badges & Eyebrows: Tracked uppercase (`2px` to `3px`), 11px–12px, weight 700
- Body: 400–500 weight, 1.5–1.6 line-height

---

### 2b. Commons / Portfolio Theme (Toggled)

A warmer, editorial, commons-style aesthetic. Aged paper background, emerald accent, rounded corners.

| Role | CSS variable | Value | Notes |
|---|---|---|---|
| Page background | `--bg-main` | `#F4F1EA` | Warm aged paper |
| Body text | `--text-main` | `#27231D` | Warm near-black |
| Primary (headings) | `--color-primary` | `#27231D` | Matched to text |
| Accent (actions, links, rings) | `--color-accent` | `#10B981` | Emerald green |
| Utility / secondary accent | `--color-utility` | `#D97757` | Rust-orange |
| Highlight / marker dots | `--color-highlight` | `#D97757` | Same as utility |
| Card surface | `--color-card` | `#FFFFFF` | White |
| Border | `--color-border` | `rgba(39, 35, 29, 0.15)` | Warm translucent |
| Muted text | `--color-muted` | `rgba(39, 35, 29, 0.65)` | Translucent |
| Accent glow / halo | `--accent-glow` | `rgba(16, 185, 129, 0.12)` | Soft emerald fill |

**Commons radius & elevation:**
- `--radius-card: 1rem` — friendly rounded cards
- `--radius-btn: 0.5rem` — soft rounded buttons
- `--shadow-card: 0 10px 15px -3px rgba(0,0,0,0.05), 0 4px 6px -2px rgba(0,0,0,0.025)` — lifted card shadow

**Commons typography:**
- Heading font: **Lora** — `400; 600` — `'Lora', serif` — italic variant `1,400`
- Body font: **Work Sans** — `400; 500; 600` — `'Work Sans', sans-serif`

---

### 2c. Typography system

| Font | Role | Weights | Theme |
|---|---|---|---|
| **IBM Plex Sans** | Heading + Body | 400 500 600 700 | Civic (default) |
| **Lora** | Heading | 400 600, italic 400 | Commons (toggle) |
| **Work Sans** | Body | 400 500 600 | Commons (toggle) |

**Google Fonts load string (load all three for dual-theme support):**
```html
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600;700&family=Lora:ital,wght@0,400;0,600;1,400&family=Work+Sans:wght@400;500;600&display=swap" rel="stylesheet">
```

For sites that only use the Civic theme and never toggle, load IBM Plex Sans only:
```html
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600;700;800;900&display=swap" rel="stylesheet">
```

---

### 2d. CSS token starter — full dual-theme block

```css
/* Civic — Default */
:root {
    --bg-main:         #F4F1E8;
    --text-main:       #17211F;
    --color-primary:   #102A2C;
    --color-accent:    #0A7C75;
    --color-utility:   #326B8C;
    --color-highlight: #E09F3E;
    --color-card:      #FFFFFF;
    --color-border:    #D8D5CC;
    --color-muted:     rgba(23, 33, 31, 0.65);
    --accent-glow:     rgba(10, 124, 117, 0.12);

    --font-heading: 'IBM Plex Sans', sans-serif;
    --font-body:    'IBM Plex Sans', sans-serif;

    --radius-card: 0.25rem;
    --radius-btn:  0.125rem;
    --shadow-card: 0 1px 2px rgba(0, 0, 0, 0.05);

    --ease-out: cubic-bezier(0.16, 1, 0.3, 1);
    --t-fast:   0.18s var(--ease-out);
    --t-norm:   0.32s var(--ease-out);
    --t-theme:  0.40s cubic-bezier(0.4, 0, 0.2, 1);
}

/* Commons / Portfolio — Toggled by .theme-commons on <html> */
:root.theme-commons {
    --bg-main:         #F4F1EA;
    --text-main:       #27231D;
    --color-primary:   #27231D;
    --color-accent:    #10B981;
    --color-utility:   #D97757;
    --color-highlight: #D97757;
    --color-card:      #FFFFFF;
    --color-border:    rgba(39, 35, 29, 0.15);
    --color-muted:     rgba(39, 35, 29, 0.65);
    --accent-glow:     rgba(16, 185, 129, 0.12);

    --font-heading: 'Lora', serif;
    --font-body:    'Work Sans', sans-serif;

    --radius-card: 1rem;
    --radius-btn:  0.5rem;
    --shadow-card: 0 10px 15px -3px rgba(0,0,0,0.05),
                   0 4px 6px -2px rgba(0,0,0,0.025);
}
```

---

### 2e. Theme-switching logic

The toggle adds/removes `.theme-commons` on `<html>`. Preference is persisted in `localStorage` under a per-site key.

**Canonical JS pattern:**
```js
(function () {
    var html = document.documentElement;
    var STORAGE_KEY = 'gs-SITENAME-theme'; // e.g. gs-profile-theme, gs-free-theme

    var saved = localStorage.getItem(STORAGE_KEY) || 'civic';
    if (saved === 'commons') html.classList.add('theme-commons');

    document.getElementById('theme-toggle-btn').addEventListener('click', function () {
        var isCommons = html.classList.toggle('theme-commons');
        localStorage.setItem(STORAGE_KEY, isCommons ? 'commons' : 'civic');
    });
})();
```

**Label convention:**
- Default label: **CIVIC**
- Alternate label: **PORTFOLIO** (on `profile`) or **COMMONS** (on `free`)

---

### 2f. Visual design rules

- White card surfaces on a warm off-white page background — never cold grey.
- Civic: structured, print-like, minimal rounding. Commons: editorial, friendly, generous rounding.
- Transition all theme-sensitive properties with `var(--t-theme)` for smooth switching.
- Use `var(--color-accent)` for all interactive elements: focus rings, hover states, active indicators.
- Use `var(--color-highlight)` or `var(--color-utility)` for decorative dots and secondary markers only.
- Accent glow (`var(--accent-glow)`) for soft fills: portrait rings, active tab backgrounds, icon backgrounds.
- All shadows should be very subtle — elevation should be legible, not decorative.
- Respect `prefers-reduced-motion` — disable transitions in that media query.
- Accessible focus: `outline: 2.5px solid var(--color-accent); outline-offset: 3px;` for `:focus-visible`.
- Use uppercase, tightly letter-spaced labels for eyebrows and nav — never for body copy.
- Icons: stroke-based SVG, `currentColor`, never filled decorative icons unless product-specific.

---

## 3. Legacy / Historical Token Reference

The following tokens were used prior to the Civic/Commons system. They remain documented here for reference and backward-compatibility understanding only. **Do not use them in new work.**

| Role | Token | Value |
|---|---|---:|
| Primary dark | `--gs-navy` | `#09223c` |
| Deep dark | `--gs-navy-dark` | `#061b31` |
| Primary accent | `--gs-teal` | `#078b85` |
| Soft accent | `--gs-teal-light` | `#dff1ef` |
| Secondary accent | `--gs-gold` | `#d4a62a` |
| Main text | `--gs-text` | `#53677d` |
| Muted text | `--gs-muted` | `#808e9c` |
| Border | `--gs-line` | `#d4dfe3` |
| Page surface | `--gs-page` | `#edf5f6` |
| White surface | `--gs-white` | `#ffffff` |
| Typography | Inter | Replaced by IBM Plex Sans (Civic) / Lora + Work Sans (Commons) |

---

## 4. Personal Profile Treatment

These elements belong to the protected `godsway-sackey` personal profile website. They are reference material, not default product requirements.

### Personal identity

- Wordmark treatment: the text **Godsway Sackey** paired with the descriptor **Digital Health Researcher · Health Systems Specialist**.
- Page-title pattern: `Section | Godsway Sackey — Descriptor`.
- Profile navigation: Direct one-page profile with available pages (Home, Privacy Policy, Terms of Service).
- Personal research descriptors: Digital Health, Health Systems, Health Informatics, Research, Evaluation, Implementation, Evidence, and Digital Public Health.

### Personal imagery and icons

- The personal portrait is a core identity element in the profile navigation and hero treatment.
- The profile favicon and app icon use portrait-derived images (`gee.png` and `profile.png`).
- Academic and institutional logos represent the profile's specific affiliations, including University of Ghana, University of Potsdam, and Hasso Plattner Institut.
- Research and academic imagery depicts clinical, health-systems, data, monitoring, research, and institutional contexts.

### Profile-specific interface treatment

- A portrait in a circular accent-colour ring.
- Profile-card layout with a large rounded white surface.
- Tabbed professional-profile navigation on desktop and a dedicated mobile drawer.
- Two-column visual/content composition for profile sections — no-scroll desktop layout.
- Academic/research section hierarchy and profile-specific footer content.

### Do not automatically propagate

The following are **not** default requirements for free applications, commercial products, or future business materials:

- personal portrait use;
- portrait-based favicon or app icon;
- academic institution logos;
- academic-profile navigation labels or structure;
- personal professional descriptors;
- profile-specific research imagery;
- the full profile-card composition.

---

## 5. Domain conventions

- **Confirmed personal domain:** `godsway-sackey.org`.
- **Confirmed commercial Products domain:** `products.godsway-sackey.org`.
- **Confirmed Free Applications domain:** `free.godsway-sackey.org`.
- **Confirmed learning domain:** `learn.godsway-sackey.org`.
- **WWW policy:** `www.godsway-sackey.org` permanently redirects to `https://godsway-sackey.org`.
- **Reserved, not yet public:** `api.godsway-sackey.org`, `portal.godsway-sackey.org`, and `workspace.godsway-sackey.org`.
- **TBD:** email-address conventions. Cloudflare project names remain implementation details and are not inferred from public domains.

---

## 6. Product-brand relationship

- Commercial products may have their own names, customer-facing identities, and domain-specific workflows.
- Use the portfolio foundation selectively in marketing, ownership presentation, shared documentation, or a product's default theme where it fits.
- Customer-deployed products may require customer branding and must not be forced into a Godsway Sackey visual identity.
- Do not centralise runtime styling, product assets, or application code merely to create superficial visual uniformity.
- Do not imply that every portfolio product is complete, public, production-ready, or interchangeable.

---

## 7. Governance

### Confirmed

- **The Civic / Commons dual-theme is the confirmed active design system for all static websites and public-facing surfaces in this portfolio.**
- IBM Plex Sans (Civic), Lora + Work Sans (Commons) are the confirmed font stack.
- Warm off-white backgrounds, deep teal/emerald accents, warm borders — not cold blue-grey or stark white.
- Individual products may retain their own identity while belonging to the Godsway Sackey portfolio.
- The personal profile website (`godsway-sackey.org`) is protected and must not be changed through application of this guide.
- Theme toggle persists via `localStorage`; each site uses its own key prefixed `gs-`.

### TBD — owner approval required

- Formal logo/wordmark files and logo-clear-space rules.
- Brand architecture and how the Godsway Sackey name appears beside product names.
- Final marketing domain and redirect policy.
- Approved voice, copy terminology, and legal/commercial descriptors.
- Accessibility targets and contrast ratios (WCAG AA as minimum).
- Full spacing, grid, and elevation scale.
- Shared asset-library location and product adoption process.
- Rules for customer branding in purchased or deployed products.

---

## 8. Application rule

Use this document as a reference before proposing branding work. Make product-level changes only when a separate scoped request explicitly approves them. Preserve existing product behaviour, public URLs, persistence identifiers, and customer-specific identity unless the task includes a migration plan.
