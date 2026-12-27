-- =============================================================================
-- College 360 — Idempotent Seed Script
-- File: supabase/seed.sql
-- Safe to run multiple times on any fresh or migrated Supabase project.
-- =============================================================================

-- 1. Core + Extra Roles
insert into public.roles (key, display_name, description, is_system) values
  ('student',    'Student',    'Default student access to academics, fees, and campus life', true),
  ('faculty',    'Faculty',    'Teaching staff: attendance, assignments, resources, and notices', true),
  ('admin',      'Admin',      'Full console access including dynamic modules and roles', true),
  ('hod',        'HOD',        'Head of Department: department courses, notices, and reports', false),
  ('librarian',  'Librarian',  'Manages library loans and overdue reminders', false),
  ('accountant', 'Accountant', 'Manages fee invoices, payments, and receipts', false)
on conflict (key) do update set
  display_name = excluded.display_name,
  description = excluded.description;

-- 2. Default App Settings (Branding & Academic Rules)
insert into public.app_settings (key, value_json, description, is_public) values
  ('college_name', '"College 360"'::jsonb, 'Displayed institution name', true),
  ('academic_term', '"2026–27 · Semester 5"'::jsonb, 'Current active semester label', true),
  ('attendance_threshold', '75'::jsonb, 'Minimum required attendance percentage', true),
  ('brand_palette', '{"primary":"#6D1A36","dark":"#461022","gold":"#B8862D"}'::jsonb, 'Primary Burgundy theme tokens', true),
  ('support_email', '"helpdesk@college360.edu"'::jsonb, 'Campus support contact email', true)
on conflict (key) do update set
  value_json = excluded.value_json,
  description = excluded.description;

-- 3. Feature Flags (Flip live without shipping an app update)
insert into public.feature_flags (key, enabled, description, rollout_roles) values
  ('ai_assistant', true, 'Campus AI FAQ & Assistant chat', array['student', 'faculty', 'admin']),
  ('qr_attendance', true, 'QR-based classroom attendance check-in', array['student', 'faculty', 'admin']),
  ('online_fee_payments', false, 'Enable live payment gateway checkout', array['admin']),
  ('dark_mode', false, 'Burgundy dark theme preview toggle', array['admin'])
on conflict (key) do update set
  description = excluded.description;

-- 4. Dynamic App Modules (Admin can toggle, reorder, edit, or add more in-app)
insert into public.app_modules
  (module_key, title, subtitle, icon_name, color_token, module_type, category, config_json, sort_order, is_enabled, is_system)
values
  ('timetable',    'Timetable',         'Today''s classes, rooms & rotating weeks', 'calendar_today', 'burgundy', 'native', 'academics', '{}'::jsonb, 10, true, true),
  ('attendance',   'Attendance',        'Track %, safe skips & 75% recovery',       'fact_check',     'forest',   'native', 'academics', '{"min_percent":75}'::jsonb, 20, true, true),
  ('fees',         'Fees & Receipts',   'View dues, payment history & receipts',    'payments',       'gold',     'native', 'services',  '{}'::jsonb, 30, true, true),
  ('notices',      'Notices',           'Pinned circulars & department updates',    'campaign',       'burgundy', 'native', 'campus',    '{}'::jsonb, 40, true, true),
  ('assignments',  'Assignments',       'Upcoming deadlines & study uploads',       'assignment',     'navy',     'native', 'academics', '{}'::jsonb, 50, true, false),
  ('exams',        'Exams & GPA',       'Schedules, hall tickets & grades',         'school',         'burgundy', 'native', 'academics', '{}'::jsonb, 60, true, false),
  ('digital_id',   'Digital ID',        'Offline QR student & faculty pass',        'badge',          'burgundy', 'native', 'services',  '{}'::jsonb, 70, true, true),
  ('tickets',      'Support Tickets',   'Track campus issues & follow-ups',         'support_agent',  'gold',     'native', 'services',  '{}'::jsonb, 80, true, false),
  ('events',       'Campus Events',     'Clubs, workshops, fests & RSVPs',          'event',          'forest',   'native', 'campus',    '{}'::jsonb, 90, true, false),
  ('library',      'Library',           'Borrowed books, due dates & fines',        'menu_book',      'slate',    'native', 'campus',    '{}'::jsonb, 100, true, false),
  ('bus_routes',   'Bus Timings',       'Campus shuttle routes & stops',            'directions_bus', 'navy',     'custom_card', 'campus',
    '{"quote":"Arrive 5 minutes early at your pickup stop for morning routes.","items":[{"title":"Route A — Main Gate","detail":"07:45 AM · Every 30 min"},{"title":"Route B — Hostel Block","detail":"08:00 AM · Direct to Academic Block"},{"title":"Route C — Railway Station","detail":"07:30 AM · Morning & 05:15 PM return"}]}'::jsonb,
    110, true, false),
  ('ai_assistant', 'Campus Assistant',  'Quick answers about rules & schedules',    'auto_awesome',   'burgundy', 'native', 'services',  '{}'::jsonb, 120, true, false),
  ('directory',    'Campus Directory',  'Contacts, helplines & settings',           'contacts',       'slate',    'native', 'services',  '{}'::jsonb, 130, true, true),
  ('module_manager','Module Manager',   'Add, remove, reorder & role-gate modules', 'tune',           'burgundy', 'native', 'admin',     '{}'::jsonb, 200, true, true)
