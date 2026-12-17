-- IRX · Migration 3 of 3: Supabase Storage for listing photos.
-- Object path convention: <supplier_id>/<part_id>/<file name>
-- Public read (published catalogue photos); writes only by the owning supplier.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('part-images', 'part-images', true, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "part images are publicly readable"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'part-images');

create policy "suppliers upload images for their own parts"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'part-images'
    and (storage.foldername(name))[1] = (select public.current_supplier_id())::text
    and exists (
      select 1 from public.parts p
      where p.id::text = (storage.foldername(name))[2]
        and p.supplier_id = (select public.current_supplier_id())
    )
  );

create policy "suppliers update their own part images"
  on storage.objects for update to authenticated
  using (bucket_id = 'part-images'
         and (storage.foldername(name))[1] = (select public.current_supplier_id())::text)
  with check (bucket_id = 'part-images'
         and (storage.foldername(name))[1] = (select public.current_supplier_id())::text);

create policy "suppliers delete their own part images"
  on storage.objects for delete to authenticated
  using (bucket_id = 'part-images'
         and (storage.foldername(name))[1] = (select public.current_supplier_id())::text);
