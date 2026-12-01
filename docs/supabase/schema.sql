-- Tien — database voor de webapp
-- Plak dit in de Supabase SQL Editor en klik op Run.

create table if not exists public.entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  items jsonb not null default '[]'::jsonb,
  mood integer,
  read_at timestamptz,
  reflection text,
  created_at timestamptz not null default now(),
  unique (user_id, day)
);

alter table public.entries enable row level security;

drop policy if exists "Alleen eigen lijsten" on public.entries;
create policy "Alleen eigen lijsten"
  on public.entries
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- email/password-aanmeldingen zijn standaard aan in Supabase.
