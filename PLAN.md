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
- [x] Research top college companion & campus super-apps (including **iCloudEMS V2** `com.icloudems.v2`)
- [x] Create `README.md`, `AGENTS.md`, `DESIGN.md`, `ARCHITECTURE.md`, and `PLAN.md`
- [x] Initialize Flutter & verify automated test suite

### Phase 1 — Rebrand, Refined Burgundy Theme & Supabase Foundation *(Done)*
- [x] Add `supabase_flutter` (and keep `qr_flutter`, `shared_preferences`, `url_launcher`, `http`).
- [x] Update `pubspec.yaml` name/description (`college_360`) and app titles (`College 360`).
- [x] Update `lib/core/theme/app_theme.dart` to refined flat-with-hairlines **Burgundy & Warm Ivory** (light) + **Burgundy Dark Mode**.
- [x] Supabase project live with `0001_college_360_schema.sql` (29 tables, RLS enabled on all tables, seeded roles/modules/flags).
- [x] Add `lib/core/config/supabase_config.dart` reading `--dart-define=SUPABASE_URL` & `--dart-define=SUPABASE_ANON_KEY`.
- [x] Swap `AuthService` to `SupabaseAuthService` (Email + Google OAuth, server-resolved `user_roles`, generic anti-enumeration errors, offline preview portal switcher for Student / Faculty / Admin).

### Phase 2 — Dynamic Module Engine & Admin Module Manager *(Done)*
- [x] Implement `ModuleDefinition`, `ModuleRepository` (Supabase + offline cache), and `ModuleRegistry`.
- [x] Build `DynamicContentScreen` for admin-created `custom_card` modules and safe launcher for `link` modules.
- [x] Build **Admin → Module Manager** (`module_manager_screen.dart`): live Enable/Disable switches, Add/Edit/Delete non-system modules, dynamic role loading from `public.roles`, audit logging.

### Phase 3 — Student Core & iCloudEMS V2 Parity Modules *(Done — v1)*
- [x] **Timetable** (daily view, room & faculty info, cancelled/week tags, Supabase + fallback)
- [x] **Attendance Tracker** (factual subject % + overall summary, Supabase RPC + fallback)
- [x] **Fees & Receipts** (balance due, invoice status, Supabase + fallback)
- [x] **Notices & Circulars** (pinned notice strip, category chips, detail sheet)
- [x] **Assignments** (status filters, due dates, Supabase + fallback)
- [x] **Exams & GPA** (exam schedule, admit card eligibility, previous results/CGPA)
- [x] **Faculty Feedback** (iCloudEMS-style anonymous course & instructor evaluation)
- [x] **Digital Student/Faculty ID** (realistic institutional ID card layout, offline QR, AY validity)
- [x] **Support Tickets**, **Campus Events (RSVP)**, **Library Loans**, **Campus Directory**

### Phase 4 — Faculty Portal & Settings *(Done — v1)*
- [x] **Mark Attendance (Faculty)** — one-tap class roster + projector QR attendance session code
- [x] **Settings Page** — Theme switcher (`Auto` / `Light` / `Dark`), Larger text, Low-data mode, Supabase profile editor, live backend/feature-flag status, sign-out

### Phase 5 — Next Steps (Production Hardening)
- [ ] Populate live campus courses, enrollments, timetable slots, notices, and fee invoices in Supabase
- [ ] Add live Supabase persistence for Faculty Attendance submission, Event RSVPs, and Faculty Feedback tables
- [ ] Connect real payment gateway webhook (Edge Function) for online fee payments
- [ ] Production signing keys for Android/iOS and web deployment

---

## 4. Confirmed Decisions (Ready for Phase 1)

1. **Supabase Project:** Ready — user already has an active Supabase project (URL + anon key will be passed via `--dart-define`).
2. **Sign-in Methods:** **Google Sign-In** + **Email Sign-In** (standard Supabase Auth; Phone OTP dropped since Supabase does not include built-in free phone OTP).
3. **Language Support:** **English-only default** for v1; language/display preferences stay available inside Settings.
4. **Backup:** No separate backup branch needed — this repository is evolving directly into **College 360** (renamed `college_360` for GitHub).
