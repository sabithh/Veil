-- HERE Feature — Photo Posts
-- Migration: 20260723_here_feature
-- Adds tables for the HERE in-the-moment photo sharing feature.

-- ─── TABLE: here_posts ──────────────────────────────────────────────────────
create table if not exists here_posts (
  id          uuid default gen_random_uuid() primary key,
  user_id     uuid references profiles(id) on delete cascade not null,
  photo_url   text not null,
  caption     text not null default '',
  visibility  text not null default 'all'
                check (visibility in ('all', 'list')),
  created_at  timestamptz default now() not null
);

-- Index for fast feed queries (user's posts, newest first)
create index if not exists idx_here_posts_user_id_created
  on here_posts (user_id, created_at desc);

-- ─── TABLE: here_visibility_lists ───────────────────────────────────────────
-- Per-post allow-list: when visibility = 'list', only these users can see it.
create table if not exists here_visibility_lists (
  id              uuid default gen_random_uuid() primary key,
  post_id         uuid references here_posts(id) on delete cascade not null,
  allowed_user_id uuid references profiles(id) on delete cascade not null,
  unique (post_id, allowed_user_id)
);

create index if not exists idx_here_visibility_post
  on here_visibility_lists (post_id);
create index if not exists idx_here_visibility_user
  on here_visibility_lists (allowed_user_id);

-- ─── TRIGGER: Daily Post Limit (5 per day) ──────────────────────────────────
create or replace function check_daily_post_limit()
returns trigger as $$
declare
  today_count integer;
begin
  select count(*) into today_count
    from here_posts
   where user_id = NEW.user_id
     and created_at >= date_trunc('day', now())
     and created_at <  date_trunc('day', now()) + interval '1 day';

  if today_count >= 5 then
    raise exception 'Daily post limit reached. You can only post 5 photos per day.';
  end if;

  return NEW;
end;
$$ language plpgsql;

create trigger enforce_daily_post_limit
  before insert on here_posts
  for each row execute function check_daily_post_limit();

-- ─── RLS: here_posts ────────────────────────────────────────────────────────
alter table here_posts enable row level security;

-- SELECT: user can see their own posts, OR posts from friends with visibility='all',
-- OR posts from friends with visibility='list' where the user is in the allow-list.
create policy "read here posts"
  on here_posts for select
  using (
    -- Own posts always visible
    auth.uid() = user_id
    OR (
      -- Must be friends (accepted friend_requests in either direction)
      exists (
        select 1 from friend_requests fr
        where fr.status = 'accepted'
          and (
            (fr.from_user_id = here_posts.user_id and fr.to_user_id = auth.uid())
            or
            (fr.from_user_id = auth.uid() and fr.to_user_id = here_posts.user_id)
          )
      )
      and (
        -- 'all' visibility: all friends can see
        visibility = 'all'
        OR
        -- 'list' visibility: only allowed users
        (visibility = 'list' and exists (
          select 1 from here_visibility_lists hvl
          where hvl.post_id = here_posts.id
            and hvl.allowed_user_id = auth.uid()
        ))
      )
    )
  );

-- INSERT: users can only insert their own posts
create policy "insert own here posts"
  on here_posts for insert
  with check (auth.uid() = user_id);

-- DELETE: users can only delete their own posts
create policy "delete own here posts"
  on here_posts for delete
  using (auth.uid() = user_id);

-- UPDATE: users can only update their own posts (caption/visibility changes)
create policy "update own here posts"
  on here_posts for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- ─── RLS: here_visibility_lists ─────────────────────────────────────────────
alter table here_visibility_lists enable row level security;

-- SELECT: users can see entries where they are allowed, or entries for their own posts
create policy "read here visibility"
  on here_visibility_lists for select
  using (
    allowed_user_id = auth.uid()
    or exists (
      select 1 from here_posts hp
      where hp.id = here_visibility_lists.post_id
        and hp.user_id = auth.uid()
    )
  );

-- INSERT: only the post author can add visibility entries
create policy "insert here visibility"
  on here_visibility_lists for insert
  with check (
    exists (
      select 1 from here_posts hp
      where hp.id = post_id
        and hp.user_id = auth.uid()
    )
  );

-- DELETE: only the post author can remove visibility entries
create policy "delete here visibility"
  on here_visibility_lists for delete
  using (
    exists (
      select 1 from here_posts hp
      where hp.id = here_visibility_lists.post_id
        and hp.user_id = auth.uid()
    )
  );
