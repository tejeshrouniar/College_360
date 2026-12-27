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
- [docs/AUTH_SETUP.md](docs/AUTH_SETUP.md) — Original Firebase Auth setup notes (being replaced by Supabase Auth).

---

## Current Repository State (Transitioning from Krishi Queue)

Right now, the **package and platform metadata** have been rebranded to **College 360** (`college_360` in `pubspec.yaml`, Android/iOS/Web/Desktop labels) for GitHub. The **source code in `lib/`** still holds the inherited template UI and Firebase Auth until Phase 1 migration runs. It already includes battle-tested patterns we are **reusing directly** in College 360:

- **Role-gated `AuthGate`** (`lib/main.dart`) with safe session restoration and guest/offline fallback.
- **Auth validation & error handling** (`lib/features/auth/`) — Phone OTP, Google sign-in, resend cooldown, timeouts, and trusted role parsing.
- **Clean, accessible Material 3 UI** (`lib/core/theme/app_theme.dart`) — padded tap targets, responsive cards, large-text scaling, offline-friendly layout.
- **Local persistence & preferences** (`lib/core/settings/app_preferences.dart`, `lib/core/storage/content_cache.dart`).
- **Modular feature-first folder structure** (`lib/features/*`).
- **Reusable feature flows**:
  - `visit/` (checklist & planner) → repurposed into **Exam / Semester Preparation & Task Planner**.
  - `issues/` (private follow-up notebook with evidence checklist & dated history) → repurposed into **Campus Grievance / Support Ticket Tracker**.
  - `payment/` (ledger & status flow) → repurposed into **Fee Dues, Receipts & Payment History**.
  - `news/` (cached feed with dates & low-data mode) → repurposed into **College Notices & Announcements**.
  - `ai_chat/` (deterministic offline helper + optional server gateway) → repurposed into **Campus AI Assistant / FAQ**.
  - `help/` (searchable offline guides & contacts) → repurposed into **Campus Directory, Helplines & Handbook**.
  - `queue/` & `booking/` (token, QR code, ETA) → repurposed into **Digital Student ID / QR Attendance / Office Appointment Tokens**.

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

> **Note:** Until Phase 1 of [PLAN.md](PLAN.md) is completed, the app still initializes Firebase (`firebase_core`, `firebase_auth`). When migrating to Supabase, configure credentials via `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_ANON_KEY=...` — **never** commit service-role keys into client code.
