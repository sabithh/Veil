  -- Profiles (extends Supabase auth)
  create table profiles (
    id uuid references auth.users primary key,
    username text unique not null,
    public_key text not null,
    created_at timestamp default now()
  );

  -- Friend requests
  create table friend_requests (
    id uuid default gen_random_uuid() primary key,
    from_user_id uuid references profiles(id),
    to_user_id uuid references profiles(id),
    status text default 'pending',
    created_at timestamp default now()
  );

  -- Key exchanges (auto deleted after retrieval)
  create table key_exchanges (
    id uuid default gen_random_uuid() primary key,
    from_user_id uuid references profiles(id),
    to_user_id uuid references profiles(id),
    encrypted_config text not null,
    retrieved_by_recipient boolean default false,
    created_at timestamp default now()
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
