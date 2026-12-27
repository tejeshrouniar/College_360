# AGENTS.md — AI & Developer Guide for College 360

This document gives AI coding agents and new human contributors everything needed to work safely and effectively in this repository.

---

## 1. Project Identity & Current State

- **Target Product:** **College 360** — a modular college student/faculty/admin companion app built with **Flutter / Dart** and **Supabase**.
- **Inherited Base:** This repository started from a farmer-assistance Flutter template (now rebranded to `name: college_360` in `pubspec.yaml` and platform metadata).
- **Confirmed Product Decisions:**
  - **Auth:** Supabase **Email Sign-In** + **Google Sign-In** (no Phone OTP).
  - **Language:** **English-only default** for v1 (preferences live inside Settings).
  - **Supabase:** Existing Supabase project already created (pass `SUPABASE_URL` & `SUPABASE_ANON_KEY` via `--dart-define`).
- **Current Phase:** **Phase 0 complete (Docs + GitHub Rebrand).** The Dart code in `lib/` still uses the inherited template screens, green `AppTheme`, and Firebase Auth until Phase 1 migration is executed.
- Always check `git status` and [PLAN.md](PLAN.md) before assuming a Supabase or rebrand change has already happened.

---

## 2. Role Mapping (Never Forget This)

| Legacy (`Krishi Queue`) | Target (`College 360`) | Notes |
| --- | --- | --- |
| `UserRole.farmer` | `student` | Default lowest-privilege role. |
| `UserRole.staff` / `UserRole.driver` | `faculty` | Teaching & department operations. |
| `UserRole.admin` | `admin` | Manages users, roles, and **dynamic modules** in-app. |
| *(none)* | Custom roles (e.g., `hod`, `librarian`, `accountant`) | Defined in Supabase `roles` table, **not** hardcoded enums only. |

**Security Invariant:**
- Users must **never** be able to self-select or escalate their role on the client.
- Unknown roles must be denied access (preserving the fail-closed pattern from `lib/features/auth/domain/auth_validation.dart`).
- Hiding a module in the UI is **not** authorization; enforce all access in **Supabase Row Level Security (RLS)**.

---

## 3. Core Architecture Rules

1. **Feature-First Modules:** Keep each feature isolated under `lib/features/<module_name>/{data,domain,presentation}/` (or `lib/modules/` as we refactor).
2. **Dynamic Module Registry:**
   - Do **not** hardcode every menu item or dashboard card directly in `HomeScreen` when implementing College 360.
   - Drive visible modules from the Supabase `app_modules` + `module_role_access` tables, resolved through a local `ModuleRegistry` (see [ARCHITECTURE.md](ARCHITECTURE.md)).
   - Three module types: `native` (registered Dart widget builder), `link` (external/in-app URL), and `custom_info` / `custom_form` (admin-created JSON-driven screens).
3. **Theme Tokens Only:**
   - Always use `AppTheme` tokens (Burgundy palette in [DESIGN.md](DESIGN.md)). Avoid scattering raw hex colors like `Color(0xFF286544)` in widgets.
4. **Offline-First & Resilience:**
   - Never crash on startup if Supabase/network is unreachable; keep cached timetable, digital ID, and offline help accessible.
   - Serialize local writes (as `AppPreferences` already does) and never silently overwrite corrupted local data.
   - Keep `largeText` and `320px` small-screen responsiveness intact.
5. **Secrets Safety:**
   - Only pass `SUPABASE_URL` and the public `SUPABASE_ANON_KEY` via `--dart-define`.
   - **Never** embed `service_role` keys, payment gateway secrets, or AI provider API keys in Dart code. Use **Supabase Edge Functions** for privileged actions.

---

## 4. Key Files to Know

| Path | What It Does | Reuse Plan |
| --- | --- | --- |
| `lib/main.dart` | App root, `AuthGate`, role switch, route helpers. | Refactor to Supabase `AuthGate` + dynamic module router. |
| `lib/core/theme/app_theme.dart` | Material 3 theme (currently green). | Re-theme to **Burgundy** tokens per [DESIGN.md](DESIGN.md). |
| `lib/core/settings/app_preferences.dart` | Persisted app prefs (`hindi`, `lowData`, `largeText`). | Keep & generalize (language/theme/text scale/offline mode). |
| `lib/core/storage/content_cache.dart` | Local JSON cache helper. | Reuse for timetable, notices, and module config caching. |
| `lib/features/auth/` | `UserRole`, validation, `AuthService`, `LoginScreen`. | Keep UX & validation; swap Firebase backend to Supabase Auth. |
| `lib/features/home/presentation/home_screen.dart` | Card-first home dashboard with bottom `NavigationBar`. | Reuse layout structure; populate cards from `ModuleRegistry`. |
| `lib/features/admin/presentation/admin_dashboard_screen.dart` | Admin metric cards & status view. | Expand into Admin Console + **Module Manager**. |
| `lib/features/driver/` & `lib/features/staff/` | Operational dashboards. | Merge/repurpose into **Faculty Dashboard**. |
| `lib/features/issues/` | Offline follow-up notebook with checklists & history. | Repurpose into **Campus Support / Grievance Tracker**. |
| `lib/features/visit/` | Offline visit planner & checklists. | Repurpose into **Semester / Exam Prep Planner**. |
| `lib/features/payment/` | Payment domain & screens. | Repurpose into **Fees & Receipts**. |
| `lib/features/news/` | Cached feed with dates & low-data images. | Repurpose into **College Notices & Announcements**. |
| `lib/features/ai_chat/` | Offline helper + optional online AI gateway. | Repurpose into **Campus Assistant**. |
| `lib/features/help/` | Searchable offline help & settings. | Repurpose into **Campus Directory & Settings**. |

---

## 5. Development & Verification Commands

```sh
# Install dependencies
flutter pub get

# Static analysis (must pass with 0 errors before finishing a task)
flutter analyze

# Automated tests
flutter test

# Run locally
flutter run

# Run with Supabase (after Phase 1 migration)
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY

# Release web build
flutter build web --release

# Debug Android APK
flutter build apk --debug
```

---

## 6. Conventions for Editing

- Keep business logic in `domain/`, network/storage in `data/`, and widgets in `presentation/`.
- Write or update widget/unit tests in `test/` for every new domain rule (e.g., attendance %, module visibility, fee balance, role gating).
- Update `PLAN.md` and `README.md` when completing a phase or adding a major module.
- Prefer small, reversible PRs/commits aligned with the phases in [PLAN.md](PLAN.md).
- Do **not** delete existing Krishi Queue tests until their College 360 replacement exists and passes.
