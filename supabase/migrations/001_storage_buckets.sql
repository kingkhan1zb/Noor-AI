-- Noor AI — Supabase Storage setup.
-- Run in the Supabase SQL editor (or `supabase db push` if using the CLI).
-- Also enable: Authentication → Providers → Anonymous Sign-Ins.
-- All objects live under `<auth.uid()>/`; policies below enforce that prefix.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 2097152,
   array['image/jpeg', 'image/png', 'image/webp']),
  ('recitations', 'recitations', false, 15728640,
   array['audio/mp4', 'audio/mpeg', 'audio/webm', 'audio/ogg', 'audio/wav'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Avatars: public read, owner-only write.
drop policy if exists "avatars public read" on storage.objects;
create policy "avatars public read"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'avatars');

drop policy if exists "avatars owner insert" on storage.objects;
create policy "avatars owner insert"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars owner update" on storage.objects;
create policy "avatars owner update"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars owner delete" on storage.objects;
create policy "avatars owner delete"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Recitations: fully private; owner reads via short-lived signed URLs.
drop policy if exists "recitations owner select" on storage.objects;
create policy "recitations owner select"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'recitations'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "recitations owner insert" on storage.objects;
create policy "recitations owner insert"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'recitations'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "recitations owner delete" on storage.objects;
create policy "recitations owner delete"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'recitations'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
