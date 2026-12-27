-- =============================================================================
-- 0008: Free-Tier Storage Limits (1 GB Friendly) & Auto-Delete Cleanup System
-- =============================================================================

-- 1. Create / update College 360 storage buckets with strict size & MIME caps
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp']),
  ('assignments', 'assignments', false, 10485760, array[
    'application/pdf',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'image/jpeg', 'image/png', 'image/webp'
  ]),
  ('study-materials', 'study-materials', false, 10485760, array[
    'application/pdf',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'image/jpeg', 'image/png', 'image/webp'
  ]),
  ('notices', 'notices', false, 5242880, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']),
  ('receipts', 'receipts', false, 2097152, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- 2. Live storage usage summary RPC (for Admin Console vs 1 GB Free tier)
create or replace function public.get_storage_usage_summary()
returns jsonb
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_bytes bigint := 0;
  v_count bigint := 0;
begin
  if not public.has_any_role(array['admin', 'hod']) then
    raise exception 'Only Admin or HOD can view storage usage.';
  end if;

  select
    coalesce(sum(coalesce((metadata ->> 'size')::bigint, 0)), 0),
    count(*)
  into v_bytes, v_count
  from storage.objects
  where bucket_id in ('avatars', 'assignments', 'study-materials', 'notices', 'receipts');

  return jsonb_build_object(
    'file_count', v_count,
    'used_bytes', v_bytes,
    'used_mb', round((v_bytes / 1048576.0)::numeric, 2),
    'limit_mb', 1024
  );
end;
$$;

-- 3. Auto-delete expired assignment & notice files after retention (default 180 days / 1 sem)
-- Preserves student grades & scores while freeing up storage!
create or replace function public.cleanup_expired_storage_records(
  p_retention_days int default 180
)
returns jsonb
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_cutoff timestamptz := now() - make_interval(days => greatest(p_retention_days, 30));
  v_deleted_files int := 0;
  v_cleared_refs int := 0;
begin
  -- Allow either Admin/HOD or server cron (where auth.uid() is null)
  if auth.uid() is not null and not public.has_any_role(array['admin', 'hod']) then
    raise exception 'Only Admin or HOD can run storage cleanup.';
  end if;

  with deleted as (
    delete from storage.objects
    where bucket_id in ('assignments', 'notices')
      and created_at < v_cutoff
    returning id
  )
  select count(*) into v_deleted_files from deleted;

  with cleared as (
    update public.assignment_submissions
    set file_url = null, file_name = null
    where submitted_at < v_cutoff and file_url is not null
    returning id
  )
  select count(*) into v_cleared_refs from cleared;

  return jsonb_build_object(
    'deleted_files', v_deleted_files,
    'cleared_submission_refs', v_cleared_refs,
    'retention_days', greatest(p_retention_days, 30),
    'cutoff', v_cutoff
  );
end;
$$;

revoke execute on function public.get_storage_usage_summary() from public, anon;
grant execute on function public.get_storage_usage_summary() to authenticated;
revoke execute on function public.cleanup_expired_storage_records(int) from public, anon;
grant execute on function public.cleanup_expired_storage_records(int) to authenticated;

-- 4. Best-effort monthly pg_cron schedule (runs on the 1st of each month at 03:00 UTC)
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule(
      'college360-semester-storage-cleanup',
      '0 3 1 * *',
      'select public.cleanup_expired_storage_records(180);'
    );
  end if;
exception when others then
  -- Safe no-op if pg_cron is not enabled on this project
  null;
end $$;
