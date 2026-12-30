-- Single-event intra-college table (1 row per authenticated student)
create table public.attendees (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(btrim(full_name)) > 0),
  email text not null unique,
  roll_number text not null unique check (char_length(btrim(roll_number)) > 0),
  department text not null check (char_length(btrim(department)) > 0),
  year_of_study smallint not null check (year_of_study between 1 and 5),
  phone text,

  -- Seat booking (free, confirmed via separate "Book Seat" action)
  seat_booked boolean not null default false,
  seat_booked_at timestamptz,

  -- Event-day attendance (ready for QR check-in later)
  attended boolean not null default false,
  attended_at timestamptz,

  -- Audit timestamps
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  -- Keep boolean flags and timestamps consistent
  constraint seat_booked_timestamp_check
    check (seat_booked = (seat_booked_at is not null)),
  constraint attended_timestamp_check
    check (attended = (attended_at is not null))
);

-- Automatically manage seat_booked_at, attended_at, and updated_at
-- (also makes manual checkbox toggles in the Dashboard Table Editor work cleanly)
create or replace function public.handle_attendee_timestamps()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.seat_booked and new.seat_booked_at is null then
    new.seat_booked_at := now();
  elsif not new.seat_booked then
    new.seat_booked_at := null;
  end if;

  if new.attended and new.attended_at is null then
    new.attended_at := now();
  elsif not new.attended then
    new.attended_at := null;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

create trigger set_attendee_timestamps
  before insert or update on public.attendees
  for each row
  execute function public.handle_attendee_timestamps();

-- Enable Row Level Security and configure explicit least-privilege grants
alter table public.attendees enable row level security;

revoke all on table public.attendees from anon, authenticated;

-- Students can read only their own row
grant select on table public.attendees to authenticated;

-- Students can insert their own profile (cannot set seat_booked / attended)
grant insert (id, full_name, email, roll_number, department, year_of_study, phone)
  on table public.attendees to authenticated;

-- Students can edit their own details (cannot alter email, seat_booked, or attended)
grant update (full_name, roll_number, department, year_of_study, phone)
  on table public.attendees to authenticated;

create policy "Users can view their own registration"
  on public.attendees
  for select
  to authenticated
  using ((select auth.uid()) = id);

create policy "Users can create their own registration"
  on public.attendees
  for insert
  to authenticated
  with check (
    (select auth.uid()) = id
    and seat_booked = false
    and attended = false
  );

create policy "Users can update their own profile details"
  on public.attendees
  for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Safe RPC for the "Book Seat" button (idempotent; preserves original booking time)
create or replace function public.book_seat()
returns public.attendees
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_row public.attendees;
begin
  if v_user_id is null then
    raise exception 'Not authenticated';
  end if;

  update public.attendees
  set
    seat_booked = true,
    seat_booked_at = coalesce(seat_booked_at, now())
  where id = v_user_id
  returning * into v_row;

  if not found then
    raise exception 'Complete your registration profile before booking a seat';
  end if;

  return v_row;
end;
$$;

revoke all on function public.book_seat() from public, anon;
grant execute on function public.book_seat() to authenticated;