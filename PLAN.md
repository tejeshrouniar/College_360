# PLAN.md — Research & Phased Migration Roadmap (Krishi Queue → College 360)

---

## 1. Competitive Research Summary (Top College Apps)

We reviewed leading university super-apps and student companion apps to ensure **College 360** includes what students actually use daily — without bloated legacy portals:

| App / Platform | Strengths to Adopt in College 360 | Gap College 360 Fills |
| --- | --- | --- |
| **Ellucian Experience** | Unified single-pane dashboard connecting academics, grades, fees, and advisor alerts. | Heavy enterprise licensing; not easily extensible by a small college team. |
| **myday (Ready Education)** | Consumer-grade mobile UX, >90% adoption via "one-stop-shop" daily schedule + SSO + alerts. | Closed platform; admins cannot freely compose custom Flutter/schema modules. |
| **CampusGroups** | Clubs, events, QR-code attendance check-in, segmented communities & push feeds. | Focused on campus life rather than integrated academic + fee + attendance tracking. |
| **Modern Student Companion Apps** | **Smart Timetable** (rotating weeks, room/faculty info), **Attendance & "Bunk" Calculator** (75% rule warnings), **Assignment trackers**, and **Fee ledgers**. | Often disconnected from official college records and faculty tools. |

### Top Features Ranked by Student Impact
1. **Today's Timetable** (with room number, faculty name, and next-class hero card)
2. **Attendance Tracker + "Bunk" Calculator** (current %, safe skips left, or classes needed to reach 75%)
3. **Fee Dues & Digital Receipts** (tuition/hostel/exam breakdown, due date alerts)
4. **Notices & Announcements** (targeted by semester/department with push alerts & offline caching)
5. **Assignments & Study Notes** (deadlines, PDFs via Supabase Storage)
6. **Digital Student ID & QR** (reuses existing `qr_flutter` dependency — works offline!)
7. **Exams, Hall Tickets & GPA/CGPA**
8. **Support Tickets / Grievance Notebook** (reuses existing `issues/` offline notebook!)
9. **In-App Admin Module Manager** (toggle, add link/custom modules, reorder, assign roles live)

---

## 2. Krishi Queue → College 360 Reuse Matrix

| Existing File / Feature | Action | Becomes in College 360 |
| --- | --- | --- |
| `lib/core/theme/app_theme.dart` | **Re-theme** | Burgundy Material 3 `AppTheme` |
| `lib/core/settings/app_preferences.dart` | **Reuse** | App settings (language, low-data, large text) |
| `lib/core/storage/content_cache.dart` | **Reuse** | Offline cache for timetable, notices & module config |
| `lib/features/auth/` | **Reuse UX + Swap Backend** | Supabase Auth (Email/OTP/Google) + `roles` table |
| `lib/features/home/` | **Refactor** | Dynamic card-first dashboard driven by `ModuleRegistry` |
| `lib/features/admin/` | **Expand** | Admin Monitor + **In-App Module Builder** + Role Manager |
| `lib/features/staff/` + `lib/features/driver/` | **Merge & Repurpose** | **Faculty Portal** (schedule, mark attendance, notices) |
| `lib/features/issues/` | **Repurpose** | **Campus Support / Grievance Tracker** |
| `lib/features/visit/` | **Repurpose** | **Exam & Semester Prep Planner** |
| `lib/features/payment/` | **Repurpose** | **Fee Dues & Receipts** |
| `lib/features/news/` | **Repurpose** | **College Notices & Circulars** |
| `lib/features/ai_chat/` | **Repurpose** | **Campus Assistant / FAQ** |
| `lib/features/help/` | **Repurpose** | **Campus Directory & Settings** |
| `qr_flutter` (`TokenScreen`) | **Repurpose** | **Digital Student ID & QR Attendance** |
| `lib/features/market/` & `procurement/` | **Archive / Remove** | Agriculture-specific (not needed in College 360) |

---

## 3. Phased Implementation Roadmap

