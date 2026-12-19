-- The admin actions sheet reads the user's plan from admin_user_detail, but the
-- function never returned it, so the sheet fell back to "free" after every save
-- even when the write had landed. Return the stored plan with it.
create or replace function public.admin_user_detail(p_id uuid)
returns jsonb
language plpgsql
stable security definer
set search_path to 'public'
as $function$
declare p public.profiles%rowtype; sup boolean;
begin perform public._need('moderator'); sup := public.is_super();
  select * into p from public.profiles where id = p_id; if not found then raise exception 'not_found'; end if;
  return jsonb_build_object('id', p.id, 'name', p.name, 'bio', p.bio, 'city', p.city, 'school', p.school, 'points', p.points, 'role', p.role, 'status', p.status,
    'plan', p.plan, 'plan_kind', p.plan_kind, 'plan_until', p.plan_until,
    'phone', case when sup then p.phone end, 'email', case when sup then p.email end,
    'points_log', coalesce((select jsonb_agg(jsonb_build_object('delta', l.delta, 'reason', l.reason, 'created_at', l.created_at, 'admin', a.name) order by l.id desc) from (select * from public.points_log where user_id = p_id order by id desc limit 30) l join public.profiles a on a.id = l.admin_id), '[]'),
    'reports_against', coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'reason', r.reason, 'status', r.status) order by r.id desc) from public.reports r where r.target_type = 'user' and r.target_id = p_id::text), '[]'));
end $function$;
