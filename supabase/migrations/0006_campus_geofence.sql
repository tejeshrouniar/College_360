-- =============================================================================
-- 0006: Campus Geofence (Google Maps Location & 1 km Faculty Check-In Enforcement)
-- =============================================================================

alter table public.staff_attendance
  add column if not exists check_in_lat double precision,
  add column if not exists check_in_lng double precision,
  add column if not exists distance_meters numeric(10,2);

-- Seed default geofence setting (Admin pastes Google Maps link in Admin Console)
insert into public.app_settings (key, value_json, description, is_public)
values (
  'campus_geofence',
  jsonb_build_object(
    'enabled', false,
    'campus_name', 'Main Campus',
    'maps_url', '',
    'latitude', null,
    'longitude', null,
    'radius_meters', 1000
  ),
  'Campus location geofence for faculty/staff attendance check-in (default 1 km radius).',
  true
) on conflict (key) do nothing;

-- Server-side Haversine distance formula (meters)
create or replace function public.haversine_distance_meters(
  lat1 double precision,
  lon1 double precision,
  lat2 double precision,
  lon2 double precision
)
returns double precision
language sql
immutable
as $$
  select 6371000.0 * 2.0 * asin(
    sqrt(
      power(sin(radians(lat2 - lat1) / 2.0), 2) +
      cos(radians(lat1)) * cos(radians(lat2)) *
      power(sin(radians(lon2 - lon1) / 2.0), 2)
    )
  );
$$;

-- Server-enforced geofenced faculty/staff check-in RPC
-- Rejects check-in if geofence is enabled and user is outside campus radius.
create or replace function public.staff_check_in_geofenced(
  p_lat double precision default null,
  p_lng double precision default null,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_cfg jsonb;
  v_enabled boolean := false;
  v_c_lat double precision;
  v_c_lng double precision;
  v_radius double precision := 1000;
  v_dist double precision := null;
  v_status text := 'present';
  v_now timestamptz := now();
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if not public.has_any_role(array['faculty', 'hod', 'admin', 'librarian', 'accountant']) then
    raise exception 'Only faculty or staff can check in here';
  end if;

  select value_json into v_cfg
  from public.app_settings
  where key = 'campus_geofence';

  if v_cfg is not null then
    v_enabled := coalesce((v_cfg ->> 'enabled')::boolean, false);
    v_radius := coalesce((v_cfg ->> 'radius_meters')::double precision, 1000);
    if v_cfg ->> 'latitude' is not null and v_cfg ->> 'longitude' is not null then
      v_c_lat := (v_cfg ->> 'latitude')::double precision;
      v_c_lng := (v_cfg ->> 'longitude')::double precision;
    end if;
  end if;

  if v_enabled and v_c_lat is not null and v_c_lng is not null then
    if p_lat is null or p_lng is null then
      raise exception 'Location permission is required to check in within campus range.';
    end if;
    v_dist := public.haversine_distance_meters(p_lat, p_lng, v_c_lat, v_c_lng);
    if v_dist > v_radius then
      raise exception 'Outside campus range: you are % away (allowed: %).',
        case when v_dist >= 1000
          then format('%s km', round((v_dist / 1000.0)::numeric, 2))
          else format('%s m', round(v_dist::numeric, 0))
        end,
        case when v_radius >= 1000
          then format('%s km', round((v_radius / 1000.0)::numeric, 2))
          else format('%s m', round(v_radius::numeric, 0))
        end;
    end if;
  elsif p_lat is not null and p_lng is not null and v_c_lat is not null and v_c_lng is not null then
    v_dist := public.haversine_distance_meters(p_lat, p_lng, v_c_lat, v_c_lng);
  end if;

  insert into public.staff_attendance (
    staff_id, attendance_date, check_in_at, status, method,
    check_in_lat, check_in_lng, distance_meters, notes
  ) values (
    v_uid, current_date, v_now, v_status, 'self_checkin',
    p_lat, p_lng, v_dist, p_notes
  )
  on conflict (staff_id, attendance_date) do update
    set check_in_at = coalesce(public.staff_attendance.check_in_at, excluded.check_in_at),
        check_in_lat = coalesce(excluded.check_in_lat, public.staff_attendance.check_in_lat),
        check_in_lng = coalesce(excluded.check_in_lng, public.staff_attendance.check_in_lng),
        distance_meters = coalesce(excluded.distance_meters, public.staff_attendance.distance_meters),
        updated_at = now();

  return jsonb_build_object(
    'checked_in', true,
    'check_in_at', v_now,
    'distance_meters', round(coalesce(v_dist, 0)::numeric, 1),
    'radius_meters', v_radius,
    'geofence_enforced', (v_enabled and v_c_lat is not null and v_c_lng is not null)
  );
end;
$$;

revoke execute on function public.staff_check_in_geofenced(double precision, double precision, text) from public, anon;
grant execute on function public.staff_check_in_geofenced(double precision, double precision, text) to authenticated;
