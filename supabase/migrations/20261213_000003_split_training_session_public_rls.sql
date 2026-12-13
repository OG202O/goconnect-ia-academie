-- Split public and authenticated session visibility.
-- Anonymous visitors can read active sessions without executing a private admin helper.
drop policy if exists "Public can view active training sessions" on public.training_sessions;
drop policy if exists "Visitors can view active training sessions" on public.training_sessions;
create policy "Visitors can view active training sessions"
on public.training_sessions
for select
to anon
using (is_active = true);

drop policy if exists "Authenticated users can view active sessions and admins can view all" on public.training_sessions;
create policy "Authenticated users can view active sessions and admins can view all"
on public.training_sessions
for select
to authenticated
using (is_active = true or (select private.is_goconnect_admin()));

-- Keep private schema unavailable to anon; only authenticated admins need this helper.
revoke execute on function private.is_goconnect_admin() from anon;
grant usage on schema private to authenticated;
grant execute on function private.is_goconnect_admin() to authenticated;
