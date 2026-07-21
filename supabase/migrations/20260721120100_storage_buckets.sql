-- Falcım — depolama bucket'ları (private)
-- Yol düzeni:
--   fincan-photos/{user_id}/{fortune_id}/{n}.jpg     ← istemci yükler
--   fal-audio/{user_id}/{fortune_id}/reading.mp3     ← service-role yazar
--   fal-audio/{user_id}/{fortune_id}/q_{ts}.m4a      ← istemci (soru kaydı)
--   fal-audio/{user_id}/{fortune_id}/a_{ts}.mp3      ← service-role (cevap)

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('fincan-photos', 'fincan-photos', false, 8388608,
   array['image/jpeg','image/png','image/heic','image/heif','image/webp']),
  ('fal-audio', 'fal-audio', false, 15728640,
   array['audio/mpeg','audio/mp4','audio/m4a','audio/x-m4a','audio/aac','audio/wav','audio/webm']);

-- Kullanıcı yalnızca kendi klasörüne yazar/okur (klasör adı = user_id)
create policy "fincan photos own insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'fincan-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "fincan photos own select" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'fincan-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "fal audio own insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'fal-audio'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "fal audio own select" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'fal-audio'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
