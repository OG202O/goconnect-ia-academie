-- Add participant name fields and a self-reported payment declaration.
-- Existing registrations remain intact; their new fields are NULL.

alter table public.registrations
  add column if not exists first_name varchar(80),
  add column if not exists last_name varchar(80),
  add column if not exists payment_declared boolean;

comment on column public.registrations.payment_declared is
  'Participant self-declaration only; it is not proof or verification of payment.';

drop policy if exists "Visitors can submit a registration" on public.registrations;
create policy "Visitors can submit a registration"
on public.registrations for insert to anon, authenticated
with check (
  status = 'Nouvelle'
  and admin_note is null
  and consent = true
  and nullif(trim(first_name), '') is not null
  and nullif(trim(last_name), '') is not null
  and payment_declared is not null
);

revoke execute on function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, boolean, text
) from anon, authenticated;

create or replace function public.submit_goconnect_registration(
  p_session_id uuid,
  p_first_name text,
  p_last_name text,
  p_email text,
  p_whatsapp text,
  p_city text,
  p_age_range text,
  p_profession text,
  p_ai_level text,
  p_goal text,
  p_consent boolean,
  p_payment_declared boolean,
  p_website_url text default ''
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_reference text;
  v_full_name text;
begin
  if coalesce(trim(p_website_url), '') <> '' then
    raise exception 'Invalid submission';
  end if;

  if p_consent is distinct from true then
    raise exception 'Consent is required';
  end if;

  if p_payment_declared is null then
    raise exception 'Payment declaration is required';
  end if;

  if nullif(trim(p_first_name), '') is null
    or nullif(trim(p_last_name), '') is null then
    raise exception 'First and last name are required';
  end if;

  v_full_name := trim(p_first_name) || ' ' || trim(p_last_name);
  if char_length(v_full_name) > 160 then
    raise exception 'Full name is too long';
  end if;

  if not exists (
    select 1
    from public.training_sessions s
    where s.id = p_session_id
      and s.is_active = true
  ) then
    raise exception 'Selected session is unavailable';
  end if;

  insert into public.registrations (
    session_id,
    full_name,
    first_name,
    last_name,
    email,
    whatsapp,
    city,
    age_range,
    profession,
    ai_level,
    goal,
    consent,
    payment_declared
  ) values (
    p_session_id,
    v_full_name,
    trim(p_first_name),
    trim(p_last_name),
    lower(trim(p_email)),
    trim(p_whatsapp),
    trim(p_city),
    trim(p_age_range),
    trim(p_profession),
    trim(p_ai_level),
    trim(p_goal),
    p_consent,
    p_payment_declared
  )
  returning reference into v_reference;

  return v_reference;
end;
$$;

revoke all on function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, text, boolean, boolean, text
) from public;
grant execute on function public.submit_goconnect_registration(
  uuid, text, text, text, text, text, text, text, text, text, boolean, boolean, text
) to anon, authenticated;
