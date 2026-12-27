-- =============================================================================
-- 0003: Class / Course / Department Scoping, Faculty Assignment Restrictions,
--       College Roster Auto-Provisioning (Email / Google Login), & Exam Forms
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Classes / Sections & Scoping Links
-- -----------------------------------------------------------------------------
create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  code text unique not null, -- e.g. 'CSE-S5-A'
  name text not null,        -- e.g. 'B.Tech CSE · Sem 5 · Sec A'
  department_id uuid references public.departments(id) on delete set null,
  department text not null default '',
  semester int not null check (semester between 1 and 12),
  section text not null default 'A',
  batch_year int,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.class_enrollments (
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  enrolled_at timestamptz not null default now(),
  primary key (class_id, student_id)
);

-- Maps faculty to specific courses and/or classes they are allowed to manage
create table if not exists public.faculty_assignments (
  id uuid primary key default gen_random_uuid(),
  faculty_id uuid not null references public.profiles(id) on delete cascade,
  course_id uuid references public.courses(id) on delete cascade,
  class_id uuid references public.classes(id) on delete cascade,
  can_mark_attendance boolean not null default true,
  can_post_notices boolean not null default true,
  can_manage_assessments boolean not null default true,
  assigned_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  check (course_id is not null or class_id is not null)
);

