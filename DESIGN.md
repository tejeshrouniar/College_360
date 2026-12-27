# DESIGN.md — College 360 Design System (Burgundy Theme)

This design system preserves the clean, calm, accessible, **card-first Material 3 UI** from `Krishi Queue` (`lib/core/theme/app_theme.dart` and `lib/features/home/presentation/home_screen.dart`), while evolving the brand identity to **College 360** in a refined **Burgundy & Warm Ivory** palette.

---

## 1. Design Principles

1. **Academic Clarity First:** High contrast, generous whitespace, calm surfaces — inspired by the best modern campus apps (*myday*, *Ellucian Experience*, *Canvas*).
2. **Reuse Proven Structure:** Keep Krishi Queue's rounded cards (`16–22px`), bottom `NavigationBar`, hero banner card, large touch targets (`≥ 48px`), and `maxWidth: 880` responsive layout so the app feels great on both phones and web/desktop.
3. **Accessible by Default:** WCAG AA contrast (`≥ 4.5:1` for body text), respects system font scaling, supports the existing `largeText` toggle, and stays readable on `320px` narrow screens.
4. **Module-Driven Flexibility:** Every module card has a consistent icon badge, title, 1-line subtitle, optional status pill (e.g., `Due`, `72%`, `New`), and chevron.

---

## 2. Color Palette — Burgundy & Warm Ivory

### Core Brand Tokens (Light Mode)

| Token | Hex | Usage | Replaced Legacy Token |
| --- | --- | --- | --- |
| `burgundyPrimary` | `#6D1A36` | Primary buttons, active icons, key accents, focused borders | `primaryGreen` (`#286544`) |
| `burgundyDark` | `#461022` | Hero banner card background, Digital ID header, deep emphasis | `darkGreen` (`#163D2C`) |
| `burgundySoft` | `#F5E8EC` | Active nav indicator, notice tinted cards, icon pill backgrounds | `paleGreen` (`#EAF1E9`) |
| `accentGold` | `#B8862D` | Secondary accent, warnings, streak/achievement highlights | `accentOrange` (`#B96521`) |
| `lightGold` | `#FDF5E6` | Info/warning banners (e.g., fee due soon, low attendance warning) | `lightOrange` (`#FFF1DF`) |
| `background` | `#FBF8F6` | Warm off-white scaffold background (reduces glare vs pure white) | `#F6F6F0` |
| `surfaceCard` | `#FFFFFF` | Cards, inputs, bottom navigation bar | `Colors.white` |
| `borderSubtle` | `#E6DCD9` | Card outlines (`1px`), dividers | `#E0E5DB` |
| `borderInput` | `#C7B6BA` | Default text field outlines | `#B8C4B8` |
| `textPrimary` | `#1F171A` | Headings, primary body text (warm near-black) | `#1B1D1A` |
| `textSecondary` | `#625458` | Subtitles, metadata, captions | `#56635A` |

### Semantic Status Tokens

| Status | Foreground | Background | Example Usage |
| --- | --- | --- | --- |
| **Success / Safe** | `#1F6E43` | `#E7F4EC` | Attendance `≥ 75%`, Fee Paid, Submitted |
| **Warning / Attention** | `#9A6300` | `#FDF3DC` | Attendance `65–74%`, Due in 3 days |
| **Error / Critical** | `#A4161A` | `#FCE8E8` | Attendance `< 65%`, Overdue Fee, Failed Login |
| **Info / Neutral** | `#6D1A36` | `#F5E8EC` | General Campus Notice, Timetable Room Change |

### Planned Dark Mode Tokens (Phase 3+)
- `darkBackground`: `#161012`
- `darkSurface`: `#22181B`
- `darkPrimary`: `#D46A8A` (lifted burgundy for legible contrast on dark surfaces)
- `darkBorder`: `#3A292F`

---

## 3. Typography

Reuse Material 3 `TextTheme` hierarchy with slightly tighter display headings:

| Style | Size | Weight | Line Height | Usage |
| --- | --- | --- | --- | --- |
| Hero / Display | `28–32sp` | `w800` | `1.22` | App title on login, hero greeting card |
| `titleLarge` | `21sp` | `w700` | `1.35` | Section headers ("Today's Classes", "Your Modules") |
| `titleMedium` | `16sp` | `w700` | `1.4` | Card titles, module names |
| `bodyLarge` | `16sp` | `w400` | `1.5` | Primary reading content |
| `bodyMedium` | `14sp` | `w400` | `1.5` | Card subtitles, metadata |
| `bodySmall` | `12sp` | `w400` | `1.45` | Timestamps, pill labels, captions |
| `labelLarge` | `15sp` | `w600` | `1.3` | Buttons & navigation actions |

