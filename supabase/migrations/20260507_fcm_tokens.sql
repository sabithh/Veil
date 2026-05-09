-- FCM device token store for killed-state push notifications.
-- One row per user (upsert on token refresh). Cascade-deleted when the user is removed.

create table if not exists public.fcm_tokens (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  token       text not null,
  platform    text not null default 'android',
  updated_at  timestamptz not null default now()
);

alter table public.fcm_tokens enable row level security;

-- Users can read/write only their own row
create policy "fcm_tokens_self" on public.fcm_tokens
  for all
  using  (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- The edge function uses the service role key, which bypasses RLS, so no
-- additional policy is needed for the server-side token lookup.
