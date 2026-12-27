-- =============================================================================
-- 0002: Quizzes table & Supabase Realtime publication for instant updates
-- =============================================================================

create table if not exists public.quizzes (
  id uuid primary key default gen_random_uuid(),
  course_id uuid references public.courses(id) on delete set null,
  course_code text not null default 'GEN',
  title text not null,
  description text not null default '',
  question_count int not null default 10 check (question_count > 0),
  time_limit_minutes int not null default 20 check (time_limit_minutes > 0),
  max_score numeric(6,2) not null default 20 check (max_score > 0),
  due_at timestamptz not null default (now() + interval '3 days'),
  is_published boolean not null default true,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

alter table public.quizzes enable row level security;

drop policy if exists "quizzes_read_auth" on public.quizzes;
create policy "quizzes_read_auth" on public.quizzes
  for select to authenticated
  using (is_published = true or public.is_admin() or public.has_role('faculty') or public.has_role('hod'));

drop policy if exists "quizzes_staff_admin_all" on public.quizzes;
create policy "quizzes_staff_admin_all" on public.quizzes
  for all to authenticated
  using (public.is_admin() or public.has_role('faculty') or public.has_role('hod'))
  with check (public.is_admin() or public.has_role('faculty') or public.has_role('hod'));

do $$
declare
  tbl text;
begin
  foreach tbl in array array['assignments', 'quizzes', 'attendance_records', 'support_tickets'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = tbl
    ) then
      execute format('alter publication supabase_realtime add table public.%I', tbl);
    end if;
  end loop;
end $$;
