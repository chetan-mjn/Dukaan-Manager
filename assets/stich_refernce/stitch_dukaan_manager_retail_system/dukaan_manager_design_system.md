---
name: "Dukaan Manager"
description: "Calm, dependable Android-first Material 3 retail management and billing design system for small shops in India."
---

## Overview

Dukaan Manager is an Android-first retail management and billing workspace built for small shop owners and counter staff in India. The visual direction is **Minimalist Material 3**: calm, warm off-white surfaces, restrained deep-green primary actions, strong numerical hierarchy, and zero decorative clutter.

Every layout decision prioritizes daily data-entry speed, financial trustworthiness, and legibility across 360–430 dp phones and 768+ dp tablets. Statuses (active, low stock, paid, voided, and implementation state such as "Existing Flutter" vs "API-Backed / To Wire") always pair color with an explicit label or icon—never color alone.

## Colors

The palette pairs warm paper-like neutrals (`#F7F7F0` canvas and `#FFFEFA` surface) with a grounded deep green (`#214F3E`) for primary actions and a soft sage tint (`#E5EDE2`) for selected navigation and positive context. Borders stay quiet (`#E6E5DC`) while errors (`#9A3D32`) remain unmistakable without harsh neon saturation.

- **Primary (`#214F3E`):** Primary buttons, active navigation indicators, and key financial totals.
- **Primary Container / Sage (`#E5EDE2`):** Selected nav pills, active filter chips, and positive/paid status badges.
- **Canvas (`#F7F7F0`) & Surface (`#FFFEFA`):** Warm, low-glare reading surfaces suited for all-day shop counter use.
- **Error (`#9A3D32`):** Validation errors, voided badges, and destructive confirmations.

```yaml
colors:
  primary: "#214F3E"
  on-primary: "#FFFFFF"
  primary-container: "#E5EDE2"
  on-primary-container: "#214F3E"
  secondary: "#50625A"
  on-secondary: "#FFFFFF"
  secondary-container: "#ECECE3"
  on-secondary-container: "#26352E"
  background: "#F7F7F0"
  on-background: "#26352E"
  surface: "#FFFEFA"
  on-surface: "#26352E"
  surface-container-low: "#F3F3EB"
  surface-container: "#ECECE3"
  surface-container-high: "#E6E5DC"
  on-surface-variant: "#555E56"
  muted: "#737C74"
  outline: "#737C74"
  outline-variant: "#E6E5DC"
  error: "#9A3D32"
  on-error: "#FFFFFF"
  error-container: "#FADCD8"
  on-error-container: "#691E16"
  warning: "#7A4B00"
  on-warning: "#FFFFFF"
  warning-container: "#F7EBD2"
  on-warning-container: "#523200"
```

## Typography

**Red Hat Display** provides crisp, geometric structure for screen titles and key financial figures. **Commissioner** handles all operational lists, form labels, and body copy with high legibility at small sizes. **Spline Sans Mono** is reserved for bill numbers, GSTINs, product codes, barcodes, and tabular quantities (supporting up to 3 decimal places for stock and 2 decimal places for currency).

All currency, quantities, percentages, and timestamps use `tabular-nums` so columns align cleanly.

```yaml
typography:
  display-md:
    fontFamily: "Red Hat Display"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.3px
  headline-lg:
    fontFamily: "Red Hat Display"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 30px
    letterSpacing: -0.2px
  headline-md:
    fontFamily: "Red Hat Display"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.1px
  title-lg:
    fontFamily: "Commissioner"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Commissioner"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0.1px
  body-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.2px
  label-lg:
    fontFamily: "Commissioner"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.3px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Spline Sans Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Dukaan Manager uses a **4 dp base grid** with an **8 / 12 / 16 / 24 / 32 dp** spacing rhythm.

- **Phone (360–430 dp):** Single-column layout with 16 dp horizontal page margins, 12 dp card/row gaps, a compact top app bar, and a 4-item bottom navigation bar (**Home**, **Sales**, **Inventory**, **More**). All interactive touch targets are at least 48×48 dp. Primary actions sit in a reachable bottom bar or sticky action footer when keyboards are open.
- **Tablet (768+ dp):** A labelled 88 dp vertical Navigation Rail on the left (**Home**, **Sales**, **Purchases**, **Inventory**, **Accounts**, **Reports**, **More**) paired with a bounded content area (max 960 dp for forms, 1120 dp for ledgers/tables) and 24 dp gutters. Form fields never stretch across the full tablet width.

```yaml
spacing:
  xs: 4px
  sm: 8px
  md: 12px
  lg: 16px
  xl: 24px
  2xl: 32px
  3xl: 48px
```

## Elevation & Depth

Hierarchy relies on **tonal surface steps and 1 px hairline borders (`#E6E5DC`)** rather than drop shadows. Cards sit on `#FFFEFA` against the `#F7F7F0` canvas with a 1 px `outline-variant` border. Sticky headers, bottom navigation bars, and navigation rails use solid surface fills separated by a 1 px border—never `backdrop-blur` or heavy shadows.

## Shapes

Corners are calm and utilitarian, following Material 3 medium-small radii so lists, inputs, and action buttons feel crisp without looking playful.

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Transitions are crisp and immediate so rapid billing entry is never slowed down. Nothing loops or animates purely for decoration.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Practical, direct, and dependable. Speak in plain retail terms ("Balance due", "Stock adjustment", "Bill number") with zero marketing fluff.
- **Capitalisation:** Sentence case for all headings, buttons, field labels, and menu items.
- **Terminology:** Use "Customer" and "Supplier" (never "Client" or "Vendor"), "Voided" or "Cancelled" consistently per backend state, "Amount received" for sales, and "Amount paid" for purchases. Label report collections strictly as "Received payments".
- **Numbers & Currency:** Format Indian Rupees with `₹` and Indian grouping (`₹1,24,500.00`), prices to 2 decimals, and stock quantities up to 3 decimals (`12.500 kg`, `-2.000 pcs`).
- **Action Labels:** Use clear verb phrases ("Record payment", "Save sale", "Void bill", "Adjust stock").
- **Do's and Don'ts:**
  - Do NOT use gradients, illustrations, mock charts, or decorative KPI hero cards.
  - Do NOT show "Forgot password", payment reversal/edit/delete, product image upload, native barcode scanner, or shop switcher controls.
  - Do NOT use color alone for status; always include a text label or icon.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Table** → `@components/table.html` — `table-standard`, `table-interactive`, `table-selectable`
