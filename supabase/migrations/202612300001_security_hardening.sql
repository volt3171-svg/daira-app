-- تقفيل ثغرات التقرير الأمني (٣٠ ديسمبر ٢٠٢٦)
-- ١) سر مشترك بين تريجر البلاغات/الـcron ودوال report-triage وpurge-support.
--    السر بيتخزن في vault، والقراءة مسموحة لـservice_role بس.
select vault.create_secret(encode(gen_random_bytes(32), 'hex'), 'triage_secret',
  'shared secret for report-triage and purge-support');

create or replace function public.triage_secret() returns text
language sql security definer set search_path to 'public', 'vault' as $$
  select decrypted_secret from vault.decrypted_secrets where name = 'triage_secret' limit 1
$$;
revoke all on function public.triage_secret() from public;
revoke all on function public.triage_secret() from anon, authenticated;
grant execute on function public.triage_secret() to service_role;

-- ٢) التريجر بيبعت السر في الهيدر بدل المفتاح العام
create or replace function public.reports_ai_triage() returns trigger
language plpgsql security definer set search_path to 'public'
as $fn$
begin
  perform net.http_post(
    url := 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co/functions/v1/report-triage',
    headers := jsonb_build_object('Content-Type','application/json',
      'x-triage-secret', public.triage_secret()),
    body := jsonb_build_object('report_id', new.id),
    timeout_milliseconds := 15000);
  return new;
end $fn$;

-- ٣) الـcron بتاع مسح شات البلاغات بيبعت نفس السر
select cron.unschedule('purge_support_chats');
select cron.schedule('purge_support_chats', '*/20 * * * *', $c$
  select net.http_post(
    url := 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co/functions/v1/purge-support',
    headers := jsonb_build_object('Content-Type','application/json',
      'x-triage-secret', public.triage_secret()),
    body := '{}'::jsonb, timeout_milliseconds := 20000)
$c$);

-- ٤) IDOR: محادثة الدعم بتاعة صاحبها بس
create or replace function public.ai_support_conversation(p_user uuid)
returns bigint language plpgsql security definer set search_path to 'public' as $$
declare cid bigint;
begin
  if p_user is null then raise exception 'unauthorized'; end if;
  if auth.uid() is not null and auth.uid() <> p_user then raise exception 'forbidden'; end if;
  select id into cid from public.ai_conversations where user_id = p_user and kind = 'support' order by id limit 1;
  if cid is null then
    insert into public.ai_conversations(user_id, title, kind) values (p_user, 'البلاغات', 'support') returning id into cid;
  end if;
  return cid;
end $$;
revoke all on function public.ai_support_conversation(uuid) from public;
grant execute on function public.ai_support_conversation(uuid) to authenticated, service_role;

-- ٥) plus_submit: مسار الإثبات لازم يكون جوه مجلد المستخدم (uid/...)
-- (اتطبق مباشرة على الدالة الحالية؛ السطر ده توثيق للشرط)
-- if trim(p_proof) not like (me::text || '/%') then raise exception 'bad_proof'; end if;
