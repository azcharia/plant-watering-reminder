-- Add profile_image_url column to profiles table
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS profile_image_url TEXT;

-- Create storage bucket for profile images
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('profiles', 'profiles', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

-- Set up RLS policies for profiles bucket
CREATE POLICY "Allow authenticated uploads" ON storage.objects
FOR INSERT TO authenticated WITH CHECK (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = 'profiles'
);

CREATE POLICY "Allow public read" ON storage.objects
FOR SELECT TO public USING (bucket_id = 'profiles');

CREATE POLICY "Allow users to update own profile images" ON storage.objects
FOR UPDATE TO authenticated USING (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = 'profiles'
);

CREATE POLICY "Allow users to delete own profile images" ON storage.objects
FOR DELETE TO authenticated USING (
  bucket_id = 'profiles' AND
  (storage.foldername(name))[1] = 'profiles'
);
