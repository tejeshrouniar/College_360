# College 360

> **Modular Campus Companion & Management App** built with **Flutter / Dart** and **Supabase**.
>
> *Evolving from the inherited **Krishi Queue** prototype (`farmer` / `staff` / `driver` / `admin`) into **College 360** (`student` / `faculty` / `admin` + extensible dynamic roles) with an in-app **Admin Module Manager** and a modern **Burgundy** Material 3 design system.*

---

## Documentation Map

Start here to understand the product, design, backend, and migration plan (for both humans and future AI agents):

| Document | Purpose |
| --- | --- |
| [AGENTS.md](AGENTS.md) | Operating manual for AI coding agents & new contributors (conventions, commands, invariants, repo map). |
| [DESIGN.md](DESIGN.md) | Burgundy Material 3 design system, reusing Krishi Queue's clean card-first, accessible UI patterns. |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Target Supabase PostgreSQL schema, RLS security, Auth flow, and **Dynamic Module Registry** architecture. |
| [PLAN.md](PLAN.md) | Competitive research summary + phased migration roadmap from Krishi Queue → College 360. |

Legacy reference docs from the original farmer app remain in the repo for context:
- [docs/IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md) — Status of the original Krishi Queue prototype.
- [docs/AUTH_SETUP.md](docs/AUTH_SETUP.md) — Supabase Auth and sign-in configuration.

---

## Current Repository State

The package and platform metadata are rebranded to **College 360** (`college_360` in `pubspec.yaml`). The Supabase backend (29 tables, RLS enabled, seeded roles/modules/feature flags) and core Flutter v1 experience are live:

- **Refined Burgundy & Warm Ivory Material 3 theme** (`lib/core/theme/app_theme.dart`) with full **Light / Dark / System** mode and `CollegeColors` theme extension.
- **Role-gated `CollegeAuthGate`** (`lib/main.dart`) with Supabase Email + Google OAuth, server-side `user_roles` resolution, anti-enumeration errors, and **offline preview** buttons for Student / Faculty / Admin portals.
- **Settings screen** (`lib/features/settings/presentation/college_settings_screen.dart`) with theme mode, larger text, low-data mode, Supabase profile editor, and live backend/flag status.
- **Dynamic Module Registry & Admin Module Manager** (`lib/core/modules/`, `lib/features/college_admin/presentation/module_manager_screen.dart`) supporting live toggle, add/edit/delete, and role-gating.
- **Student, Campus & Faculty modules** (with **iCloudEMS V2** parity): Timetable, Attendance, Faculty Mark Attendance (roster + QR session), Fees & Receipts, Notices, Assignments, Exams & GPA, Faculty Feedback, Digital ID (institutional card + offline QR), Support Tickets, Campus Events (RSVP), Library Loans, and Campus Directory.

---

## Target Roles & Key Features (College 360)

### 1. Student Portal *(replaces `farmer`)*
- **Unified Dashboard** — Today's classes, attendance warning indicator, fee due alert, upcoming deadlines, pinned notices.
- **Smart Timetable** — Daily/weekly schedule with room numbers, faculty names, lab blocks, and rotating week support.
- **Attendance & "Bunk" Calculator** — Subject-wise % tracker, 75% threshold warnings, and predictive "classes you can miss / must attend" calculator.
- **Fees & Finance** — Tuition, hostel, exam, and library dues with receipt history and payment status.
- **Assignments & LMS** — Due dates, submission status, lecture notes, syllabus PDFs (Supabase Storage).
- **Exams & Results** — Hall ticket info, exam schedule, internal/external marks, GPA/CGPA summary.
- **Digital ID & QR** — Offline-ready student ID card and QR code for events/attendance/library.
- **Notices, Campus Help & Tickets** — Official circulars, faculty directory, emergency contacts, and personal grievance follow-ups.

### 2. Faculty Portal *(replaces `driver` & `staff`)*
- **My Teaching Schedule** — Assigned classes, rooms, substitutions.
- **One-Tap / QR Attendance** — Mark or open timed QR attendance sessions for assigned batches.
- **Assignments & Notices** — Publish announcements and upload study materials / tasks.
- **Student Issue Queue** — Review and update tickets routed to faculty/department.

### 3. Admin Portal *(replaces `admin`)*
- **In-App Module Manager** — Add, edit, enable/disable, reorder, and delete **dynamic modules** from inside the app without publishing a new app update.
  - Supports **built-in feature modules** (toggleable per role), **external link / web-view modules**, and **custom form/info-card modules** backed by Supabase JSON schema.
- **Role & Access Control** — Assign `student`, `faculty`, `admin`, or **custom roles** (e.g., `hod`, `librarian`, `hostel_warden`, `accountant`) to specific modules.
- **Campus Operations Dashboard** — Metrics for enrolled students, active modules, attendance alerts, fee collection status, and open tickets.

---

## Tech Stack

- **Frontend:** Flutter & Dart (Android, iOS, Web, Desktop)
- **Backend:** Supabase (PostgreSQL, Auth, Row Level Security, Storage, Edge Functions, Realtime)
- **Theme:** Material 3 — **Burgundy & Warm Ivory** (see [DESIGN.md](DESIGN.md))
- **Local Caching:** `shared_preferences` (current) → expandable to `hive`/`drift` for offline timetables & notes

---

## Run, Analyze & Test (Current Repo)

```sh
flutter pub get
flutter run
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug
```

To check the inherited `functions/` gateway tests:
```sh
cd functions
npm ci
npm test
```

> **Note:** Configure Supabase credentials with `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_ANON_KEY=...`. Never commit service-role keys into client code. The old `functions/` directory is a separate legacy Firebase backend and is not part of the Flutter app build.
