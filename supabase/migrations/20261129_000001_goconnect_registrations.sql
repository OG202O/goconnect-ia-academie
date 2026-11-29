-- GOCONNECT IA ACADÉMIE — registration database
-- Project ref: ovbdiqoqllmvtacawjed
-- This migration creates the public registration flow and private admin authorization.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

create table if not exists private.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table private.admin_users enable row level security;
revoke all on table private.admin_users from public, anon, authenticated;

create or replace function private.is_goconnect_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.admin_users au
    where au.user_id = (select auth.uid())
  );
$$;
revoke all on function private.is_goconnect_admin() from public, anon, authenticated;
grant execute on function private.is_goconnect_admin() to authenticated;

drop policy if exists "Authenticated users can only match their own admin marker" on private.admin_users;
create policy "Authenticated users can only match their own admin marker"
on private.admin_users for select to authenticated
using (user_id = (select auth.uid()));

create or replace function public.is_goconnect_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.admin_users au
    where au.user_id = (select auth.uid())
  );
$$;
revoke all on function public.is_goconnect_admin() from public, anon;
grant execute on function public.is_goconnect_admin() to authenticated;

create table if not exists public.training_sessions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  event_date date not null,
  start_time time not null,
  end_time time not null,
  venue text not null,
  city text not null,
  country text not null default 'Haïti',
  price_amount numeric(12,2) not null check (price_amount >= 0),
  currency text not null default 'HTG',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint training_sessions_time_check check (end_time > start_time)
);
alter table public.training_sessions enable row level security;
grant select on public.training_sessions to anon, authenticated;
grant insert, update, delete on public.training_sessions to authenticated;

drop policy if exists "Public can view active training sessions" on public.training_sessions;
create policy "Public can view active training sessions"
on public.training_sessions for select to anon, authenticated
using (is_active = true or (select private.is_goconnect_admin()));

drop policy if exists "Admins can insert training sessions" on public.training_sessions;
create policy "Admins can insert training sessions"
on public.training_sessions for insert to authenticated
with check ((select private.is_goconnect_admin()));

drop policy if exists "Admins can update training sessions" on public.training_sessions;
create policy "Admins can update training sessions"
on public.training_sessions for update to authenticated
using ((select private.is_goconnect_admin()))
with check ((select private.is_goconnect_admin()));

drop policy if exists "Admins can delete training sessions" on public.training_sessions;
create policy "Admins can delete training sessions"
on public.training_sessions for delete to authenticated
using ((select private.is_goconnect_admin()));

insert into public.training_sessions
  (slug,title,event_date,start_time,end_time,venue,city,country,price_amount,currency,is_active)
values
  ('formation-ia-cashflow-jacmel-2026-12-27',
   'FORMATION IA + CASHFLOW — Dimanche 27 décembre 2026',
   date '2026-12-27',time '10:00',time '14:00',
   'Lycée Pinchinat','Jacmel','Haïti',1500,'HTG',true)
on conflict (slug) do update set
  title=excluded.title,event_date=excluded.event_date,
  start_time=excluded.start_time,end_time=excluded.end_time,
  venue=excluded.venue,city=excluded.city,country=excluded.country,
  price_amount=excluded.price_amount,currency=excluded.currency,
  is_active=excluded.is_active;

create table if not exists public.registrations (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique default (
    'GC-' || to_char(now(),'YYYY') || '-' ||
    upper(substr(replace(gen_random_uuid()::text,'-',''),1,8))
  ),
  session_id uuid not null references public.training_sessions(id) on delete restrict,
  full_name varchar(160) not null check (char_length(trim(full_name)) >= 3),
  email varchar(254) not null check (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+[.][A-Z]{2,}$'),
  whatsapp varchar(40) not null check (
    length(regexp_replace(whatsapp,'[^0-9]','','g')) >= 8
  ),
  city varchar(120) not null check (char_length(trim(city)) > 0),
  age_range varchar(40) not null check (
    age_range in ('18-24 ans','25-34 ans','35-44 ans','45 ans et plus')
  ),
  profession varchar(160) not null check (char_length(trim(profession)) > 0),
  ai_level varchar(40) not null check (
    ai_level in ('Débutant','Intermédiaire','Avancé')
  ),
  goal text not null check (char_length(trim(goal)) between 5 and 2000),
  consent boolean not null check (consent = true),
  status varchar(40) not null default 'Nouvelle' check (
    status in ('Nouvelle','Contactée','En attente de paiement','Confirmée','Annulée')
  ),
  admin_note text,
  created_at timestamptz not null default now()
);
alter table public.registrations enable row level security;

grant insert (
  session_id,full_name,email,whatsapp,city,age_range,
  profession,ai_level,goal,consent
) on public.registrations to anon, authenticated;
revoke insert on public.registrations from anon, authenticated;
grant select on public.registrations to authenticated;
grant update (status,admin_note) on public.registrations to authenticated;

drop policy if exists "Visitors can submit a registration" on public.registrations;
create policy "Visitors can submit a registration"
on public.registrations for insert to anon, authenticated
with check (status='Nouvelle' and admin_note is null and consent=true);

drop policy if exists "Admins can read registrations" on public.registrations;
create policy "Admins can read registrations"
on public.registrations for select to authenticated
using ((select private.is_goconnect_admin()));

drop policy if exists "Admins can update registrations" on public.registrations;
create policy "Admins can update registrations"
on public.registrations for update to authenticated
using ((select private.is_goconnect_admin()))
with check ((select private.is_goconnect_admin()));

create index if not exists registrations_session_id_idx on public.registrations(session_id);
create index if not exists registrations_created_at_idx on public.registrations(created_at desc);
create index if not exists registrations_email_idx on public.registrations(lower(email));

create or replace function public.submit_goconnect_registration(
  p_session_id uuid,p_full_name text,p_email text,p_whatsapp text,
  p_city text,p_age_range text,p_profession text,p_ai_level text,
  p_goal text,p_consent boolean,p_website_url text default ''
)
returns text
language plpgsql security definer
set search_path = ''
as $$
declare v_reference text;
begin
  if coalesce(trim(p_website_url),'') <> '' then
    raise exception 'Invalid submission';
  end if;
  if p_consent is distinct from true then
    raise exception 'Consent is required';
  end if;
  if not exists (
    select 1 from public.training_sessions s
    where s.id=p_session_id and s.is_active=true
  ) then
    raise exception 'Selected session is unavailable';
  end if;
  insert into public.registrations (
    session_id,full_name,email,whatsapp,city,age_range,
    profession,ai_level,goal,consent
  ) values (
    p_session_id,trim(p_full_name),lower(trim(p_email)),
    trim(p_whatsapp),trim(p_city),trim(p_age_range),
    trim(p_profession),trim(p_ai_level),trim(p_goal),p_consent
  ) returning reference into v_reference;
  return v_reference;
end;
$$;
revoke all on function public.submit_goconnect_registration(
  uuid,text,text,text,text,text,text,text,text,boolean,text
) from public;
grant execute on function public.submit_goconnect_registration(
  uuid,text,text,text,text,text,text,text,text,boolean,text
) to anon,authenticated;

comment on table public.training_sessions is 'Sessions de formation proposées par GOCONNECT IA ACADÉMIE.';
comment on table public.registrations is 'Demandes d’inscription; lecture et modification réservées aux administrateurs autorisés.';
