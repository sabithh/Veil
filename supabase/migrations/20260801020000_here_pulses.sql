-- Migration: Pulse Feature for HERE photos
-- Code 20260801020000_here_pulses.sql

CREATE TABLE IF NOT EXISTS here_pulses (
  id          UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  post_id     UUID REFERENCES here_posts(id) ON DELETE CASCADE NOT NULL,
  user_id     UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  created_at  TIMESTAMPTZ DEFAULT now() NOT NULL,
  UNIQUE (post_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_here_pulses_post ON here_pulses(post_id);
CREATE INDEX IF NOT EXISTS idx_here_pulses_user ON here_pulses(user_id);

-- RLS
ALTER TABLE here_pulses ENABLE ROW LEVEL SECURITY;

-- SELECT: authenticated users can read all pulses (counts/status).
CREATE POLICY "read here pulses"
  ON here_pulses FOR SELECT
  TO authenticated
  USING (true);

-- INSERT: users can pulse a post as themselves.
CREATE POLICY "insert own pulses"
  ON here_pulses FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- DELETE: users can remove their own pulse.
CREATE POLICY "delete own pulses"
  ON here_pulses FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);
