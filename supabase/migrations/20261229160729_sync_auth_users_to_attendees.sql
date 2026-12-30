-- 1. Create the attendees row atomically when a user signs up
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  v_year_text text := nullif(btrim(v_meta ->> 'year_of_study'), '');
begin
  if v_year_text is null or v_year_text !~ '^[1-5]$' then
    raise exception 'year_of_study must be an integer between 1 and 5';
  end if;

  insert into public.attendees (
    id,
    full_name,
    email,
    roll_number,
    department,
    year_of_study,
    phone
  )
  values (
    new.id,
    btrim(v_meta ->> 'full_name'),
    lower(btrim(new.email)),
    upper(btrim(v_meta ->> 'roll_number')),
    btrim(v_meta ->> 'department'),
    v_year_text::smallint,
    nullif(btrim(v_meta ->> 'phone'), '')
  );

  return new;
end;
$$;

-- Don't expose trigger functions as callable RPC endpoints
revoke all on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function public.handle_new_user();

-- 2. Keep email in sync if a user's auth email changes
create or replace function public.handle_user_email_updated()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.attendees
  set email = lower(btrim(new.email))
  where id = new.id;

  return new;
end;
$$;

revoke all on function public.handle_user_email_updated() from public, anon, authenticated;

create trigger on_auth_user_email_updated
  after update of email on auth.users
  for each row
  when (old.email is distinct from new.email and new.email is not null)
  execute function public.handle_user_email_updated();

-- 3. Optional cleanup: make the signup trigger the only way to insert attendee rows
drop policy if exists "Users can create their own registration" on public.attendees;
revoke insert on table public.attendees from authenticated;