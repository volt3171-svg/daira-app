-- شات البلاغات كشات مستقل عن شات المساعد
alter table public.ai_conversations add column if not exists kind text not null default 'assistant';
create index if not exists ai_conversations_kind_idx on public.ai_conversations(user_id, kind);

alter table public.reports drop constraint if exists reports_target_type_check;
alter table public.reports add constraint reports_target_type_check
  check (target_type = any (array['user','message','group','ai_message','support']));

-- محادثة الدعم بتاعة العضو (واحدة دايمة، بتتعمل أول مرة)
create or replace function public.ai_support_conversation(p_user uuid)
returns bigint language plpgsql security definer set search_path to 'public' as $$
declare cid bigint;
begin
  select id into cid from public.ai_conversations where user_id = p_user and kind = 'support' order by id limit 1;
  if cid is null then
    insert into public.ai_conversations(user_id, title, kind) values (p_user, 'البلاغات', 'support') returning id into cid;
  end if;
  return cid;
end $$;

-- العضو يبعت بلاغ من شات البلاغات: يتسجل البلاغ وتتحفظ رسالته في نفس الشات
create or replace function public.support_file_report(p_text text)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare uid uuid := auth.uid(); cid bigint; rid bigint; t text;
begin
  if uid is null then raise exception 'unauthorized'; end if;
  t := btrim(coalesce(p_text,''));
  if char_length(t) < 3 then raise exception 'too_short'; end if;
  if char_length(t) > 500 then t := left(t,500); end if;
  cid := public.ai_support_conversation(uid);
  insert into public.reports(reporter_id, target_type, target_id, reason) values (uid, 'support', uid::text, t) returning id into rid;
  insert into public.ai_messages(conversation_id, user_id, role, content) values (cid, uid, 'user', t);
  update public.ai_conversations set updated_at = now() where id = cid;
  return jsonb_build_object('conversation_id', cid, 'report_id', rid);
end $$;

-- رد التقييم الآلي بيتكتب في شات البلاغات
create or replace function public.ai_save_support_turn(p_user uuid, p_question text, p_answer text, p_provider text)
returns bigint language plpgsql security definer set search_path to 'public' as $$
declare cid bigint;
begin
  cid := public.ai_support_conversation(p_user);
  if coalesce(p_question,'') <> '' and not exists (
    select 1 from public.ai_messages where conversation_id = cid and role = 'user' and content = p_question and created_at > now() - interval '10 minutes'
  ) then
    insert into public.ai_messages(conversation_id, user_id, role, content) values (cid, p_user, 'user', p_question);
  end if;
  insert into public.ai_messages(conversation_id, user_id, role, content, provider) values (cid, p_user, 'assistant', p_answer, p_provider);
  update public.ai_conversations set updated_at = now() where id = cid;
  return cid;
end $$;

revoke all on function public.ai_support_conversation(uuid) from public;
revoke all on function public.support_file_report(text) from public;
revoke all on function public.ai_save_support_turn(uuid,text,text,text) from public;
grant execute on function public.support_file_report(text) to authenticated;
grant execute on function public.ai_support_conversation(uuid) to authenticated, service_role;
grant execute on function public.ai_save_support_turn(uuid,text,text,text) to service_role;
