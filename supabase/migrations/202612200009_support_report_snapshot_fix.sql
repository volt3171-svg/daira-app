-- snapshot في reports مش NULL، فلازم {} لما مفيش صورة
create or replace function public.support_file_report(p_text text, p_image text default null)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare uid uuid := auth.uid(); cid bigint; rid bigint; t text; snap jsonb;
begin
  if uid is null then raise exception 'unauthorized'; end if;
  t := btrim(coalesce(p_text,''));
  if t = '' and coalesce(p_image,'') <> '' then t := 'بلاغ بصورة'; end if;
  if char_length(t) < 3 then raise exception 'too_short'; end if;
  if char_length(t) > 500 then t := left(t,500); end if;
  snap := case when coalesce(p_image,'') = '' then '{}'::jsonb else jsonb_build_object('image', p_image) end;
  cid := public.ai_support_conversation(uid);
  insert into public.reports(reporter_id, target_type, target_id, reason, snapshot)
    values (uid, 'support', uid::text, t, snap) returning id into rid;
  insert into public.ai_messages(conversation_id, user_id, role, content, options)
    values (cid, uid, 'user', t,
            case when coalesce(p_image,'') = '' then null else jsonb_build_object('image', p_image) end);
  update public.ai_conversations set updated_at = now() where id = cid;
  return jsonb_build_object('conversation_id', cid, 'report_id', rid);
end $$;
revoke all on function public.support_file_report(text,text) from public;
grant execute on function public.support_file_report(text,text) to authenticated;
