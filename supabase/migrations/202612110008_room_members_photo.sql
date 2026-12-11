-- أعضاء الغرفة في تفاصيلها: كمان معرّف الشخص وصورته، عشان الغرفة تعرض صورهم.
create or replace function public.study_room_detail(p_room bigint)
returns jsonb
language sql
stable security definer
set search_path to 'public'
as $function$
  select jsonb_build_object(
    'id', r.id,
    'name', r.name,
    'subject', coalesce(r.subject, ''),
    'owner_id', r.owner_id,
    'owner', r.owner_id = auth.uid(),
    'active', r.active,
    'visibility', r.visibility,
    'invite_code', case when r.owner_id = auth.uid() then coalesce(r.invite_code, '') else '' end,
    'goal_minutes', r.goal_minutes,
    'focus_started_at', r.focus_started_at,
    'focus_secs', case when r.focus_started_at is null then 0
                       else greatest(0, extract(epoch from (now() - r.focus_started_at))::int) end,
    'count', (select count(*) from study_room_members m
               where m.room_id = r.id and m.seen_at > now() - interval '3 minutes'),
    'studying', (select count(*) from study_room_members m
                  where m.room_id = r.id and m.seen_at > now() - interval '3 minutes' and m.focusing),
    'secs', coalesce((select sum(m.focused_secs + case when m.focusing and m.focus_from is not null
                              then greatest(0, extract(epoch from (now() - m.focus_from))::int) else 0 end)
                       from study_room_members m
                      where m.room_id = r.id and m.seen_at > now() - interval '3 minutes'), 0),
    'members', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', m2.user_id,
        'name', coalesce(pf.name, ''),
        'photo', coalesce(pf.photo, ''),
        'me', m2.user_id = auth.uid(),
        'host', m2.user_id = r.owner_id,
        'focusing', m2.focusing,
        'secs', m2.focused_secs + case when m2.focusing and m2.focus_from is not null
                  then greatest(0, extract(epoch from (now() - m2.focus_from))::int) else 0 end
      ) order by (m2.user_id = r.owner_id) desc, m2.joined_at)
      from study_room_members m2
      left join profiles pf on pf.id = m2.user_id
      where m2.room_id = r.id and m2.seen_at > now() - interval '3 minutes'
    ), '[]'::jsonb),
    'notes', coalesce((
      select jsonb_agg(jsonb_build_object('id', n.id, 'name', coalesce(pf3.name, ''), 'body', n.body,
        'at', n.created_at, 'me', n.user_id = auth.uid()) order by n.created_at desc)
      from study_room_notes n
      left join profiles pf3 on pf3.id = n.user_id
      where n.room_id = r.id
      limit 30
    ), '[]'::jsonb)
  )
  from study_rooms r
  where r.id = p_room;
$function$;
