-- صلاحيات القراءة/الكتابة لدالة التقييم (بتشتغل بمفتاح السيرفس)، وتوسيع admin_list_reports
-- بحقول الذكاء الاصطناعي، والسماح بمفتاح إعداد الرد الآلي من لوحة الإدارة.
grant select, update on public.reports to service_role;
grant select, insert, update on public.report_types to service_role;
grant select on public.ai_providers to service_role;
grant select on public.app_settings to service_role;

insert into public.app_settings(key, value) values ('ai_report_auto_reply', '1')
  on conflict (key) do nothing;

drop function if exists public.admin_list_reports(text);
create or replace function public.admin_list_reports(p_status text default null)
 returns table(id bigint, target_type text, target_id text, reason text, snapshot jsonb, status text, note text,
               created_at timestamptz, reporter text, target_deleted boolean,
               ai_type text, ai_severity text, ai_summary text, ai_action text, ai_reply text,
               ai_status text, needs_human boolean, ai_new_type boolean)
 language plpgsql security definer set search_path to 'public'
as $fn$
begin perform public._need('moderator');
  return query select r.id, r.target_type, r.target_id, r.reason, r.snapshot, r.status, r.note, r.created_at, u.name,
    case r.target_type when 'message' then coalesce((select m.deleted from public.messages m where m.id = r.target_id::bigint), true)
                       when 'group' then coalesce((select c.deleted from public.conversations c where c.id = r.target_id::bigint), true) else false end,
    r.ai_type, r.ai_severity, r.ai_summary, r.ai_action, r.ai_reply, r.ai_status, r.needs_human, r.ai_new_type
    from public.reports r join public.profiles u on u.id = r.reporter_id
    where p_status is null or r.status = p_status order by r.id desc limit 200;
end $fn$;
grant execute on function public.admin_list_reports(text) to authenticated, service_role;
