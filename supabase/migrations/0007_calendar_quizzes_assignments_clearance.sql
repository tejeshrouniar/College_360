-- =============================================================================
-- 0007: Academic Calendar (Holidays & Exam Dates), Student Work Clearance,
--       Admin-Only Exam Verification, Quiz Questions/Attempts, & Assignment Types
-- =============================================================================

-- 1. Academic Calendar (Holidays & Exam Dates) — Admin manages, ALL roles read
create table if not exists public.academic_calendar (
  id uuid primary key default gen_random_uuid(),
  entry_type text not null check (entry_type in ('holiday', 'exam_date')),
  title text not null,
  description text not null default '',
  event_date date not null,
  end_date date,
  semester int check (semester is null or semester between 1 and 12),
  department text,
  academic_year text not null default '2026-27',
  is_published boolean not null default true,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.academic_calendar enable row level security;

drop policy if exists "academic_calendar_read_all" on public.academic_calendar;
create policy "academic_calendar_read_all" on public.academic_calendar
  for select to authenticated
  using (is_published = true or public.has_any_role(array['admin', 'hod']));

drop policy if exists "academic_calendar_admin_manage" on public.academic_calendar;
create policy "academic_calendar_admin_manage" on public.academic_calendar
  for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

drop trigger if exists trg_academic_calendar_updated_at on public.academic_calendar;
create trigger trg_academic_calendar_updated_at
  before update on public.academic_calendar
  for each row execute function public.set_updated_at();

create index if not exists idx_academic_calendar_date
  on public.academic_calendar(entry_type, event_date);

-- 2. Faculty Student Work Clearance (replaces exam verification for faculty)
create table if not exists public.student_clearances (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  course_id uuid references public.courses(id) on delete cascade,
  class_id uuid references public.classes(id) on delete cascade,
  faculty_id uuid references public.profiles(id) on delete set null,
  work_completed boolean not null default false,
  remarks text,
  updated_at timestamptz not null default now(),
  unique (student_id, course_id)
);

alter table public.student_clearances enable row level security;

drop policy if exists "student_clearances_read" on public.student_clearances;
create policy "student_clearances_read" on public.student_clearances
  for select to authenticated
  using (
    student_id = auth.uid()
    or public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and course_id is not null and public.is_faculty_assigned_course(course_id))
  );

drop policy if exists "student_clearances_faculty_write" on public.student_clearances;
create policy "student_clearances_faculty_write" on public.student_clearances
  for all to authenticated
  using (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and course_id is not null and public.is_faculty_assigned_course(course_id))
  )
  with check (
    public.has_any_role(array['admin', 'hod'])
    or (public.has_role('faculty') and course_id is not null and public.is_faculty_assigned_course(course_id))
  );

-- 3. Restrict Exam Form Verification strictly to Admin / HOD (NOT Faculty)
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

  if not public.has_any_role(array['admin', 'hod']) then
    raise exception 'Only Admin or HOD can verify exam forms and issue hall tickets.';
  end if;

  select * into v_form from public.exam_forms where id = p_form_id;
  if not found then
    raise exception 'Exam form not found';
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

revoke execute on function public.verify_exam_form(uuid, text, text) from public, anon;
grant execute on function public.verify_exam_form(uuid, text, text) to authenticated;

drop policy if exists "exam_forms_read" on public.exam_forms;
create policy "exam_forms_read" on public.exam_forms for select to authenticated
  using (student_id = auth.uid() or public.has_any_role(array['admin', 'hod']));

-- 4. Google-Form-Style Quiz Questions & Student Attempts
create table if not exists public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  question_text text not null,
  question_type text not null default 'mcq'
    check (question_type in ('mcq', 'true_false', 'short_answer')),
  options_json jsonb not null default '[]'::jsonb,
  correct_answer text,
  points numeric(6,2) not null default 1 check (points >= 0),
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  answers_json jsonb not null default '{}'::jsonb,
  auto_score numeric(6,2) not null default 0,
  max_score numeric(6,2) not null default 0,
  submitted_at timestamptz not null default now(),
  unique (quiz_id, student_id)
);

alter table public.quiz_questions enable row level security;
alter table public.quiz_attempts enable row level security;

drop policy if exists "quiz_questions_read" on public.quiz_questions;
create policy "quiz_questions_read" on public.quiz_questions
  for select to authenticated using (true);

drop policy if exists "quiz_questions_faculty_write" on public.quiz_questions;
create policy "quiz_questions_faculty_write" on public.quiz_questions
  for all to authenticated
  using (public.has_role('faculty'))
  with check (public.has_role('faculty'));

drop policy if exists "quiz_attempts_read" on public.quiz_attempts;
create policy "quiz_attempts_read" on public.quiz_attempts
  for select to authenticated
  using (student_id = auth.uid() or public.has_any_role(array['faculty', 'hod']));

drop policy if exists "quiz_attempts_student_insert" on public.quiz_attempts;
create policy "quiz_attempts_student_insert" on public.quiz_attempts
  for insert to authenticated
  with check (student_id = auth.uid() and public.has_role('student'));

-- 5. Assignment Submission Format Column (`pdf` | `image` | `ppt` | `written` | `any`)
alter table public.assignments
  add column if not exists allowed_submission_type text not null default 'any'
  check (allowed_submission_type in ('pdf', 'image', 'ppt', 'written', 'any'));

alter table public.assignment_submissions
  add column if not exists submission_type text default 'written',
  add column if not exists file_name text;

-- 6. Module Registry: add `academic_calendar` for all 3 roles; restrict `faculty_attendance` to faculty
insert into public.app_modules (
  module_key, title, subtitle, icon_name, color_token, module_type, category, sort_order, is_enabled, is_system
) values (
  'academic_calendar',
  'Holidays & Exam Dates',
  'Official holiday calendar & semester exam dates',
  'event',
  'burgundy',
  'native',
  'campus',
  35,
  true,
  true
) on conflict (module_key) do nothing;

insert into public.module_role_access (module_id, role_key, can_view, can_manage)
select m.id, r.key, true, (r.key in ('admin', 'hod'))
from public.app_modules m
cross join (values ('student'), ('faculty'), ('hod'), ('admin')) as r(key)
where m.module_key = 'academic_calendar'
on conflict (module_id, role_key) do nothing;

delete from public.module_role_access mra
using public.app_modules m
where mra.module_id = m.id
  and mra.role_key = 'admin'
  and m.module_key = 'faculty_attendance';

-- 7. Realtime publication
do $$
declare
  tbl text;
begin
  foreach tbl in array array['academic_calendar', 'student_clearances', 'quiz_questions', 'quiz_attempts'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = tbl
    ) then
      execute format('alter publication supabase_realtime add table public.%I', tbl);
    end if;
  end loop;
end $$;
