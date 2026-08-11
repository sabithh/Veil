-- Break infinite recursion in HERE RLS policies
-- Code 42P17 occurs because here_posts selects here_visibility_lists and vice-versa.

-- 1. Create a security definer function to check if the current user is the author of a post.
-- Since it runs with `security definer`, it bypasses RLS and breaks the loop.
CREATE OR REPLACE FUNCTION is_here_post_author(check_post_id uuid)
RETURNS boolean AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM here_posts
    WHERE id = check_post_id AND user_id = auth.uid()
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 2. Update here_visibility_lists policies to use this function instead of directly querying here_posts

DROP POLICY IF EXISTS "read here visibility" ON here_visibility_lists;
CREATE POLICY "read here visibility"
  ON here_visibility_lists FOR SELECT
  USING (
    allowed_user_id = auth.uid()
    OR is_here_post_author(post_id)
  );

DROP POLICY IF EXISTS "insert here visibility" ON here_visibility_lists;
CREATE POLICY "insert here visibility"
  ON here_visibility_lists FOR INSERT
  WITH CHECK (
    is_here_post_author(post_id)
  );

DROP POLICY IF EXISTS "delete here visibility" ON here_visibility_lists;
CREATE POLICY "delete here visibility"
  ON here_visibility_lists FOR DELETE
  USING (
    is_here_post_author(post_id)
  );
