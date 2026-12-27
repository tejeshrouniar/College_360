-- =============================================================================
-- College 360 — Complete Portable PostgreSQL / Supabase Schema
-- File: supabase/migrations/0001_college_360_schema.sql
--
-- Design goals:
--   * Idempotent: safe to re-run or paste into a fresh Supabase project.
--   * Portable: pure standard PostgreSQL + standard Supabase auth/storage schemas.
--   * Easy to extend/remove: every feature table is self-contained with clean FKs.
--   * Fail-closed security: RLS enabled on EVERY table; roles stored server-side.
-- =============================================================================

create extension if not exists "pgcrypto";

-- -----------------------------------------------------------------------------
-- 1. Utility Functions
-- -----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- 2. Identity, Departments & Dynamic Roles
-- -----------------------------------------------------------------------------
create table if not exists public.departments (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  name text not null,
  description text not null default '',
  head_name text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.roles (
  key text primary key,
  display_name text not null,
  description text not null default '',
  is_system boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text,
  phone text,
  roll_number text unique,
  employee_id text unique,
  department_id uuid references public.departments(id) on delete set null,
  department text,
  semester int check (semester is null or semester between 1 and 12),
  section text,
  batch_year int,
  avatar_url text,
  is_active boolean not null default true,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  user_id uuid not null references public.profiles(id) on delete cascade,
  role_key text not null references public.roles(key) on delete restrict,
  assigned_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (user_id, role_key)
);

-- Security-definer helper functions for clean RLS policies
create or replace function public.has_role(target_role text)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = auth.uid()
      and ur.role_key = target_role
  );
$$;

create or replace function public.has_any_role(target_roles text[])
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = auth.uid()
      and ur.role_key = any(target_roles)
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select public.has_role('admin');
$$;

