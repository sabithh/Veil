  -- Profiles
  alter table profiles enable row level security;
  drop policy if exists "public profiles readable" on profiles;
  create policy "public profiles readable"
    on profiles for select using (true);
  
  drop policy if exists "own profile insert" on profiles;
  create policy "own profile insert"
    on profiles for insert
    with check (auth.uid() = id);
  
  drop policy if exists "own profile update" on profiles;
  create policy "own profile update"
    on profiles for update
    using (auth.uid() = id)
    with check (auth.uid() = id);

  -- Friend requests
  alter table friend_requests enable row level security;
  drop policy if exists "own requests only" on friend_requests;
  drop policy if exists "read own requests" on friend_requests;
  create policy "read own requests"
    on friend_requests for select
    using (auth.uid() = from_user_id or auth.uid() = to_user_id);
    
  drop policy if exists "insert own requests" on friend_requests;
  create policy "insert own requests"
    on friend_requests for insert
    with check (auth.uid() = from_user_id);
    
  drop policy if exists "update own requests" on friend_requests;
  create policy "update own requests"
    on friend_requests for update
    using (auth.uid() = from_user_id or auth.uid() = to_user_id)
    with check (auth.uid() = from_user_id or auth.uid() = to_user_id);
    
  drop policy if exists "delete own requests" on friend_requests;
  create policy "delete own requests"
    on friend_requests for delete
    using (auth.uid() = from_user_id or auth.uid() = to_user_id);

  -- FCM tokens (users can only read/write their own token)
  alter table fcm_tokens enable row level security;
  drop policy if exists "own fcm token" on fcm_tokens;
  create policy "own fcm token"
    on fcm_tokens for all
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

  -- Key exchanges
  alter table key_exchanges enable row level security;
  drop policy if exists "own exchanges only" on key_exchanges;
  drop policy if exists "read own exchanges" on key_exchanges;
  create policy "read own exchanges"
    on key_exchanges for select
    using (auth.uid() = from_user_id or auth.uid() = to_user_id);
    
  drop policy if exists "insert own exchanges" on key_exchanges;
  create policy "insert own exchanges"
    on key_exchanges for insert
    with check (auth.uid() = from_user_id);
    
  drop policy if exists "update own exchanges" on key_exchanges;
  create policy "update own exchanges"
    on key_exchanges for update
    using (auth.uid() = from_user_id or auth.uid() = to_user_id);
    
  drop policy if exists "delete own exchanges" on key_exchanges;
  create policy "delete own exchanges"
    on key_exchanges for delete
    using (auth.uid() = from_user_id or auth.uid() = to_user_id);

  -- HERE posts
  alter table here_posts enable row level security;
  create policy "read here posts"
    on here_posts for select
    using (
      auth.uid() = user_id
      or (
        exists (
          select 1 from friend_requests fr
          where fr.status = 'accepted'
            and (
              (fr.from_user_id = here_posts.user_id and fr.to_user_id = auth.uid())
              or (fr.from_user_id = auth.uid() and fr.to_user_id = here_posts.user_id)
            )
        )
        and (
          visibility = 'all'
          or (visibility = 'list' and exists (
            select 1 from here_visibility_lists hvl
            where hvl.post_id = here_posts.id and hvl.allowed_user_id = auth.uid()
          ))
        )
      )
    );
  create policy "insert own here posts"
    on here_posts for insert with check (auth.uid() = user_id);
  create policy "delete own here posts"
    on here_posts for delete using (auth.uid() = user_id);
  create policy "update own here posts"
    on here_posts for update
    using (auth.uid() = user_id) with check (auth.uid() = user_id);

  -- HERE visibility lists
  alter table here_visibility_lists enable row level security;
  create policy "read here visibility"
    on here_visibility_lists for select
    using (
      allowed_user_id = auth.uid()
      or exists (
        select 1 from here_posts hp where hp.id = post_id and hp.user_id = auth.uid()
      )
    );
  create policy "insert here visibility"
    on here_visibility_lists for insert
    with check (
      exists (
        select 1 from here_posts hp where hp.id = post_id and hp.user_id = auth.uid()
      )
    );
  create policy "delete here visibility"
    on here_visibility_lists for delete
    using (
      exists (
        select 1 from here_posts hp
        where hp.id = here_visibility_lists.post_id and hp.user_id = auth.uid()
      )
    );

  -- ─── Performance index for HERE posts RLS ──────────────────────────────────
  -- The `read here posts` SELECT policy runs a correlated subquery into
  -- friend_requests for EVERY row scanned in here_posts. Without an index
  -- this is an O(posts × friend_requests) sequential scan on each feed load.
  -- This composite index covers both directions of the friendship check
  -- (from_user_id or to_user_id) and the status filter in a single seek.
  create index if not exists idx_friend_requests_lookup
    on friend_requests (from_user_id, to_user_id, status);

  create index if not exists idx_friend_requests_lookup_reverse
    on friend_requests (to_user_id, from_user_id, status);
