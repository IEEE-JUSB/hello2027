-- 1. Drop the old numeric check constraint
alter table public.attendees
  drop constraint if exists attendees_year_of_study_check;

-- 2. Convert year_of_study to text and map existing numeric values
alter table public.attendees
  alter column year_of_study type text
  using (
    case btrim(year_of_study::text)
      when '1' then 'UG1'
      when '2' then 'UG2'
      when '3' then 'UG3'
      when '4' then 'UG4'
      when '5' then 'PG1'
      when '6' then 'PG2'
      when 'UG1' then 'UG1'
      when 'UG2' then 'UG2'
      when 'UG3' then 'UG3'
      when 'UG4' then 'UG4'
      when 'PG1' then 'PG1'
      when 'PG2' then 'PG2'
      when 'PhD Scholar' then 'PhD Scholar'
      when 'Industrial Professional' then 'Industrial Professional'
      else 'UG1'
    end
  );

-- 3. Add the new check constraint
alter table public.attendees
  add constraint attendees_year_of_study_check
  check (
    year_of_study in (
      'UG1',
      'UG2',
      'UG3',
      'UG4',
      'PG1',
      'PG2',
      'PhD Scholar',
      'Industrial Professional'
    )
  );

-- 4. Update the signup trigger so it inserts year_of_study as text
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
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
    btrim(v_meta ->> 'year_of_study'),
    nullif(btrim(v_meta ->> 'phone'), '')
  );

  return new;
end;
$$;