create unique index if not exists idx_faculty_assignments_unique
  on public.faculty_assignments (
    faculty_id,
    coalesce(course_id, '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(class_id, '00000000-0000-0000-0000-000000000000'::uuid)
  );

-- Add scoping columns safely to existing tables
alter table public.profiles add column if not exists class_id uuid references public.classes(id) on delete set null;
alter table public.courses add column if not exists class_id uuid references public.classes(id) on delete set null;
alter table public.timetable_slots add column if not exists class_id uuid references public.classes(id) on delete set null;
alter table public.attendance_records add column if not exists class_id uuid references public.classes(id) on delete set null;
alter table public.assignments add column if not exists class_id uuid references public.classes(id) on delete set null;
alter table public.quizzes add column if not exists class_id uuid references public.classes(id) on delete set null;
alter table public.notices add column if not exists target_class_id uuid references public.classes(id) on delete set null;
alter table public.notices add column if not exists target_course_id uuid references public.courses(id) on delete set null;
alter table public.notices add column if not exists target_department_id uuid references public.departments(id) on delete set null;

-- -----------------------------------------------------------------------------
-- 2. College Roster Table (CSV-Importable Auto-Provisioning by Email)
-- -----------------------------------------------------------------------------
-- When the college merges its student/faculty dataset here (even after users
-- have already signed in with Email or Google), sync_user_from_roster() maps
-- each user to their role, department, class/section, roll/employee ID, and
-- courses automatically.
create table if not exists public.college_roster (
  id uuid primary key default gen_random_uuid(),
  email text unique not null,
  role_key text not null default 'student' references public.roles(key) on delete restrict,
  full_name text not null default '',
  roll_number text,
  employee_id text,
  department_code text,
  semester int check (semester is null or semester between 1 and 12),
  section text default 'A',
  batch_year int,
  class_code text,
  course_codes text[] not null default array[]::text[],
  synced_user_id uuid references public.profiles(id) on delete set null,
  synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_college_roster_email_lower on public.college_roster (lower(email));

create or replace function public.sync_user_from_roster(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text;
  v_roster public.college_roster%rowtype;
  v_dept_id uuid;
  v_dept_name text;
  v_class_id uuid;
  v_code text;
  v_course_id uuid;
  v_enrolled int := 0;
begin
  select lower(email) into v_email
  from auth.users
  where id = p_user_id;

  if v_email is null then
    return jsonb_build_object('synced', false, 'reason', 'no_email');
  end if;

  select * into v_roster
  from public.college_roster
  where lower(email) = v_email
  limit 1;

  if not found then
    return jsonb_build_object('synced', false, 'reason', 'email_not_in_roster');
  end if;

  -- Resolve department
  if v_roster.department_code is not null and length(trim(v_roster.department_code)) > 0 then
    select id, name into v_dept_id, v_dept_name
    from public.departments
    where upper(code) = upper(trim(v_roster.department_code))
    limit 1;
  end if;

  -- Resolve class/section
  if v_roster.class_code is not null and length(trim(v_roster.class_code)) > 0 then
    select id into v_class_id
    from public.classes
    where upper(code) = upper(trim(v_roster.class_code))
    limit 1;
  elsif v_dept_id is not null and v_roster.semester is not null then
    select id into v_class_id
    from public.classes
    where department_id = v_dept_id
      and semester = v_roster.semester
      and upper(section) = upper(coalesce(nullif(trim(v_roster.section), ''), 'A'))
    limit 1;
  end if;

  -- Update profile fields safely
  update public.profiles
  set
    full_name = coalesce(nullif(trim(v_roster.full_name), ''), full_name),
    roll_number = coalesce(nullif(trim(v_roster.roll_number), ''), roll_number),
    employee_id = coalesce(nullif(trim(v_roster.employee_id), ''), employee_id),
    department_id = coalesce(v_dept_id, department_id),
    department = coalesce(v_dept_name, nullif(trim(v_roster.department_code), ''), department),
    semester = coalesce(v_roster.semester, semester),
    section = coalesce(nullif(trim(v_roster.section), ''), section),
    batch_year = coalesce(v_roster.batch_year, batch_year),
    class_id = coalesce(v_class_id, class_id),
    updated_at = now()
  where id = p_user_id;

  -- Assign server-side role from college roster (never client metadata)
  insert into public.user_roles (user_id, role_key)
  values (p_user_id, v_roster.role_key)
  on conflict (user_id, role_key) do nothing;

  -- If promoted to non-student role, remove default student role only when faculty/hod/admin
  if v_roster.role_key in ('faculty', 'hod', 'admin', 'librarian', 'accountant') then
    delete from public.user_roles
    where user_id = p_user_id and role_key = 'student';
  end if;

  -- Student enrollment into class & courses
  if v_roster.role_key = 'student' then
    if v_class_id is not null then
      insert into public.class_enrollments (class_id, student_id)
      values (v_class_id, p_user_id)
      on conflict (class_id, student_id) do nothing;
    end if;

    foreach v_code in array coalesce(v_roster.course_codes, array[]::text[]) loop
      select id into v_course_id
      from public.courses
      where upper(code) = upper(trim(v_code))
      limit 1;
      if v_course_id is not null then
        insert into public.course_enrollments (course_id, student_id)
        values (v_course_id, p_user_id)
        on conflict (course_id, student_id) do nothing;
        v_enrolled := v_enrolled + 1;
      end if;
    end loop;
  end if;

  -- Faculty assignment into courses & class
  if v_roster.role_key in ('faculty', 'hod') then
    foreach v_code in array coalesce(v_roster.course_codes, array[]::text[]) loop
      select id into v_course_id
      from public.courses
      where upper(code) = upper(trim(v_code))
      limit 1;
      if v_course_id is not null then
        insert into public.faculty_assignments (faculty_id, course_id, class_id)
        values (p_user_id, v_course_id, v_class_id)
        on conflict do nothing;

        update public.courses
        set faculty_id = coalesce(faculty_id, p_user_id)
        where id = v_course_id;
        v_enrolled := v_enrolled + 1;
      end if;
    end loop;

    if v_class_id is not null and array_length(v_roster.course_codes, 1) is null then
      insert into public.faculty_assignments (faculty_id, class_id)
      values (p_user_id, v_class_id)
      on conflict do nothing;
    end if;
  end if;

  update public.college_roster
  set synced_user_id = p_user_id, synced_at = now(), updated_at = now()
  where id = v_roster.id;

  return jsonb_build_object(
    'synced', true,
    'role_key', v_roster.role_key,
    'class_id', v_class_id,
    'courses_linked', v_enrolled
  );
end;
$$;

-- Update auth trigger so Email / Google login auto-syncs from college_roster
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
  on conflict (id) do update
    set email = coalesce(public.profiles.email, excluded.email),
        avatar_url = coalesce(public.profiles.avatar_url, excluded.avatar_url);

  -- Default lowest-privilege role first (never trust client-supplied role metadata)
  insert into public.user_roles (user_id, role_key)
  values (new.id, 'student')
  on conflict (user_id, role_key) do nothing;

  -- Immediately enrich & scope if this email exists in the college roster
  perform public.sync_user_from_roster(new.id);

  return new;
end;
$$;

-- Admin bulk-sync RPC (for when college data is imported AFTER users already logged in)
create or replace function public.sync_all_roster_users()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user record;
  v_synced int := 0;
  v_res jsonb;
begin
  if not public.has_any_role(array['admin', 'hod']) then
    raise exception 'Only admins or HODs can run bulk roster sync';
  end if;

  for v_user in
    select au.id
    from auth.users au
    join public.college_roster cr on lower(cr.email) = lower(au.email)
  loop
    v_res := public.sync_user_from_roster(v_user.id);
    if coalesce((v_res ->> 'synced')::boolean, false) then
      v_synced := v_synced + 1;
    end if;
  end loop;

  return jsonb_build_object('synced_users', v_synced);
end;
$$;

-- -----------------------------------------------------------------------------
-- 3. Authorization Helper Functions for Strict Scoping
-- -----------------------------------------------------------------------------
create or replace function public.is_faculty_assigned_course(p_course_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.courses c
    where c.id = p_course_id and c.faculty_id = auth.uid()
  ) or exists (
    select 1 from public.faculty_assignments fa
    where fa.faculty_id = auth.uid() and fa.course_id = p_course_id
  );
$$;

create or replace function public.is_faculty_assigned_class(p_class_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.faculty_assignments fa
    where fa.faculty_id = auth.uid() and fa.class_id = p_class_id
  ) or exists (
    select 1 from public.courses c
    where c.class_id = p_class_id and c.faculty_id = auth.uid()
  );
$$;

create or replace function public.is_student_enrolled_course(p_course_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.course_enrollments ce
    where ce.student_id = auth.uid() and ce.course_id = p_course_id
  );
$$;

create or replace function public.is_student_in_class(p_class_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.class_enrollments ce
    where ce.student_id = auth.uid() and ce.class_id = p_class_id
  ) or exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.class_id = p_class_id
  );
$$;

-- -----------------------------------------------------------------------------
-- 4. Examination Forms & Verification Workflow
-- -----------------------------------------------------------------------------
create table if not exists public.exam_forms (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  class_id uuid references public.classes(id) on delete set null,
  department_id uuid references public.departments(id) on delete set null,
  exam_session text not null default 'May-June 2027',
  semester int not null check (semester between 1 and 12),
  course_codes text[] not null default array[]::text[],
  backlog_codes text[] not null default array[]::text[],
  declaration_accepted boolean not null default false,
  fee_receipt_ref text,
  fee_status text not null default 'pending' check (fee_status in ('pending', 'verified', 'waived')),
  attendance_percent numeric(5,2) not null default 0,
  is_eligible boolean not null default false,
  eligibility_notes text not null default '',
  status text not null default 'draft' check (status in ('draft', 'submitted', 'under_review', 'verified', 'rejected', 'hall_ticket_issued')),
  hall_ticket_number text unique,
  verification_code text unique,
  verified_by uuid references public.profiles(id) on delete set null,
  verified_at timestamptz,
  verifier_remarks text,
  submitted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (student_id, exam_session, semester)
);

-- Server-side submission RPC (computes attendance & fee eligibility safely)
create or replace function public.submit_exam_form(p_form_id uuid)
returns public.exam_forms
language plpgsql
security definer
set search_path = public
as $$
declare
  v_form public.exam_forms%rowtype;
  v_att numeric(5,2) := 0;
  v_total int := 0;
  v_pending_fees numeric := 0;
  v_notes text := '';
  v_eligible boolean := true;
begin
  select * into v_form from public.exam_forms where id = p_form_id;
  if not found then
    raise exception 'Exam form not found';
  end if;
  if v_form.student_id <> auth.uid() and not public.is_admin() then
    raise exception 'Not authorized to submit this exam form';
  end if;
  if v_form.status not in ('draft', 'rejected') then
    raise exception 'Only draft or rejected exam forms can be submitted';
  end if;
  if not v_form.declaration_accepted then
    raise exception 'Please accept the declaration before submitting';
  end if;

  select count(*),
    coalesce(round((count(*) filter (where status in ('present', 'late', 'excused'))::numeric / nullif(count(*), 0)::numeric) * 100, 2), 0)
  into v_total, v_att
  from public.attendance_records
  where student_id = v_form.student_id;

  select coalesce(sum(greatest(amount_due - amount_paid, 0)), 0)
  into v_pending_fees
  from public.fee_invoices
  where student_id = v_form.student_id and status in ('pending', 'partial', 'overdue');

  if v_total > 0 and v_att < 75 then
    v_eligible := false;
    v_notes := v_notes || format('Attendance %.1f%% is below 75%%. ', v_att);
  end if;

  if v_pending_fees > 0 then
    v_eligible := false;
    v_notes := v_notes || format('Pending fee dues: ₹%s. ', v_pending_fees);
  end if;

  if v_eligible then
    v_notes := case when v_total = 0
      then 'Submitted; awaiting attendance & fee check by Exam Cell.'
      else 'Auto-check passed: attendance & fee clearance verified.'
    end;
  end if;

  update public.exam_forms
  set
    attendance_percent = v_att,
    fee_status = case when v_pending_fees = 0 then 'verified' else 'pending' end,
    is_eligible = v_eligible,
    eligibility_notes = trim(v_notes),
    status = 'submitted',
    submitted_at = now(),
    verifier_remarks = null,
    updated_at = now()
  where id = p_form_id
  returning * into v_form;

  return v_form;
end;
$$;

-- Server-side verification RPC (Admin, HOD, or assigned Faculty)
create or replace function public.verify_exam_form(
  p_form_id uuid,
  p_status text,
  p_remarks text default null
)
returns public.exam_forms
language plpgsql
security definer
set search_path = public
as $$
declare
  v_form public.exam_forms%rowtype;
  v_ht text;
  v_code text;
begin
  if p_status not in ('under_review', 'verified', 'rejected', 'hall_ticket_issued') then
    raise exception 'Invalid verification status';
  end if;

  select * into v_form from public.exam_forms where id = p_form_id;
  if not found then
    raise exception 'Exam form not found';
  end if;

  if not (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and v_form.class_id is not null and public.is_faculty_assigned_class(v_form.class_id))
  ) then
    raise exception 'Not authorized to verify this exam form';
  end if;

  v_ht := v_form.hall_ticket_number;
  v_code := v_form.verification_code;

  if p_status in ('verified', 'hall_ticket_issued') and v_code is null then
    v_code := 'C360-EX-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));
  end if;

  if p_status = 'hall_ticket_issued' and v_ht is null then
    v_ht := 'HT-' || to_char(now(), 'YYYY') || '-' || upper(substr(replace(p_form_id::text, '-', ''), 1, 6));
  end if;

  update public.exam_forms
  set
    status = p_status,
    verified_by = auth.uid(),
    verified_at = now(),
    verifier_remarks = p_remarks,
    verification_code = v_code,
    hall_ticket_number = v_ht,
    updated_at = now()
  where id = p_form_id
  returning * into v_form;

  return v_form;
end;
$$;

-- -----------------------------------------------------------------------------
-- 5. Enable RLS & Tightened Scoping Policies
-- -----------------------------------------------------------------------------
alter table public.classes enable row level security;
alter table public.class_enrollments enable row level security;
alter table public.faculty_assignments enable row level security;
alter table public.college_roster enable row level security;
alter table public.exam_forms enable row level security;

-- Classes
drop policy if exists "classes_read_scoped" on public.classes;
create policy "classes_read_scoped" on public.classes for select to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or public.is_faculty_assigned_class(id)
    or public.is_student_in_class(id)
  );
