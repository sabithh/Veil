-- Allows a user to delete their own account.
-- SECURITY DEFINER so it can delete from auth.users, which is
-- inaccessible to the authenticated role directly.
create or replace function delete_my_account()
returns void
language plpgsql
security definer
as $$
begin
  delete from auth.users where id = auth.uid();
end;
$$;

grant execute on function delete_my_account() to authenticated;