### Phase 0 — Documentation & Environment *(Done)*
- [x] Audit existing Krishi Queue codebase
- [x] Research top college companion & campus super-apps
- [x] Create `README.md`, `AGENTS.md`, `DESIGN.md`, `ARCHITECTURE.md`, and `PLAN.md`
- [ ] Finish Flutter SDK initialization & confirm `flutter analyze` / `flutter test` pass

### Phase 1 — Rebrand, Burgundy Theme & Supabase Foundation
- [ ] Add `supabase_flutter` (and keep `qr_flutter`, `shared_preferences`, `url_launcher`, `http`).
- [ ] Update `pubspec.yaml` name/description (`college_360`) and app titles (`College 360`).
- [ ] Update `lib/core/theme/app_theme.dart` to the **Burgundy & Warm Ivory** palette from [DESIGN.md](DESIGN.md).
- [ ] Create Supabase project & run SQL migrations from [ARCHITECTURE.md](ARCHITECTURE.md) (`roles`, `profiles`, `user_roles`, `app_modules`, `module_role_access`, `audit_logs`).
- [ ] Add `lib/core/config/supabase_config.dart` reading `--dart-define=SUPABASE_URL` & `--dart-define=SUPABASE_ANON_KEY`.
- [ ] Swap `AuthService` to Supabase Auth (preserving OTP/Google UX, fail-closed role checks, and offline/guest mode).

### Phase 2 — Dynamic Module Engine & Admin Module Manager
- [ ] Implement `ModuleDefinition`, `ModuleRepository` (Supabase + offline cache), and `ModuleRegistry`.
- [ ] Build `DynamicContentScreen` for admin-created `custom_card` modules and safe launcher for `link` modules.
- [ ] Build **Admin → Module Manager**:
  - View all modules with live Enable/Disable switches
  - Drag-to-reorder `sort_order`
  - **Add Module** form (Title, Subtitle, Icon Picker, Type: `native` / `link` / `custom_card`, Role access chips)
  - Edit & Delete non-system modules (with confirmation + `audit_logs` entry)
- [ ] Add **Admin → Role Manager** so Admin can create custom roles (e.g., `hod`, `librarian`, `accountant`) and assign them to users & modules.

### Phase 3 — Student Core Modules
- [ ] **Timetable** (daily/weekly, rotating Week A/B, room & faculty info, offline cached)
- [ ] **Attendance Tracker + Bunk Calculator** (unit-tested math for safe skips & recovery classes)
- [ ] **Fees & Receipts** (tuition/hostel/exam breakdown, due date warnings, Supabase Storage receipts)
- [ ] **Notices & Circulars** (reuses `news/` pattern with pinned notices & dates)
- [ ] **Digital Student ID & QR** (reuses `qr_flutter`, works offline)
- [ ] **Support Tickets** (evolved from `issues/`) & **Exam Prep Planner** (evolved from `visit/`)

### Phase 4 — Faculty Portal
- [ ] Faculty schedule view & class overview
- [ ] One-tap attendance marking + optional QR session attendance
- [ ] Publish targeted notices & assignments (with file upload to Supabase Storage)
- [ ] Respond to assigned student support tickets

### Phase 5 — Polish, Advanced Modules & Production Readiness
- [ ] Dark mode (Burgundy dark tokens in [DESIGN.md](DESIGN.md))
- [ ] Assignments submission flow, Exam Hall Tickets & GPA/CGPA calculator
- [ ] Supabase Edge Functions for payment gateway webhooks (Razorpay/Stripe), automated fee reminders, and Campus AI Assistant
- [ ] Comprehensive widget & integration tests + security review of all RLS policies
- [ ] Production signing keys for Android/iOS and web deployment

---

## 4. Confirmed Decisions (Ready for Phase 1)

1. **Supabase Project:** Ready — user already has an active Supabase project (URL + anon key will be passed via `--dart-define`).
2. **Sign-in Methods:** **Google Sign-In** + **Email Sign-In** (standard Supabase Auth; Phone OTP dropped since Supabase does not include built-in free phone OTP).
3. **Language Support:** **English-only default** for v1; language/display preferences stay available inside Settings.
4. **Backup:** No separate backup branch needed — this repository is evolving directly into **College 360** (renamed `college_360` for GitHub).