drop policy if exists "classes_admin_manage" on public.classes;
create policy "classes_admin_manage" on public.classes for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

-- Class Enrollments
drop policy if exists "class_enrollments_read" on public.class_enrollments;
create policy "class_enrollments_read" on public.class_enrollments for select to authenticated
  using (
    student_id = auth.uid()
    or public.has_any_role(array['admin', 'hod'])
    or public.is_faculty_assigned_class(class_id)
  );
drop policy if exists "class_enrollments_admin_manage" on public.class_enrollments;
create policy "class_enrollments_admin_manage" on public.class_enrollments for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

-- Faculty Assignments
drop policy if exists "faculty_assignments_read" on public.faculty_assignments;
create policy "faculty_assignments_read" on public.faculty_assignments for select to authenticated
  using (faculty_id = auth.uid() or public.has_any_role(array['admin', 'hod']));
drop policy if exists "faculty_assignments_admin_manage" on public.faculty_assignments;
create policy "faculty_assignments_admin_manage" on public.faculty_assignments for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

-- College Roster (Admin/HOD only)
drop policy if exists "college_roster_admin_all" on public.college_roster;
create policy "college_roster_admin_all" on public.college_roster for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

-- Tighten Faculty & Student Policies on Existing Academic Tables
drop policy if exists "attendance_read_own_or_staff" on public.attendance_records;
create policy "attendance_read_own_or_staff" on public.attendance_records for select to authenticated
  using (
    student_id = auth.uid()
    or public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and public.is_faculty_assigned_course(course_id))
  );

