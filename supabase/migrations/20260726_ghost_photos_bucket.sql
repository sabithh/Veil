-- Ghost Photos Supabase Storage Setup
-- Creates a private bucket for encrypted ghost photo blobs.
-- No database table is created — zero plaintext metadata stored server-side.

-- Step 1: Create the private bucket (run once in Supabase dashboard or via SQL editor)
-- Note: Bucket creation via SQL is done through the storage schema:

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'ghost-photos',
  'ghost-photos',
  FALSE,                        -- private bucket
  5242880,                      -- 5 MB max per file (encrypted blobs are small)
  ARRAY['application/octet-stream']
)
ON CONFLICT (id) DO NOTHING;

-- Step 2: RLS policies

-- Allow authenticated users to upload their own blobs (path: userId/uuid.bin)
CREATE POLICY "Users can upload own ghost photos"
ON storage.objects FOR INSERT 
TO authenticated
WITH CHECK (
  bucket_id = 'ghost-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow authenticated users to download any ghost photo (receiver access)
-- The signed URL already provides time-limited access, so broad SELECT is OK.
CREATE POLICY "Users can download ghost photos"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'ghost-photos');

-- Allow users to delete their own ghost photos (cleanup after expiry)
CREATE POLICY "Users can delete own ghost photos"
ON storage.objects FOR DELETE
TO authenticated
USING ( 
  bucket_id = 'ghost-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);
