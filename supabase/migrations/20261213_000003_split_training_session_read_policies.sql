-- Keep public session reads separate from authenticated admin checks.
-- This prevents the anon role from evaluating the private admin helper.
drop policy if exists "Public can view active training sessions" on public.training_sessions;
drop policy if exists "Authenticated users can view active sessions and admins can vie" on public.training_sessions;
drop policy if exists "Visitors can view active training sessions" on public.training_sessions;

create policy "Visitors can view active training sessions"
on public.training_sessions
for select
to anon
using (is_active = true);

create policy "Authenticated users can view active sessions and admins can view all"
on public.training_sessions
for select
to authenticated
using (is_active = true or (select private.is_goconnect_admin()));

-- The private helper must remain inaccessible to anon. Authenticated users
-- need it for the admin RLS policies; anon visitors use only the policy above.
revoke execute on function private.is_goconnect_admin() from public, anon;
grant execute on function private.is_goconnect_admin() to authenticated;
