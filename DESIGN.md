# DESIGN.md — College 360 Design System (ITM Crimson Maroon Theme)

This design system defines the clean, calm, accessible, **square-angled flat-with-hairlines Material 3 UI** for **College 360**, matched to the **ITM College crimson/maroon** logo palette in both **Light** and **Dark** modes.

---

## 1. Design Principles

1. **Academic Clarity First:** High contrast, calm surfaces, crisp `1px` hairline borders, zero heavy shadows or noisy gradients.
2. **Architectural Square Geometry:** Restrained corner radii (`8px` cards, `6px` buttons/inputs/chips/icon boxes, `4px` status pills, `12px` bottom sheets) for a sharper institutional feel.
3. **Accessible by Default:** WCAG AA contrast (`≥ 4.5:1`), `≥ 48px` touch targets, `largeText` toggle support, `tabularFigures` + `slashedZero` on numbers, reduced-motion respect (`AppMotion.durationOf()`), and tested down to **320px** narrow screens.
4. **Role-Clean Dashboards:** Students, Faculty, and Admin each see only their relevant tools (no clutter or cross-role leakage).

---

## 2. Color Palette — ITM Crimson Maroon

### Light Mode Tokens

| Token | Hex | Usage |
| --- | --- | --- |
| `burgundyPrimary` | `#620B23` | Primary buttons, active icons, focused borders, accents |
| `burgundyDark` | `#3E0515` | Deep emphasis, SnackBar background, hero accents |
| `burgundySoft` | `#F6E8EC` | Active nav indicator, info pills, soft tint surfaces |
| `accentGold` | `#A87822` | Secondary accent & warning highlights |
| `lightGold` | `#FCF3E1` | Warning banner backgrounds |
| `background` | `#F7F4F4` | Warm off-white scaffold background |
| `card` | `#FFFFFF` | Cards, inputs, bottom navigation bar |
| `borderSubtle` | `#E3DADA` | Card outlines (`1px`), dividers |
| `borderInput` | `#CBBDBE` | Default text field outlines |
| `textPrimary` | `#1A1214` | Headings, primary body text |
| `textSecondary` | `#604F54` | Subtitles, metadata, captions |

### Dark Mode Tokens (Crimson-Tinted)

| Token | Hex | Usage |
| --- | --- | --- |
| `darkBackground` | `#14090C` | Deep crimson-tinted scaffold |
| `darkSurface` | `#1F1014` | Cards, inputs, navigation bar |
| `darkPrimary` | `#D85A74` | Lifted college crimson for strong contrast |
| `darkPrimaryContainer` | `#4A1021` | Active nav indicator, tinted badges |
| `darkBorder` | `#3C2028` | Card outlines & dividers |
| `darkBorderInput` | `#56303B` | Input outlines |
| `darkTextPrimary` | `#F5ECEE` | Primary readable text |
| `darkTextSecondary` | `#BFA5AC` | Subtitles & metadata |

### Semantic Status Tokens

| Status | Light FG / BG | Dark FG / BG | Usage |
| --- | --- | --- | --- |
| **Success** | `#1A6B3F` / `#EAF5EF` | `#6AD098` / `#172B21` | Present, Cleared, Paid, Verified |
| **Warning** | `#8F5D00` / `#FCF3E1` | `#EBB85A` / `#2E2414` | Pending, Due, Late, On Hold |
| **Error** | `#A61B22` / `#FCECEC` | `#F28B90` / `#33191B` | Absent, Rejected, Overdue |
| **Info** | `#620B23` / `#F6E8EC` | `#E26D86` / `#3B131F` | General campus notices & tags |

---

## 3. Shape & Spacing Scale

- **Base spacing grid:** `4px` (`4`, `8`, `12`, `16`, `24`, `32`).
- **Max content width:** `880px` centered on tablets/web.
- **Corner radii:**
  - Cards, Quick Tiles, Stat Tiles, Hero Card, Login Card: **`8px`**
  - Digital ID Card: **`10px`**
  - Bottom Sheets (top corners): **`12px`**
  - Buttons, Inputs, Chips, Icon Boxes, SnackBars: **`6px`**
  - Status Pills: **`4px`**

---

## 4. Motion & Performance Rules

- **Cached `ThemeData`:** `_lightTheme` and `_darkTheme` are initialized once (`static final`) in `College360App`.
- **Zero-jitter theme switching:** `themeAnimationStyle: AnimationStyle.noAnimation` eliminates multi-frame `ThemeData.lerp` lag when switching Light ↔ Dark.
- **Reduced motion:** Use `AppMotion.durationOf(context, ...)` so system `disableAnimations` is always respected.

---

## 5. Typography & Numbers

- Headings: `w700` with slight negative letter-spacing (`-0.25` to `-0.4`).
- Numbers (attendance %, fees, GPA, IDs, dates): Always use `AppTheme.numericStyle()` (`tabularFigures` + `slashedZero`).
- Buttons: Single-line label (`CollegeOneLineButton`), minimum height `48px`.
