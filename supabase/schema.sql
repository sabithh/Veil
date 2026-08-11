  -- Profiles (extends Supabase auth)
  create table profiles (
    id uuid references auth.users on delete cascade primary key,
    username text unique not null,
    public_key text not null,        -- Ed25519 signing key (base64)
    x25519_public_key text,          -- X25519 ECDH key (base64); nullable for legacy rows
    status_whisper text default '',
    status_whisper_updated_at timestamptz default now(),
    created_at timestamp default now()
  );

  -- Friend requests
  create table friend_requests (
    id uuid default gen_random_uuid() primary key,
    from_user_id uuid references profiles(id) on delete cascade,
    to_user_id uuid references profiles(id) on delete cascade,
    status text default 'pending',
    created_at timestamp default now()
  );

  -- Key exchanges (auto deleted after retrieval)
  create table key_exchanges (
    id uuid default gen_random_uuid() primary key,
    from_user_id uuid references profiles(id) on delete cascade,
    to_user_id uuid references profiles(id) on delete cascade,
    encrypted_config text not null,
    retrieved_by_recipient boolean default false,
    created_at timestamp default now()
  );

  -- FCM push tokens (one per device; upserted on login, deleted on logout)
  create table if not exists fcm_tokens (
    user_id    uuid references profiles(id) on delete cascade primary key,
    token      text not null,
    platform   text not null default 'android', -- 'android' | 'ios'
    updated_at timestamp default now()
  );

  -- Auto delete trigger
  create or replace function cleanup_key_exchange()
  returns trigger as $$
  begin
    if NEW.retrieved_by_recipient = true then
      delete from key_exchanges where id = NEW.id;
    end if;
    return NEW;
  end;
  $$ language plpgsql;

  create trigger auto_cleanup
    after update on key_exchanges
    for each row execute function cleanup_key_exchange();

  -- HERE photo posts
  create table if not exists here_posts (
    id          uuid default gen_random_uuid() primary key,
    user_id     uuid references profiles(id) on delete cascade not null,
    photo_url   text not null,
    caption     text not null default '',
    visibility  text not null default 'all'
                  check (visibility in ('all', 'list')),
    created_at  timestamptz default now() not null
  );

  -- HERE per-post visibility allow-list
  create table if not exists here_visibility_lists (
    id              uuid default gen_random_uuid() primary key,
    post_id         uuid references here_posts(id) on delete cascade not null,
    allowed_user_id uuid references profiles(id) on delete cascade not null,
    unique (post_id, allowed_user_id)
  );
