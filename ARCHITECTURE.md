# ARCHITECTURE.md — College 360 (Flutter + Supabase)

This document defines the target architecture for **College 360**, focusing on:
1. Reusing the proven login/shell/UI patterns from **Krishi Queue**.
2. Migrating the backend cleanly from Firebase to **Supabase (PostgreSQL)**.
3. Supporting **in-app dynamic module management** so Admins can add, remove, configure, and role-gate modules without releasing a new app binary.

---

## 1. High-Level System Architecture

```mermaid
flowchart TD
    subgraph Client["Flutter App (Android / iOS / Web / Desktop)"]
        UI["Burgundy Material 3 UI"]
        AuthGate["AuthGate & Session Manager"]
        Registry["Dynamic Module Registry"]
        Cache["Local Offline Cache (SharedPrefs / Hive)"]
    end

    subgraph Supabase["Supabase Backend"]
        SAuth["Supabase Auth (Email + Google Sign-In)"]
        PG["PostgreSQL + Row Level Security (RLS)"]
        Storage["Supabase Storage (PDFs, Receipts, Notes)"]
        Edge["Edge Functions (Payments, Bulk Alerts, AI Proxy)"]
        RT["Supabase Realtime (Notices & Module Updates)"]
    end

    UI --> AuthGate
    AuthGate --> SAuth
    UI --> Registry
    Registry <--> PG
    Registry <--> RT
    UI <--> Cache
    UI <--> PG
    UI <--> Storage
    UI <--> Edge
```

---

## 2. Dynamic Module System (Core Innovation)

Because the Admin must be able to **add and remove modules from inside the app**, navigation and dashboards are **database-driven**:

### Three Supported Module Types

| Type | How It Works | Requires App Update? | Examples |
| --- | --- | --- | --- |
| **`native`** | Mapped by `module_key` to a pre-built Flutter widget in `NativeModuleCatalog`. Admin can enable/disable, rename, reorder, and assign to any role. | No (for toggle/order/roles) | `timetable`, `attendance`, `fees`, `notices`, `assignments`, `exams`, `digital_id`, `tickets`, `ai_assistant` |
| **`link`** | Opens an approved HTTPS URL (in-app browser or external launcher) with icon, subtitle, and role scoping. | **No** — Admin adds instantly | Library OPAC, LMS Portal, Placement Cell, Exam Form Link, Hostel Portal |
| **`custom_card`** | Admin defines structured info cards, checklists, contacts, or simple submission forms stored as `config_json` in Supabase. | **No** — Admin creates/edits live | Club Directory, Bus Timings, Event Registration, Lab Rules, Emergency Contacts |

### Flutter Resolution Flow

```dart
// Conceptual contract (implemented in Phase 2)
abstract class ModuleDefinition {
  String get key;
  String get title;
  String get subtitle;
  String get iconName;
  String get type; // 'native' | 'link' | 'custom_card'
  int get sortOrder;
  bool get isEnabled;
  Map<String, dynamic> get config;
}
```

1. User signs in → `AuthService` resolves their `role_keys` from `profiles` / `user_roles` (Supabase).
2. `ModuleRepository` fetches enabled `app_modules` permitted for the user's roles via `module_role_access` (cached locally for offline launch).
3. `ModuleRegistry.resolve(module)` returns:
   - The registered Dart screen builder for `native` modules,
   - A safe URL launcher handler for `link` modules, or
   - A generic `DynamicContentScreen(config: module.config)` for `custom_card` modules.
4. When Admin toggles, creates, edits, or deletes a module in **Admin → Module Manager**, Supabase Realtime broadcasts the update so clients refresh cleanly.

---

## 3. Supabase PostgreSQL Schema Blueprint

### 3.1 Identity, Roles & Permissions

```sql
-- Dynamic roles table so Admin can add roles later (student, faculty, admin, hod, librarian...)
create table public.roles (
  key text primary key,
  display_name text not null,
  description text,
  is_system boolean not null default false,
  created_at timestamptz not null default now()
);

-- Linked 1:1 with auth.users
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  roll_number text unique,        -- students
  employee_id text unique,        -- faculty/staff
  department text,
  semester int,
  batch_year int,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Allows a user to hold one or more roles (e.g., faculty + hod)
create table public.user_roles (
  user_id uuid not null references public.profiles(id) on delete cascade,
  role_key text not null references public.roles(key) on delete restrict,
  assigned_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  primary key (user_id, role_key)
);
```

### 3.2 Dynamic Module Registry

```sql
create table public.app_modules (
  id uuid primary key default gen_random_uuid(),
  module_key text unique not null,      -- e.g. 'timetable', 'fees', 'bus_routes'
  title text not null,
  subtitle text not null default '',
  icon_name text not null default 'apps',
  color_token text not null default 'burgundy',
  module_type text not null check (module_type in ('native', 'link', 'custom_card')),
  config_json jsonb not null default '{}'::jsonb, -- url, form fields, info items, threshold, etc.
  sort_order int not null default 100,
  is_enabled boolean not null default true,
  is_system boolean not null default false,       -- protects critical modules from accidental delete
  created_by uuid references public.profiles(id),
  updated_at timestamptz not null default now()
);

create table public.module_role_access (
  module_id uuid not null references public.app_modules(id) on delete cascade,
  role_key text not null references public.roles(key) on delete cascade,
  can_view boolean not null default true,
  can_manage boolean not null default false,      -- e.g. faculty can mark attendance
  primary key (module_id, role_key)
);
```

