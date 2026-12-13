-- Keep the PostgREST admin-check RPC, but make the exposed wrapper invoker-safe.
-- The privileged helper remains in the private schema and is callable only by authenticated users.
create or replace function public.is_goconnect_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select private.is_goconnect_admin();
$$;

revoke all on function public.is_goconnect_admin() from public, anon;
grant execute on function public.is_goconnect_admin() to authenticated;
