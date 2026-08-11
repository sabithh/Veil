-- Returns the auth email for a given username so clients can sign in
-- with a username instead of having to know their email address.
-- SECURITY DEFINER: runs as the function owner (postgres) so it can
-- read auth.users, which is otherwise inaccessible to anon/authenticated roles.
create or replace function get_email_by_username(p_username text)
returns text
language sql
security definer
stable
as $$
  select a.email
  from profiles p
  join auth.users a on a.id = p.id
  where lower(p.username) = lower(p_username)
  limit 1;
$$;

-- Both anon (pre-login) and authenticated roles may call this.
grant execute on function get_email_by_username(text) to anon;
grant execute on function get_email_by_username(text) to authenticated;
