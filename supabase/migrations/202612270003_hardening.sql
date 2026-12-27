-- تقوية بند المراجعة: RLS على الجداول الناقصة + شيل calls من realtime + حدود البكتات.
alter table public.app_live_config enable row level security;
alter table public.user_bans enable row level security;
alter table public."b" enable row level security;
do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='app_live_config' and policyname='app_live_config_read') then
    create policy app_live_config_read on public.app_live_config for select to authenticated using (true);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='user_bans' and policyname='user_bans_self') then
    create policy user_bans_self on public.user_bans for select to authenticated using (true);
  end if;
end $$;
do $$ begin
  if exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and tablename='calls') then
    alter publication supabase_realtime drop table public.calls;
  end if;
end $$;
update storage.buckets set file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp']
  where id = 'posts';
update storage.buckets set file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp','application/pdf']
  where id in ('plus_proofs','reports');
update storage.buckets set public = false where id = 'builds';
