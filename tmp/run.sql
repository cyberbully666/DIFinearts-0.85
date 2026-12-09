-- DIFinearts: artist registration numbers (format DFA-2026-0001, restarting each year, IST)

alter table public.profiles add column if not exists registration_number text unique;

create table if not exists public.registration_counters (
  year int primary key,
  last_number int not null default 0
);
alter table public.registration_counters enable row level security;
-- no policies: only the functions below (security definer) can touch it

create or replace function public.next_registration_number(at_time timestamptz)
returns text language plpgsql security definer set search_path = public as $$
declare yr int; n int;
begin
  yr := extract(year from (at_time at time zone 'Asia/Kolkata'))::int;
  insert into public.registration_counters (year, last_number) values (yr, 1)
  on conflict (year) do update set last_number = public.registration_counters.last_number + 1
  returning last_number into n;
  return 'DFA-' || yr || '-' || lpad(n::text, 4, '0');
end $$;

create or replace function public.assign_registration_number()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.registration_number is null and coalesce(new.role, 'artist') = 'artist' then
    new.registration_number := public.next_registration_number(coalesce(new.created_at, now()));
  end if;
  return new;
end $$;

drop trigger if exists assign_registration_number on public.profiles;
create trigger assign_registration_number before insert on public.profiles
for each row execute function public.assign_registration_number();

-- Artists can edit their own profile, but never their registration number.
create or replace function public.protect_profile_fields()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    new.role := old.role;
    new.status := old.status;
    new.email := old.email;
    new.registration_number := old.registration_number;
  end if;
  return new;
end $$;

-- Give a number to artists who joined before this existed, oldest first.
do $do$
declare r record;
begin
  for r in select id, created_at from public.profiles
           where role = 'artist' and registration_number is null order by created_at loop
    update public.profiles set registration_number = public.next_registration_number(r.created_at) where id = r.id;
  end loop;
end $do$;

select email, role, registration_number, created_at from public.profiles order by created_at;
