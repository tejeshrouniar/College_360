-- =============================================================================
-- 0005: Faculty / Staff Attendance Tracking & Role-Specific Module Cleanup
-- =============================================================================

-- 1. Staff / Faculty Attendance Table
create table if not exists public.staff_attendance (
  id uuid primary key default gen_random_uuid(),
  staff_id uuid not null references public.profiles(id) on delete cascade,
  attendance_date date not null default current_date,
  check_in_at timestamptz,
  check_out_at timestamptz,
  status text not null default 'present'
    check (status in ('present', 'late', 'half_day', 'on_leave', 'absent')),
  method text not null default 'self_checkin'
    check (method in ('self_checkin', 'manual', 'qr')),
  notes text,
  recorded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (staff_id, attendance_date)
);

alter table public.staff_attendance enable row level security;

drop policy if exists "staff_attendance_read" on public.staff_attendance;
create policy "staff_attendance_read" on public.staff_attendance
  for select to authenticated
  using (
    staff_id = auth.uid()
    or public.has_any_role(array['admin', 'hod'])
  );

drop policy if exists "staff_attendance_self_checkin" on public.staff_attendance;
create policy "staff_attendance_self_checkin" on public.staff_attendance
  for insert to authenticated
  with check (
    staff_id = auth.uid()
    and public.has_any_role(array['faculty', 'hod', 'admin', 'librarian', 'accountant'])
  );

drop policy if exists "staff_attendance_self_checkout" on public.staff_attendance;
create policy "staff_attendance_self_checkout" on public.staff_attendance
  for update to authenticated
  using (
    staff_id = auth.uid()
    and attendance_date = current_date
  )
  with check (
    staff_id = auth.uid()
    and attendance_date = current_date
  );

drop policy if exists "staff_attendance_admin_manage" on public.staff_attendance;
create policy "staff_attendance_admin_manage" on public.staff_attendance
  for all to authenticated
  using (public.has_any_role(array['admin', 'hod']))
  with check (public.has_any_role(array['admin', 'hod']));

drop trigger if exists trg_staff_attendance_updated_at on public.staff_attendance;
create trigger trg_staff_attendance_updated_at
  before update on public.staff_attendance
  for each row execute function public.set_updated_at();

create index if not exists idx_staff_attendance_date
  on public.staff_attendance(attendance_date desc, staff_id);

-- 2. Register `staff_attendance` module & clean up student-only clutter from Faculty/Admin
insert into public.app_modules (
  module_key, title, subtitle, icon_name, color_token, module_type, category, sort_order, is_enabled, is_system
) values (
  'staff_attendance',
  'Staff Attendance',
  'Faculty check-in, check-out & attendance log',
  'badge',
  'forest',
  'native',
  'academics',
  28,
  true,
  true
) on conflict (module_key) do nothing;

insert into public.module_role_access (module_id, role_key, can_view, can_manage)
select m.id, r.key, true, (r.key in ('admin', 'hod'))
from public.app_modules m
cross join (values ('faculty'), ('hod'), ('admin')) as r(key)
where m.module_key = 'staff_attendance'
on conflict (module_id, role_key) do nothing;

-- Remove student-only modules from faculty role so faculty dashboard stays uncluttered
delete from public.module_role_access mra
using public.app_modules m
where mra.module_id = m.id
  and mra.role_key = 'faculty'
  and m.module_key in ('fees', 'attendance', 'feedback');

-- 3. Enable Realtime on staff_attendance
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'staff_attendance'
  ) then
    alter publication supabase_realtime add table public.staff_attendance;
  end if;
end $$;