> Use `tabularFigures` (when rendering attendance percentages, GPA, or fee amounts) so numbers align cleanly in lists and metric cards.

---

## 4. Layout & Component Patterns

### 4.1 Spacing & Radii
- Base grid: `4px` (`8`, `12`, `16`, `20`, `24`, `32`).
- Screen horizontal padding: `20px` (phones), centered with `maxWidth: 880` (tablets/web).
- Card radius: `16px` (`22px` for Hero Banner & Digital ID card).
- Button radius: `16px` (`FilledButton`, `minHeight: 52`), `12px` (`OutlinedButton`, `minHeight: 48`).
- Input radius: `16px`, filled white with `1.5px` `burgundyPrimary` focus ring.

### 4.2 Hero Summary Card (Reused from `_visitCard`)
- Solid `burgundyDark` (`#461022`) container, `22px` radius, `22px` padding.
- Top micro-status row in soft rose-ivory (`#F2D8DF`): e.g., *"Semester 5 · 3 classes today"*.
- Crisp white headline (e.g., next class name + time + room, or greeting).
- Primary CTA button in warm cream (`#FBF2E6`) with `burgundyDark` text for high contrast and standout hierarchy.

### 4.3 Module Card (Reused from `_actionCard`)
Used everywhere for both **built-in** and **admin-added dynamic modules**:
- White `Card` with `1px` `borderSubtle` outline, `elevation: 0`.
- Leading `44×44` rounded container (`12px` radius, `burgundySoft` background) with module `IconData`.
- Expanded title (`titleMedium`) + 1–2 line subtitle (`bodyMedium`).
- Optional trailing status badge (e.g. `₹12,500 due`, `82%`).
- Trailing chevron (`Icons.chevron_right`).

### 4.4 Metric Tile Grid (Reused from Admin `_Metric`)
- 2-column grid on phones, 4-column grid on desktop/web (`≥ 720px`).
- Shows key at-a-glance stats:
  - **Student:** Overall Attendance %, CGPA, Pending Fees, Open Tasks.
  - **Faculty:** Today's Classes, Attendance Pending, Active Assignments, Student Tickets.
  - **Admin:** Total Students, Active Modules, Fee Collected, Open Issues.

### 4.5 Bottom Navigation Bar (Reused from `HomeScreen`)
Keep max 4–5 destinations per role to avoid clutter:
- **Student:** `Home` · `Timetable` · `Modules` · `Notices` · *(optional `Ask`)*
- **Faculty:** `Home` · `Schedule` · `Attendance` · `More`
- **Admin:** `Overview` · `Modules` · `Users` · `Settings`

### 4.6 Admin Module Builder UI
- List of all registered modules with drag-to-reorder handle, category chip (`Built-in` / `Link` / `Custom`), role chips (`Student`, `Faculty`, `Admin`), and instant **Enable/Disable** switch.
- Floating Action Button: **"+ Add Module"** → opens a clean modal/screen with:
  1. Module Key (slug, auto-generated from title)
  2. Display Title & Subtitle
  3. Icon Picker (Material Icons subset)
  4. Accent Tint Picker (Burgundy / Gold / Slate / Forest / Navy)
  5. Module Type (`Built-in`, `External Link`, `Custom Info / Form`)
  6. Allowed Roles (multi-select chips, including custom roles)
  7. Order & Enabled toggle

---

## 5. `AppTheme` Target Snippet (Reference for Phase 1)

```dart
class AppTheme {
  static const Color burgundyPrimary = Color(0xFF6D1A36);
  static const Color burgundyDark = Color(0xFF461022);
  static const Color burgundySoft = Color(0xFFF5E8EC);
  static const Color accentGold = Color(0xFFB8862D);
  static const Color lightGold = Color(0xFFFDF5E6);
  static const Color background = Color(0xFFFBF8F6);
  static const Color card = Colors.white;
  static const Color borderSubtle = Color(0xFFE6DCD9);
  static const Color borderInput = Color(0xFFC7B6BA);
  static const Color textPrimary = Color(0xFF1F171A);
  static const Color textSecondary = Color(0xFF625458);
}
```
