-- The public registration RPC validates and inserts one constrained registration.
-- SECURITY INVOKER keeps table grants and RLS in force for anon/authenticated callers.
alter function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, text, boolean, boolean, text
) security invoker;

-- Retire the legacy full_name-only RPC; new clients must submit first/last name and payment declaration.
revoke all on function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, boolean, text
) from public, anon, authenticated;

grant insert (
  session_id, full_name, first_name, last_name, email, whatsapp,
  city, age_range, profession, ai_level, goal, consent, payment_declared
) on public.registrations to anon, authenticated;

revoke all on function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, text, boolean, boolean, text
) from public;
grant execute on function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, text, boolean, boolean, text
) to anon, authenticated;

notify pgrst, 'reload schema';
