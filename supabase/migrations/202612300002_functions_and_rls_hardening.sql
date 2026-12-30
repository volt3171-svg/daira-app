-- تقفيل باقي نقاط التقرير الأمني (٣٠ ديسمبر ٢٠٢٦) — v296
-- ١) عدّاد محاولات كود استعادة كلمة السر: زيادة ذرية جوه السيرفر.
create or replace function public.password_reset_bump(p_id bigint, p_max int)
returns int language sql security definer set search_path to 'public' as $$
  update public.password_resets set attempts = attempts + 1
   where id = p_id and attempts < p_max
  returning attempts
$$;
revoke all on function public.password_reset_bump(bigint, int) from public;
revoke all on function public.password_reset_bump(bigint, int) from anon, authenticated;
grant execute on function public.password_reset_bump(bigint, int) to service_role;

-- ٢) ai_support_conversation: مفيش execute لـpublic ولا anon (تأكيد للشرط).
revoke all on function public.ai_support_conversation(uuid) from public;
revoke all on function public.ai_support_conversation(uuid) from anon;
grant execute on function public.ai_support_conversation(uuid) to authenticated, service_role;

-- ٣) support_file_report: بادئة مجلد المستخدم + منع ".." + امتدادات صور مسموحة.
create or replace function public.support_file_report(p_text text, p_image text DEFAULT NULL::text)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare uid uuid := auth.uid(); cid bigint; rid bigint; t text; snap jsonb; fol jsonb; fresh boolean := false; ext text;
begin
  if uid is null then raise exception 'unauthorized'; end if;
  t := btrim(coalesce(p_text,''));
  if t = '' and coalesce(p_image,'') <> '' then t := 'بلاغ بصورة'; end if;
  if char_length(t) < 3 then raise exception 'too_short'; end if;
  if char_length(t) > 500 then t := left(t,500); end if;
  if coalesce(p_image,'') <> '' then
    if p_image not like (uid::text || '/%') then raise exception 'bad_image'; end if;
    if position('..' in p_image) > 0 then raise exception 'bad_image'; end if;
    ext := lower(substring(p_image from '\.([a-zA-Z0-9]+)$'));
    if ext is null or ext not in ('jpg','jpeg','png','webp','heic','heif','gif') then
      raise exception 'bad_image';
    end if;
  end if;
  snap := case when coalesce(p_image,'') = '' then '{}'::jsonb else jsonb_build_object('image', p_image) end;
  cid := public.ai_support_conversation(uid);

  select id into rid from public.reports
   where reporter_id = uid and target_type = 'support' and status = 'open'
     and created_at > now() - interval '6 hours'
   order by id desc limit 1;

  insert into public.ai_messages(conversation_id, user_id, role, content, options)
    values (cid, uid, 'user', t,
            case when coalesce(p_image,'') = '' then null else jsonb_build_object('image', p_image) end);

  if rid is null then
    insert into public.reports(reporter_id, target_type, target_id, reason, snapshot)
      values (uid, 'support', uid::text, t, snap) returning id into rid;
    fresh := true;
  else
    fol := jsonb_build_object('text', t, 'at', now());
    if coalesce(p_image,'') <> '' then fol := fol || jsonb_build_object('image', p_image); end if;
    update public.reports
       set snapshot = coalesce(snapshot,'{}'::jsonb) || jsonb_build_object(
             'followups', coalesce(snapshot->'followups','[]'::jsonb) || jsonb_build_array(fol))
     where id = rid;
    perform net.http_post(
      url := 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co/functions/v1/report-triage',
      headers := jsonb_build_object('Content-Type','application/json',
        'x-triage-secret', public.triage_secret()),
      body := jsonb_build_object('report_id', rid),
      timeout_milliseconds := 15000);
  end if;

  update public.ai_conversations set updated_at = now() where id = cid;
  return jsonb_build_object('conversation_id', cid, 'report_id', rid, 'is_new', fresh);
end $function$;

-- ٤) plus_submit: منع ".." في مسار الإثبات (مع بادئة مجلد المستخدم الموجودة).
create or replace function public.plus_submit(p_kind text, p_method text, p_ref text, p_proof text DEFAULT NULL::text)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare me uuid := auth.uid(); amt int; rid bigint; nref text; adm record;
begin
  perform public._need('user');
  if p_kind not in ('monthly', 'quarterly') then raise exception 'bad_plan'; end if;
  if p_method not in ('vodafone', 'instapay') then raise exception 'bad_method'; end if;
  if length(trim(coalesce(p_ref, ''))) < 4 then raise exception 'bad_ref'; end if;
  nref := lower(trim(p_ref));
  if exists (select 1 from public.plus_requests where lower(trim(ref)) = nref) then
    raise exception 'ref_used';
  end if;
  if exists (select 1 from public.plus_requests where user_id = me and status = 'pending') then
    raise exception 'pending_exists';
  end if;
  select coalesce(value::int, case when p_kind = 'monthly' then 49 else 129 end) into amt
    from public.app_settings
    where key = case when p_kind = 'monthly' then 'plus_price_monthly' else 'plus_price_quarterly' end;
  amt := coalesce(amt, case when p_kind = 'monthly' then 49 else 129 end);
  if coalesce(trim(p_proof), '') <> '' then
    if trim(p_proof) not like (me::text || '/%') then raise exception 'bad_proof'; end if;
    if position('..' in trim(p_proof)) > 0 then raise exception 'bad_proof'; end if;
  end if;
  insert into public.plus_requests(user_id, plan_kind, amount, method, ref, proof_path)
    values (me, p_kind, amt, p_method, left(trim(p_ref), 120), nullif(trim(coalesce(p_proof, '')), ''))
    returning id into rid;
  perform public._audit('plus_request', 'plus_requests', rid::text,
    jsonb_build_object('kind', p_kind, 'method', p_method, 'amount', amt));
  for adm in select id from public.profiles where role = 'super_admin' and status = 'active' loop
    insert into public.notifications(user_id, kind, title, body, ref)
      values (adm.id, 'plus', 'طلب بلس جديد',
              'وصل طلب ' || case when p_kind = 'quarterly' then '٣ شهور' else 'شهري' end || ' بمبلغ ' || amt || ' جنيه. راجعه من شاشة الإدارة.',
              rid::text);
  end loop;
  return jsonb_build_object('ok', true, 'id', rid, 'amount', amt);
end $function$;

-- ٥) cosmetic_frames: RLS مفعّلة بس مفيش أي سياسة، فمحدش يقدر يقرا. سياسة قراءة للمسجلين.
drop policy if exists cosmetic_frames_read on public.cosmetic_frames;
create policy cosmetic_frames_read on public.cosmetic_frames
  for select to authenticated using (true);

-- ٦) messages_insert: TO authenticated (مش public) ومنع ".." في مسار الصورة/الملف.
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and not deleted
    and is_member(conv_id)
    and not dm_blocked(conv_id)
    and (
      char_length(text) > 0
      or image is not null
      or file_path is not null
      or (sticker is not null and sticker <> '')
      or (payload is not null and payload->>'share' = 'post' and coalesce(payload->>'id','') <> '')
    )
    and (image is null or (image like (conv_id::text || '/%') and position('..' in image) = 0))
    and (file_path is null or (file_path like (conv_id::text || '/%') and position('..' in file_path) = 0))
  );
