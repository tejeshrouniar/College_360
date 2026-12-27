-- =============================================================================
-- 0004: Tamper-Proof Audit Log (Append-Only) & Uptime Health Check RPC
-- =============================================================================

-- Prevent UPDATE or DELETE on audit_logs so audit history cannot be altered
create or replace function public.prevent_audit_log_mutation()
returns trigger
language plpgsql
as $$
begin
  raise exception 'audit_logs is append-only and cannot be modified or deleted';
end;
$$;

drop trigger if exists trg_audit_logs_immutable on public.audit_logs;
create trigger trg_audit_logs_immutable
  before update or delete on public.audit_logs
  for each row execute function public.prevent_audit_log_mutation();

-- Lightweight health-check RPC for uptime monitors & diagnostics
create or replace function public.app_health_check()
returns jsonb
language sql
stable
set search_path = public
as $$
  select jsonb_build_object(
    'status', 'ok',
    'service', 'college_360',
    'schema_version', '0004',
    'timestamp', now()
  );
$$;

grant execute on function public.app_health_check() to anon, authenticated;