drop policy if exists "attendance_staff_admin_write" on public.attendance_records;
create policy "attendance_staff_admin_write" on public.attendance_records for all to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and public.is_faculty_assigned_course(course_id))
  )
  with check (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and public.is_faculty_assigned_course(course_id))
  );

drop policy if exists "assignments_read_auth" on public.assignments;
create policy "assignments_read_auth" on public.assignments for select to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and public.is_faculty_assigned_course(course_id))
    or public.is_student_enrolled_course(course_id)
    or (class_id is not null and public.is_student_in_class(class_id))
  );

drop policy if exists "assignments_faculty_admin_write" on public.assignments;
create policy "assignments_faculty_admin_write" on public.assignments for all to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and public.is_faculty_assigned_course(course_id))
  )
  with check (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and public.is_faculty_assigned_course(course_id))
  );

drop policy if exists "quizzes_read_auth" on public.quizzes;
create policy "quizzes_read_auth" on public.quizzes for select to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and (course_id is not null and public.is_faculty_assigned_course(course_id)))
    or (is_published = true and (
      (course_id is not null and public.is_student_enrolled_course(course_id))
      or (class_id is not null and public.is_student_in_class(class_id))
      or (course_id is null and class_id is null)
    ))
  );

drop policy if exists "quizzes_staff_admin_all" on public.quizzes;
create policy "quizzes_staff_admin_all" on public.quizzes for all to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and course_id is not null and public.is_faculty_assigned_course(course_id))
  )
  with check (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and course_id is not null and public.is_faculty_assigned_course(course_id))
  );