### 3.3 Core Academic Modules

```sql
-- Courses / Subjects
create table public.courses (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  name text not null,
  department text not null,
  semester int not null,
  credits numeric(3,1) not null default 3.0,
  faculty_id uuid references public.profiles(id)
);

-- Weekly Timetable Slots (supports rotating weeks via week_pattern)
create table public.timetable_slots (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  day_of_week int not null check (day_of_week between 1 and 7), -- 1=Mon
  start_time time not null,
  end_time time not null,
  room text not null,
  batch_label text,
  week_pattern text not null default 'all', -- 'all' | 'odd' | 'even'
  faculty_id uuid references public.profiles(id)
);

-- Attendance Records
create table public.attendance_records (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  session_date date not null,
  status text not null check (status in ('present', 'absent', 'excused', 'late')),
  marked_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  unique (course_id, student_id, session_date)
);

-- Fees & Receipts
create table public.fee_invoices (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,              -- e.g. 'Semester 5 Tuition Fee'
  category text not null default 'tuition', -- tuition | hostel | exam | library | fine
  amount_due numeric(10,2) not null check (amount_due >= 0),
  amount_paid numeric(10,2) not null default 0 check (amount_paid >= 0),
  due_date date not null,
  status text not null check (status in ('pending', 'partial', 'paid', 'overdue')),
  receipt_url text,
  created_at timestamptz not null default now()
);

-- Notices / Circulars
create table public.notices (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  category text not null default 'general',
  target_roles text[] not null default array['student','faculty'],
  target_department text,
  is_pinned boolean not null default false,
  attachment_url text,
  published_by uuid references public.profiles(id),
  published_at timestamptz not null default now()
);

-- Assignments
create table public.assignments (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  description text not null default '',
  due_at timestamptz not null,
  attachment_url text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

-- Campus Support / Grievance Tickets (evolves from Krishi Queue 'issues')
create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references public.profiles(id) on delete cascade,
  category text not null, -- fees | timetable | attendance | hostel | academic | tech
  title text not null,
  description text not null,
  status text not null default 'open' check (status in ('open','in_progress','resolved','closed')),
  assigned_to uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
```

### 3.4 Audit Log (Recommended for Admin Actions)

```sql
create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id),
  action text not null,          -- e.g. 'module.created', 'module.disabled', 'role.assigned'
  entity_type text not null,
  entity_id text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
```

---

## 4. Row Level Security (RLS) Policy Matrix

Every table must have `alter table ... enable row level security;`:

| Table | `student` | `faculty` | `admin` |
| --- | --- | --- | --- |
| `profiles` | Read/update own non-role fields | Read own + enrolled students | Full read/manage |
| `user_roles` | Read own only | Read own only | Insert/update/delete |
| `app_modules` | Read enabled only (via `module_role_access`) | Read enabled only (via `module_role_access`) | Full CRUD |
| `timetable_slots` | Read own semester/dept | Read assigned + dept | Full CRUD |
| `attendance_records` | Read own only | Read/insert/update own courses | Full CRUD |
| `fee_invoices` | Read own only | None (unless granted `accountant` role) | Full CRUD |
| `notices` | Read targeted notices | Read + publish dept notices | Full CRUD |
| `support_tickets` | Read/create own | Read/update assigned | Full CRUD |

Helper SQL function for clean RLS policies:
```sql
create or replace function public.has_role(target_role text)
returns boolean language sql security definer stable as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role_key = target_role
  );
$$;
```

---

## 5. Target Flutter Folder Structure

```text
lib/
├── main.dart                    # Supabase init, Theme, AuthGate
├── core/
│   ├── config/                  # Env (--dart-define SUPABASE_URL, SUPABASE_ANON_KEY)
│   ├── theme/                   # Burgundy AppTheme (DESIGN.md)
│   ├── settings/                # AppPreferences (reused)
│   ├── storage/                 # ContentCache (reused) + offline stores
│   ├── modules/                 # ModuleDefinition, ModuleRegistry, ModuleRepository, DynamicContentScreen
│   └── widgets/                 # Reusable cards, status pills, empty/error states
└── features/
    ├── auth/                    # Login (Email / OTP / Google), RoleService, Profile
    ├── home/                    # Role-aware Home Dashboard powered by ModuleRegistry
    ├── admin/                   # Admin Dashboard, Module Manager (CRUD + reorder), Role Manager
    ├── faculty/                 # Faculty Schedule, Mark Attendance, Post Notices
    ├── timetable/               # Student Smart Timetable (daily/weekly)
    ├── attendance/              # Subject % tracker + Bunk/Skip calculator
    ├── fees/                    # Fee invoices, receipts, payment status
    ├── notices/                 # Announcements feed (evolved from news/)
    ├── assignments/             # Due dates, attachments, submissions
    ├── exams/                   # Exam schedule, hall ticket, GPA/CGPA
    ├── digital_id/              # Offline QR Student ID (reuses qr_flutter)
    ├── tickets/                 # Campus grievance tracker (evolved from issues/)
    ├── planner/                 # Semester/exam prep checklists (evolved from visit/)
    ├── ai_chat/                 # Campus Assistant (evolved from ai_chat/)
    └── help/                    # Directory, helplines & settings (evolved from help/)
```