-- Auto-create profile + default lowest-privilege 'student' role on sign-up
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  default_name text;
begin
  default_name := coalesce(
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    split_part(coalesce(new.email, 'Student'), '@', 1)
  );

  insert into public.profiles (id, full_name, email, avatar_url)
  values (
    new.id,
    default_name,
    new.email,
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;

  -- Never trust client-supplied role metadata; always start as 'student'
  insert into public.user_roles (user_id, role_key)
  values (new.id, 'student')
  on conflict (user_id, role_key) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 3. App Configuration & Feature Flags (Makes branding / toggling effortless)
-- -----------------------------------------------------------------------------
create table if not exists public.app_settings (
  key text primary key,
  value_json jsonb not null default '{}'::jsonb,
  description text not null default '',
  is_public boolean not null default true,
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.feature_flags (
  key text primary key,
  enabled boolean not null default false,
  description text not null default '',
  rollout_roles text[] not null default array['admin'],
  updated_at timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 4. Dynamic Module Registry (Add / Remove / Reorder / Role-Gate in-app)
-- -----------------------------------------------------------------------------
create table if not exists public.app_modules (
  id uuid primary key default gen_random_uuid(),
  module_key text unique not null,
  title text not null,
  subtitle text not null default '',
  icon_name text not null default 'apps',
  color_token text not null default 'burgundy',
  module_type text not null check (module_type in ('native', 'link', 'custom_card')),
  category text not null default 'general', -- academics | campus | services | admin | faculty
  config_json jsonb not null default '{}'::jsonb,
  sort_order int not null default 100,
  is_enabled boolean not null default true,
  is_system boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.module_role_access (
  module_id uuid not null references public.app_modules(id) on delete cascade,
  role_key text not null references public.roles(key) on delete cascade,
  can_view boolean not null default true,
  can_manage boolean not null default false,
  primary key (module_id, role_key)
);

-- -----------------------------------------------------------------------------
-- 5. Core Academic Tables
-- -----------------------------------------------------------------------------
create table if not exists public.courses (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  name text not null,
  department_id uuid references public.departments(id) on delete set null,
  department text not null,
  semester int not null check (semester between 1 and 12),
  credits numeric(3,1) not null default 3.0 check (credits >= 0),
  faculty_id uuid references public.profiles(id) on delete set null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.course_enrollments (
  course_id uuid not null references public.courses(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  enrolled_at timestamptz not null default now(),
  primary key (course_id, student_id)
);

create table if not exists public.timetable_slots (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  day_of_week int not null check (day_of_week between 1 and 7), -- 1=Mon .. 7=Sun
  start_time time not null,
  end_time time not null,
  room text not null,
  batch_label text,
  week_pattern text not null default 'all' check (week_pattern in ('all', 'odd', 'even')),
  faculty_id uuid references public.profiles(id) on delete set null,
  is_cancelled boolean not null default false,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_time > start_time)
);

create table if not exists public.attendance_records (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  session_date date not null,
  slot_id uuid references public.timetable_slots(id) on delete set null,
  status text not null check (status in ('present', 'absent', 'excused', 'late')),
  remarks text,
  marked_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (course_id, student_id, session_date)
);

create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  description text not null default '',
  max_score numeric(6,2) not null default 100 check (max_score >= 0),
  due_at timestamptz not null,
  attachment_url text,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.assignment_submissions (
  id uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references public.assignments(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  submission_text text,
  file_url text,
  status text not null default 'submitted' check (status in ('draft', 'submitted', 'graded', 'returned')),
  score numeric(6,2),
  feedback text,
  submitted_at timestamptz not null default now(),
  graded_by uuid references public.profiles(id) on delete set null,
  graded_at timestamptz,
  unique (assignment_id, student_id)
);

create table if not exists public.study_resources (
  id uuid primary key default gen_random_uuid(),
  course_id uuid references public.courses(id) on delete set null,
  title text not null,
  description text not null default '',
  resource_type text not null default 'pdf' check (resource_type in ('pdf', 'slides', 'link', 'video', 'note')),
  url text not null,
  uploaded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.exam_schedules (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  exam_title text not null,
  exam_date date not null,
  start_time time not null,
  end_time time not null,
  room text not null,
  seat_info text,
  instructions text,
  created_at timestamptz not null default now()
);

create table if not exists public.grades (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  course_id uuid not null references public.courses(id) on delete cascade,
  semester int not null check (semester between 1 and 12),
  letter_grade text,
  grade_points numeric(4,2) check (grade_points is null or (grade_points >= 0 and grade_points <= 10)),
  marks_obtained numeric(6,2),
  max_marks numeric(6,2),
  published_at timestamptz not null default now(),
  unique (student_id, course_id, semester)
);

-- -----------------------------------------------------------------------------
-- 6. Fees, Notices, Tickets & Extras (Events, Bus, Library, Notifications)
-- -----------------------------------------------------------------------------
create table if not exists public.fee_invoices (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  invoice_number text unique,
  title text not null,
  category text not null default 'tuition' check (category in ('tuition', 'hostel', 'exam', 'library', 'transport', 'fine', 'other')),
  amount_due numeric(10,2) not null check (amount_due >= 0),
  amount_paid numeric(10,2) not null default 0 check (amount_paid >= 0),
  due_date date not null,
  status text not null default 'pending' check (status in ('pending', 'partial', 'paid', 'overdue', 'waived')),
  receipt_url text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.fee_payments (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.fee_invoices(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(10,2) not null check (amount > 0),
  method text not null default 'upi' check (method in ('upi', 'card', 'netbanking', 'cash', 'scholarship', 'other')),
  reference_id text,
  receipt_url text,
  paid_at timestamptz not null default now(),
  verified_by uuid references public.profiles(id) on delete set null
);

create table if not exists public.notices (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  category text not null default 'general' check (category in ('general', 'academic', 'exam', 'fees', 'event', 'urgent', 'placement')),
  target_roles text[] not null default array['student', 'faculty'],
  target_department text,
  target_semester int,
  is_pinned boolean not null default false,
  attachment_url text,
  published_by uuid references public.profiles(id) on delete set null,
  published_at timestamptz not null default now(),
  expires_at timestamptz
);

create table if not exists public.notice_reads (
  notice_id uuid not null references public.notices(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (notice_id, user_id)
);

create table if not exists public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references public.profiles(id) on delete cascade,
  category text not null check (category in ('fees', 'timetable', 'attendance', 'hostel', 'academic', 'library', 'transport', 'tech', 'other')),
  priority text not null default 'normal' check (priority in ('low', 'normal', 'high', 'urgent')),
  title text not null,
  description text not null,
  status text not null default 'open' check (status in ('open', 'in_progress', 'resolved', 'closed')),
  assigned_to uuid references public.profiles(id) on delete set null,
  attachment_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.ticket_comments (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  is_internal boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.campus_events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  category text not null default 'club' check (category in ('club', 'workshop', 'seminar', 'cultural', 'sports', 'placement', 'holiday')),
  location text not null default 'Main Campus',
  starts_at timestamptz not null,
  ends_at timestamptz,
  registration_url text,
  max_capacity int,
  banner_url text,
  is_published boolean not null default true,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.event_rsvps (
  event_id uuid not null references public.campus_events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'going' check (status in ('going', 'interested', 'cancelled')),
  created_at timestamptz not null default now(),
  primary key (event_id, user_id)
);

create table if not exists public.bus_routes (
  id uuid primary key default gen_random_uuid(),
  route_code text unique not null,
  title text not null,
  driver_name text,
  driver_phone text,
  stops_json jsonb not null default '[]'::jsonb,
  is_active boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.library_loans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  book_title text not null,
  author text,
  isbn text,
  borrowed_at date not null default current_date,
  due_date date not null,
  returned_at date,
  fine_amount numeric(8,2) not null default 0 check (fine_amount >= 0),
  status text not null default 'borrowed' check (status in ('borrowed', 'overdue', 'returned'))
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  type text not null default 'info',
  action_module_key text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 7. Triggers for updated_at
-- -----------------------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array[
    'departments', 'profiles', 'app_settings', 'feature_flags',
    'app_modules', 'courses', 'timetable_slots', 'attendance_records',
    'assignments', 'fee_invoices', 'support_tickets', 'bus_routes'
  ] loop
    execute format('drop trigger if exists trg_%I_updated_at on public.%I;', t, t);
    execute format(
      'create trigger trg_%I_updated_at before update on public.%I for each row execute function public.set_updated_at();',
      t, t
    );
  end loop;
end;
$$;

-- -----------------------------------------------------------------------------
-- 8. Helpful Indexes
-- -----------------------------------------------------------------------------
create index if not exists idx_user_roles_role on public.user_roles(role_key);
create index if not exists idx_app_modules_enabled_sort on public.app_modules(is_enabled, sort_order);
create index if not exists idx_timetable_course_day on public.timetable_slots(course_id, day_of_week);
create index if not exists idx_attendance_student_course on public.attendance_records(student_id, course_id);
create index if not exists idx_assignments_course_due on public.assignments(course_id, due_at);
create index if not exists idx_fee_invoices_student_status on public.fee_invoices(student_id, status);
create index if not exists idx_notices_published_pinned on public.notices(is_pinned desc, published_at desc);
create index if not exists idx_tickets_creator_status on public.support_tickets(created_by, status);
create index if not exists idx_notifications_user_unread on public.notifications(user_id, is_read, created_at desc);
create index if not exists idx_audit_logs_created on public.audit_logs(created_at desc);

-- -----------------------------------------------------------------------------
-- 9. Convenience RPC Functions
-- -----------------------------------------------------------------------------
create or replace function public.get_attendance_summary(p_student_id uuid default auth.uid())
returns table (
  course_id uuid,
  course_code text,
  course_name text,
  present_count bigint,
  total_count bigint,
  percentage numeric
)
language sql
security definer
stable
set search_path = public
as $$
  select
    c.id as course_id,
    c.code as course_code,
    c.name as course_name,
    count(ar.id) filter (where ar.status in ('present', 'late', 'excused')) as present_count,
    count(ar.id) as total_count,
    case
      when count(ar.id) = 0 then 0
      else round(
        (count(ar.id) filter (where ar.status in ('present', 'late', 'excused'))::numeric
        / count(ar.id)::numeric) * 100, 1
      )
    end as percentage
  from public.course_enrollments ce
  join public.courses c on c.id = ce.course_id
  left join public.attendance_records ar
    on ar.course_id = c.id and ar.student_id = ce.student_id
  where ce.student_id = p_student_id
    and (p_student_id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']))
  group by c.id, c.code, c.name
  order by c.code;
$$;

create or replace function public.get_student_dashboard_summary()
returns jsonb
language plpgsql
security definer
stable
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  v_attendance numeric := 0;
  v_pending_fees numeric := 0;
  v_open_tickets int := 0;
  v_unread_notifications int := 0;
  v_upcoming_assignments int := 0;
begin
  if uid is null then
    return '{}'::jsonb;
  end if;

  select coalesce(
    round(
      (count(*) filter (where status in ('present', 'late', 'excused'))::numeric / nullif(count(*), 0)::numeric) * 100,
      1
    ), 0
  ) into v_attendance
  from public.attendance_records
  where student_id = uid;

  select coalesce(sum(greatest(amount_due - amount_paid, 0)), 0)
    into v_pending_fees
  from public.fee_invoices
  where student_id = uid and status in ('pending', 'partial', 'overdue');

  select count(*) into v_open_tickets
  from public.support_tickets
  where created_by = uid and status in ('open', 'in_progress');

  select count(*) into v_unread_notifications
  from public.notifications
  where user_id = uid and is_read = false;

  select count(*) into v_upcoming_assignments
  from public.assignments a
  join public.course_enrollments ce on ce.course_id = a.course_id
  where ce.student_id = uid and a.due_at >= now();

  return jsonb_build_object(
    'attendance_percent', v_attendance,
    'pending_fees', v_pending_fees,
    'open_tickets', v_open_tickets,
    'unread_notifications', v_unread_notifications,
    'upcoming_assignments', v_upcoming_assignments
  );
end;
$$;

-- -----------------------------------------------------------------------------
-- 10. Row Level Security (RLS) on ALL Tables
-- -----------------------------------------------------------------------------
alter table public.departments enable row level security;
alter table public.roles enable row level security;
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.app_settings enable row level security;
alter table public.feature_flags enable row level security;
alter table public.app_modules enable row level security;
alter table public.module_role_access enable row level security;
alter table public.courses enable row level security;
alter table public.course_enrollments enable row level security;
alter table public.timetable_slots enable row level security;
alter table public.attendance_records enable row level security;
alter table public.assignments enable row level security;
alter table public.assignment_submissions enable row level security;
alter table public.study_resources enable row level security;
alter table public.exam_schedules enable row level security;
alter table public.grades enable row level security;
alter table public.fee_invoices enable row level security;
alter table public.fee_payments enable row level security;
alter table public.notices enable row level security;
alter table public.notice_reads enable row level security;
alter table public.support_tickets enable row level security;
alter table public.ticket_comments enable row level security;
alter table public.campus_events enable row level security;
alter table public.event_rsvps enable row level security;
alter table public.bus_routes enable row level security;
alter table public.library_loans enable row level security;
alter table public.notifications enable row level security;
alter table public.audit_logs enable row level security;

-- Departments & Roles
create policy "departments_read_all" on public.departments for select using (true);
create policy "departments_admin_all" on public.departments for all using (public.is_admin()) with check (public.is_admin());

create policy "roles_read_authenticated" on public.roles for select to authenticated using (true);
create policy "roles_admin_all" on public.roles for all using (public.is_admin()) with check (public.is_admin());

-- Profiles
create policy "profiles_select_self_or_staff" on public.profiles for select
  using (id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin', 'accountant', 'librarian']));
create policy "profiles_update_self" on public.profiles for update
  using (id = auth.uid()) with check (id = auth.uid());
create policy "profiles_admin_all" on public.profiles for all
  using (public.is_admin()) with check (public.is_admin());

-- User Roles (never self-escalate)
create policy "user_roles_select_self_or_admin" on public.user_roles for select
  using (user_id = auth.uid() or public.is_admin());
create policy "user_roles_admin_manage" on public.user_roles for all
  using (public.is_admin()) with check (public.is_admin());

-- App Settings & Feature Flags
create policy "app_settings_read_public" on public.app_settings for select
  using (is_public = true or public.is_admin());
create policy "app_settings_admin_all" on public.app_settings for all
  using (public.is_admin()) with check (public.is_admin());

create policy "feature_flags_read_auth" on public.feature_flags for select to authenticated using (true);
create policy "feature_flags_admin_all" on public.feature_flags for all
  using (public.is_admin()) with check (public.is_admin());

-- Dynamic Modules
create policy "app_modules_read_allowed" on public.app_modules for select
  using (
    public.is_admin()
    or (
      is_enabled = true
      and exists (
        select 1
        from public.module_role_access mra
        join public.user_roles ur on ur.role_key = mra.role_key
        where mra.module_id = app_modules.id
          and mra.can_view = true
          and ur.user_id = auth.uid()
      )
    )
  );
create policy "app_modules_admin_all" on public.app_modules for all
  using (public.is_admin()) with check (public.is_admin());

create policy "module_role_access_read_auth" on public.module_role_access for select to authenticated using (true);
create policy "module_role_access_admin_all" on public.module_role_access for all
  using (public.is_admin()) with check (public.is_admin());

-- Courses & Enrollments
create policy "courses_read_auth" on public.courses for select to authenticated using (true);
create policy "courses_staff_admin_all" on public.courses for all
  using (public.has_any_role(array['admin', 'hod'])) with check (public.has_any_role(array['admin', 'hod']));

create policy "enrollments_read_own_or_staff" on public.course_enrollments for select
  using (student_id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "enrollments_admin_manage" on public.course_enrollments for all
  using (public.has_any_role(array['admin', 'hod'])) with check (public.has_any_role(array['admin', 'hod']));

-- Timetable
create policy "timetable_read_auth" on public.timetable_slots for select to authenticated using (true);
create policy "timetable_staff_admin_manage" on public.timetable_slots for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

-- Attendance
create policy "attendance_read_own_or_staff" on public.attendance_records for select
  using (student_id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "attendance_staff_admin_write" on public.attendance_records for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

-- Assignments & Submissions
create policy "assignments_read_auth" on public.assignments for select to authenticated using (true);
create policy "assignments_faculty_admin_write" on public.assignments for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

create policy "submissions_read_own_or_faculty" on public.assignment_submissions for select
  using (student_id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "submissions_student_upsert_own" on public.assignment_submissions for insert
  with check (student_id = auth.uid());
create policy "submissions_student_update_own" on public.assignment_submissions for update
  using (student_id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));

-- Study Resources, Exams, Grades
create policy "resources_read_auth" on public.study_resources for select to authenticated using (true);
create policy "resources_faculty_admin_write" on public.study_resources for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

create policy "exams_read_auth" on public.exam_schedules for select to authenticated using (true);
create policy "exams_admin_write" on public.exam_schedules for all
  using (public.has_any_role(array['hod', 'admin'])) with check (public.has_any_role(array['hod', 'admin']));

create policy "grades_read_own_or_staff" on public.grades for select
  using (student_id = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "grades_admin_write" on public.grades for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

-- Fees & Payments
create policy "fees_read_own_or_accounts" on public.fee_invoices for select
  using (student_id = auth.uid() or public.has_any_role(array['accountant', 'admin']));
create policy "fees_accounts_manage" on public.fee_invoices for all
  using (public.has_any_role(array['accountant', 'admin'])) with check (public.has_any_role(array['accountant', 'admin']));

create policy "payments_read_own_or_accounts" on public.fee_payments for select
  using (student_id = auth.uid() or public.has_any_role(array['accountant', 'admin']));
create policy "payments_accounts_manage" on public.fee_payments for all
  using (public.has_any_role(array['accountant', 'admin'])) with check (public.has_any_role(array['accountant', 'admin']));

-- Notices & Reads
create policy "notices_read_targeted" on public.notices for select
  using (
    public.is_admin()
    or exists (
      select 1 from public.user_roles ur
      where ur.user_id = auth.uid()
        and ur.role_key = any(notices.target_roles)
    )
  );
create policy "notices_faculty_admin_write" on public.notices for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

create policy "notice_reads_own" on public.notice_reads for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Support Tickets & Comments
create policy "tickets_read_own_or_assigned" on public.support_tickets for select
  using (created_by = auth.uid() or assigned_to = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "tickets_create_own" on public.support_tickets for insert
  with check (created_by = auth.uid());
create policy "tickets_update_own_or_staff" on public.support_tickets for update
  using (created_by = auth.uid() or assigned_to = auth.uid() or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "tickets_admin_delete" on public.support_tickets for delete
  using (public.is_admin());

create policy "ticket_comments_read" on public.ticket_comments for select
  using (
    (not is_internal and exists (
      select 1 from public.support_tickets st
      where st.id = ticket_id and st.created_by = auth.uid()
    ))
    or public.has_any_role(array['faculty', 'hod', 'admin'])
  );
create policy "ticket_comments_insert" on public.ticket_comments for insert
  with check (author_id = auth.uid());

-- Events, Bus Routes, Library Loans, Notifications, Audit Logs
create policy "events_read_published" on public.campus_events for select
  using (is_published = true or public.has_any_role(array['faculty', 'hod', 'admin']));
create policy "events_staff_manage" on public.campus_events for all
  using (public.has_any_role(array['faculty', 'hod', 'admin'])) with check (public.has_any_role(array['faculty', 'hod', 'admin']));

create policy "event_rsvps_own" on public.event_rsvps for all
  using (user_id = auth.uid() or public.is_admin()) with check (user_id = auth.uid() or public.is_admin());

create policy "bus_routes_read_all" on public.bus_routes for select using (true);
create policy "bus_routes_admin_all" on public.bus_routes for all
  using (public.is_admin()) with check (public.is_admin());

create policy "library_loans_own_or_librarian" on public.library_loans for select
  using (user_id = auth.uid() or public.has_any_role(array['librarian', 'admin']));
create policy "library_loans_manage" on public.library_loans for all
  using (public.has_any_role(array['librarian', 'admin'])) with check (public.has_any_role(array['librarian', 'admin']));

create policy "notifications_own" on public.notifications for select using (user_id = auth.uid());
create policy "notifications_update_own" on public.notifications for update using (user_id = auth.uid());
create policy "notifications_admin_insert" on public.notifications for insert with check (public.has_any_role(array['faculty', 'hod', 'admin']));

create policy "audit_logs_admin_read" on public.audit_logs for select using (public.is_admin());
create policy "audit_logs_admin_insert" on public.audit_logs for insert with check (actor_id = auth.uid() and public.is_admin());

-- -----------------------------------------------------------------------------
-- 11. Storage Buckets (Avatars, Study Materials, Assignments, Receipts, Notices)
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values
  ('avatars', 'avatars', true),
  ('study-materials', 'study-materials', false),
  ('assignments', 'assignments', false),
  ('receipts', 'receipts', false),
  ('notices', 'notices', true)
on conflict (id) do nothing;

-- Basic storage RLS (scoped per user folder where private)
do $$
begin
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'avatars_public_read') then
    create policy "avatars_public_read" on storage.objects for select using (bucket_id = 'avatars');
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'avatars_own_write') then
    create policy "avatars_own_write" on storage.objects for insert to authenticated
      with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'notices_public_read') then
    create policy "notices_public_read" on storage.objects for select using (bucket_id = 'notices');
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'notices_staff_write') then
    create policy "notices_staff_write" on storage.objects for insert to authenticated
      with check (bucket_id = 'notices' and public.has_any_role(array['faculty', 'hod', 'admin']));
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'study_materials_read_auth') then
    create policy "study_materials_read_auth" on storage.objects for select to authenticated
      using (bucket_id = 'study-materials');
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'study_materials_staff_write') then
    create policy "study_materials_staff_write" on storage.objects for insert to authenticated
      with check (bucket_id = 'study-materials' and public.has_any_role(array['faculty', 'hod', 'admin']));
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'assignments_own_or_staff') then
    create policy "assignments_own_or_staff" on storage.objects for all to authenticated
      using (bucket_id = 'assignments' and ((storage.foldername(name))[1] = auth.uid()::text or public.has_any_role(array['faculty', 'hod', 'admin'])))
      with check (bucket_id = 'assignments' and ((storage.foldername(name))[1] = auth.uid()::text or public.has_any_role(array['faculty', 'hod', 'admin'])));
  end if;
  if not exists (select 1 from pg_policies where tablename = 'objects' and policyname = 'receipts_own_or_accounts') then
    create policy "receipts_own_or_accounts" on storage.objects for select to authenticated
      using (bucket_id = 'receipts' and ((storage.foldername(name))[1] = auth.uid()::text or public.has_any_role(array['accountant', 'admin'])));
  end if;
end;
$$;

-- -----------------------------------------------------------------------------
-- 12. Realtime Publication (Live updates for modules, notices & notifications)
-- -----------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.app_modules;
    alter publication supabase_realtime add table public.notices;
    alter publication supabase_realtime add table public.notifications;
  end if;
exception when duplicate_object then
  -- Already added
  null;
end;
$$;