drop policy if exists "notices_read_targeted" on public.notices;
create policy "notices_read_targeted" on public.notices for select to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or published_by = auth.uid()
    or (
      exists (
        select 1 from public.user_roles ur
        where ur.user_id = auth.uid() and ur.role_key = any(notices.target_roles)
      )
      and (
        (target_class_id is null and target_course_id is null and target_department_id is null and target_department is null and target_semester is null)
        or (target_class_id is not null and (public.is_student_in_class(target_class_id) or public.is_faculty_assigned_class(target_class_id)))
        or (target_course_id is not null and (public.is_student_enrolled_course(target_course_id) or public.is_faculty_assigned_course(target_course_id)))
        or (target_department_id is not null and exists (select 1 from public.profiles p where p.id = auth.uid() and p.department_id = target_department_id))
        or (target_department is not null and exists (select 1 from public.profiles p where p.id = auth.uid() and lower(p.department) = lower(target_department)))
      )
    )
  );

drop policy if exists "notices_faculty_admin_write" on public.notices;
create policy "notices_faculty_admin_write" on public.notices for all to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (
      public.has_role('faculty')
      and published_by = auth.uid()
      and (
        (target_class_id is not null and public.is_faculty_assigned_class(target_class_id))
        or (target_course_id is not null and public.is_faculty_assigned_course(target_course_id))
      )
    )
  )
  with check (
    public.has_any_role(array['admin', 'hod'])
    or (
      public.has_role('faculty')
      and (
        (target_class_id is not null and public.is_faculty_assigned_class(target_class_id))
        or (target_course_id is not null and public.is_faculty_assigned_course(target_course_id))
      )
    )
  );

-- Exam Forms RLS (students cannot self-verify or issue hall tickets)
drop policy if exists "exam_forms_read" on public.exam_forms;
create policy "exam_forms_read" on public.exam_forms for select to authenticated
  using (
    student_id = auth.uid()
    or public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and class_id is not null and public.is_faculty_assigned_class(class_id))
  );

drop policy if exists "exam_forms_student_insert" on public.exam_forms;
create policy "exam_forms_student_insert" on public.exam_forms for insert to authenticated
  with check (student_id = auth.uid() and status = 'draft');

drop policy if exists "exam_forms_student_update" on public.exam_forms;
create policy "exam_forms_student_update" on public.exam_forms for update to authenticated
  using (student_id = auth.uid() and status in ('draft', 'rejected'))
  with check (student_id = auth.uid() and status in ('draft', 'rejected'));

drop policy if exists "exam_forms_admin_all" on public.exam_forms;
create policy "exam_forms_admin_all" on public.exam_forms for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

-- Triggers for updated_at on new tables
do $$
declare
  t text;
begin
  foreach t in array array['classes', 'college_roster', 'exam_forms'] loop
    execute format('drop trigger if exists trg_%I_updated_at on public.%I;', t, t);
    execute format(
      'create trigger trg_%I_updated_at before update on public.%I for each row execute function public.set_updated_at();',
      t, t
    );
  end loop;
end $$;

-- Helpful indexes
create index if not exists idx_class_enrollments_student on public.class_enrollments(student_id);
create index if not exists idx_faculty_assignments_faculty on public.faculty_assignments(faculty_id);
create index if not exists idx_exam_forms_student_status on public.exam_forms(student_id, status);
create index if not exists idx_exam_forms_class_status on public.exam_forms(class_id, status);

-- Realtime publication for instant updates
do $$
declare
  tbl text;
begin
  foreach tbl in array array['classes', 'faculty_assignments', 'exam_forms'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = tbl
    ) then
      execute format('alter publication supabase_realtime add table public.%I', tbl);
    end if;
  end loop;
end $$;