on conflict (module_key) do update set
  title = excluded.title,
  subtitle = excluded.subtitle,
  icon_name = excluded.icon_name,
  color_token = excluded.color_token,
  module_type = excluded.module_type,
  category = excluded.category,
  sort_order = excluded.sort_order;

-- 5. Module Role Access Matrix
do $$
declare
  m record;
begin
  for m in select id, module_key, category from public.app_modules loop
    -- Admin always has view + manage access
    insert into public.module_role_access (module_id, role_key, can_view, can_manage)
    values (m.id, 'admin', true, true)
    on conflict (module_id, role_key) do nothing;

    if m.category <> 'admin' then
      insert into public.module_role_access (module_id, role_key, can_view, can_manage)
      values (m.id, 'student', true, false)
      on conflict (module_id, role_key) do nothing;

      insert into public.module_role_access (module_id, role_key, can_view, can_manage)
      values (m.id, 'faculty', true, m.module_key in ('attendance', 'assignments', 'notices', 'exams', 'tickets', 'events'))
      on conflict (module_id, role_key) do nothing;

      insert into public.module_role_access (module_id, role_key, can_view, can_manage)
      values (m.id, 'hod', true, m.category in ('academics', 'campus'))
      on conflict (module_id, role_key) do nothing;
    end if;

    if m.module_key in ('fees', 'notices', 'digital_id', 'directory') then
      insert into public.module_role_access (module_id, role_key, can_view, can_manage)
      values (m.id, 'accountant', true, m.module_key = 'fees')
      on conflict (module_id, role_key) do nothing;
    end if;

    if m.module_key in ('library', 'notices', 'digital_id', 'directory') then
      insert into public.module_role_access (module_id, role_key, can_view, can_manage)
      values (m.id, 'librarian', true, m.module_key = 'library')
      on conflict (module_id, role_key) do nothing;
    end if;
  end loop;
end;
$$;

-- 6. Starter Departments (Safe to rename/delete in Admin)
insert into public.departments (code, name, description, head_name) values
  ('CSE', 'Computer Science & Engineering', 'Core CS, AI, and Software Systems', 'Dr. A. Verma'),
  ('ECE', 'Electronics & Communication',    'VLSI, Embedded & Communication',    'Dr. R. Nair'),
  ('ME',  'Mechanical Engineering',         'Design, Thermal & Manufacturing',   'Dr. S. Kulkarni'),
  ('MBA', 'Business Administration',        'Management, Finance & Analytics',   'Dr. P. Mehta')
on conflict (code) do nothing;

-- 7. Starter Bus Routes
insert into public.bus_routes (route_code, title, driver_name, stops_json) values
  ('R1', 'Main Gate ↔ Academic Block', 'Mr. Mahesh', '["Main Gate (07:45)", "Central Library (07:52)", "Academic Block A (08:00)"]'::jsonb),
  ('R2', 'Hostels ↔ Campus Center',    'Mr. Suresh', '["Boys Hostel (07:50)", "Girls Hostel (07:55)", "Main Canteen (08:05)"]'::jsonb)
on conflict (route_code) do nothing;
