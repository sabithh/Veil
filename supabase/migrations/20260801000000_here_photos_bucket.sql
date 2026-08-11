-- HERE Photos Supabase Storage Setup
-- Creates a private bucket for HERE post photos.

-- Step 1: Create the private bucket
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'here-photos',
  'here-photos',
  FALSE,                        -- private bucket (using signed URLs)
  10485760,                     -- 10 MB max per file
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

-- Step 2: RLS policies

-- Allow authenticated users to upload their own photos (path: userId/uuid.jpg)
CREATE POLICY "Users can upload own here photos"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'here-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow authenticated users to download any here photo
-- (Signed URLs and DB RLS on `here_posts` handle actual access restrictions)
CREATE POLICY "Users can download here photos"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'here-photos');

-- Allow users to delete their own here photos
CREATE POLICY "Users can delete own here photos"
ON storage.objects FOR DELETE
TO authenticated
USING (
  bucket_id = 'here-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);
