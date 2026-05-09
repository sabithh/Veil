  -- Profiles
  alter table profiles enable row level security;
  create policy "public profiles readable"
    on profiles for select using (true);
  create policy "own profile insert"
    on profiles for insert
    with check (auth.uid() = id);
  create policy "own profile update"
    on profiles for update
    using (auth.uid() = id)
    with check (auth.uid() = id);

  -- Friend requests
  alter table friend_requests enable row level security;
  create policy "own requests only"
    on friend_requests for all
    using (
      auth.uid() = from_user_id or
      auth.uid() = to_user_id
    );

  -- Key exchanges
  alter table key_exchanges enable row level security;
  create policy "own exchanges only"
    on key_exchanges for all
    using (
      auth.uid() = from_user_id or
      auth.uid() = to_user_id
    );
