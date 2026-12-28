-- بكت الدروس: خاص، ١٠ ميجا، PDF وصور. كل مستخدم في فولدر باسم الـuid بتاعه.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('lessons','lessons', false, 10485760,
        array['application/pdf','image/jpeg','image/png','image/webp'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname='storage' and tablename='objects' and policyname='lessons_rw_own') then
    create policy lessons_rw_own on storage.objects for all to authenticated
      using (bucket_id = 'lessons' and (storage.foldername(name))[1] = auth.uid()::text)
      with check (bucket_id = 'lessons' and (storage.foldername(name))[1] = auth.uid()::text);
  end if;
end $$;
