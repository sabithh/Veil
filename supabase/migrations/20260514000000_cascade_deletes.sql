-- Add ON DELETE CASCADE to all foreign keys that reference profiles(id) and auth.users,
-- so that deleting a user from the Supabase dashboard (auth.users) cascades cleanly
-- through profiles → friend_requests / key_exchanges / fcm_tokens without FK violations.

-- profiles → auth.users
ALTER TABLE profiles
  DROP CONSTRAINT profiles_id_fkey,
  ADD CONSTRAINT profiles_id_fkey
    FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- friend_requests → profiles
ALTER TABLE friend_requests
  DROP CONSTRAINT friend_requests_from_user_id_fkey,
  DROP CONSTRAINT friend_requests_to_user_id_fkey,
  ADD CONSTRAINT friend_requests_from_user_id_fkey
    FOREIGN KEY (from_user_id) REFERENCES profiles(id) ON DELETE CASCADE,
  ADD CONSTRAINT friend_requests_to_user_id_fkey
    FOREIGN KEY (to_user_id) REFERENCES profiles(id) ON DELETE CASCADE;

-- key_exchanges → profiles
ALTER TABLE key_exchanges
  DROP CONSTRAINT key_exchanges_from_user_id_fkey,
  DROP CONSTRAINT key_exchanges_to_user_id_fkey,
  ADD CONSTRAINT key_exchanges_from_user_id_fkey
    FOREIGN KEY (from_user_id) REFERENCES profiles(id) ON DELETE CASCADE,
  ADD CONSTRAINT key_exchanges_to_user_id_fkey
    FOREIGN KEY (to_user_id) REFERENCES profiles(id) ON DELETE CASCADE;
