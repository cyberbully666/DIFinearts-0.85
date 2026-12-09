-- DIFinearts: email the artist a welcome and email the company an acknowledgement on every new artist signup.
-- Uses a small Google Apps Script on difinearts.official@gmail.com. Never blocks signup if anything fails.

create extension if not exists pg_net with schema extensions;

create or replace function public.notify_artist_signup()
returns trigger language plpgsql security definer set search_path = public, extensions as $$
declare payload jsonb;
begin
  begin
    select jsonb_build_object(
      'secret', 'fCQrwp1O2H-4c2yrFra4Qmw1Lj0dEZac',
      'email', p.email,
      'full_name', p.full_name,
      'phone', p.phone,
      'city', p.city,
      'registration_number', p.registration_number,
      'registered_at', p.created_at,
      'documents', coalesce((
        select jsonb_agg(jsonb_build_object(
          'title', d.title, 'version', d.version, 'signed_name', s.signed_name,
          'signed_at', s.signed_at, 'document_hash', s.document_hash) order by s.signed_at)
        from public.document_signatures s join public.legal_documents d on d.id = s.document_id
        where s.user_id = new.id), '[]'::jsonb))
    into payload
    from public.profiles p where p.id = new.id and p.role = 'artist';

    if payload is not null then
      perform net.http_post(
        url := 'https://script.google.com/macros/s/AKfycbwJ7txHYoMfZdHASIcJnBekiACNV5WPB-ky_XyIvkPTsFSjG8p3c5mh6rx3yMPsOJiO/exec',
        body := payload,
        headers := '{"Content-Type": "application/json"}'::jsonb
      );
    end if;
  exception when others then
    null; -- never block a signup because of an email problem
  end;
  return new;
end $$;

-- Name starts with "zz" so it runs after the profile and signature records are created.
drop trigger if exists zz_notify_artist_signup on auth.users;
create trigger zz_notify_artist_signup after insert on auth.users
for each row execute function public.notify_artist_signup();

-- Test: sends a sample welcome + acknowledgement to difinearts.official@gmail.com
select net.http_post(
  url := 'https://script.google.com/macros/s/AKfycbwJ7txHYoMfZdHASIcJnBekiACNV5WPB-ky_XyIvkPTsFSjG8p3c5mh6rx3yMPsOJiO/exec',
  body := jsonb_build_object('secret', 'fCQrwp1O2H-4c2yrFra4Qmw1Lj0dEZac', 'email', 'difinearts.official@gmail.com',
    'full_name', 'Test Artist', 'phone', '+91 90000 00000', 'city', 'New Delhi', 'registration_number', 'DFA-TEST-0000',
    'registered_at', now(), 'documents', jsonb_build_array(jsonb_build_object('title', 'Artist Agreement', 'version', 5,
      'signed_name', 'Test Artist', 'signed_at', now(), 'document_hash', 'sample-fingerprint'))),
  headers := '{"Content-Type": "application/json"}'::jsonb
) as request_id;
