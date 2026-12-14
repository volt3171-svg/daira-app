-- Optional targeting metadata; no defaults and no guessed group location.
alter table public.conversations add column if not exists discovery_area text;
alter table public.conversations add column if not exists discovery_school text;

create or replace function public.signup_suggestions() returns jsonb
language sql stable security definer set search_path = public as $$
with me as (
  select id, lower(btrim(city)) as city, lower(btrim(school)) as school
  from public.profiles where id = auth.uid() and status = 'active'
), group_pool as (
  select c.id, c.name, c.kind,
    coalesce(me.school <> '' and lower(btrim(c.discovery_school)) = me.school, false) as school_match,
    coalesce(me.city <> '' and lower(btrim(c.discovery_area)) = me.city, false) as area_match,
    (select count(*) from public.messages m where m.conv_id = c.id and not m.deleted
      and nullif(m.event, '') is null and m.created_at >= now() - interval '14 days') as activity
  from me cross join public.conversations c
  where c.type = 'group' and c.is_public and not c.deleted
    and not exists (select from public.members m where m.conv_id=c.id and m.user_id=me.id)
    and not exists (select from public.removed r where r.conv_id=c.id and r.user_id=me.id)
), ranked_groups as (
  select id, name, kind, case when school_match then 'school' when area_match then 'area'
    when activity > 0 then 'active' else 'public' end as reason,
    row_number() over(order by school_match desc, area_match desc, activity desc, id desc) as rank
  from group_pool order by rank limit 4
), ranked_people as (
  select p.id, p.name, p.username,
    case when me.school <> '' and lower(btrim(p.school))=me.school then 'school' else 'area' end as reason,
    row_number() over(order by (me.school <> '' and lower(btrim(p.school))=me.school) desc, p.name, p.id) as rank
  from me cross join public.profiles p
  where p.status='active' and p.id<>me.id and nullif(p.username,'') is not null
    and ((me.school <> '' and lower(btrim(p.school))=me.school) or (me.city <> '' and lower(btrim(p.city))=me.city))
    and not exists (select from public.blocks b where (b.blocker_id,b.blocked_id) in ((me.id,p.id),(p.id,me.id)))
    and not exists (select from public.friendships f where (f.requester,f.addressee) in ((me.id,p.id),(p.id,me.id)))
  order by rank limit 4
)
select jsonb_build_object(
  'groups', coalesce((select jsonb_agg(to_jsonb(g)-'rank' order by g.rank) from ranked_groups g), '[]'::jsonb),
  'people', coalesce((select jsonb_agg(to_jsonb(p)-'rank' order by p.rank) from ranked_people p), '[]'::jsonb));
$$;
revoke all on function public.signup_suggestions() from public, anon;
grant execute on function public.signup_suggestions() to authenticated;

create or replace function public.join_suggested_group(p_id bigint) returns bigint
language plpgsql security definer set search_path = public as $$
begin
  perform public._need('user');
  perform 1 from public.conversations where id=p_id and type='group' and is_public and not deleted for share;
  if not found then raise exception 'not_found'; end if;
  return public.join_group(p_id);
end $$;
revoke all on function public.join_suggested_group(bigint) from public, anon;
grant execute on function public.join_suggested_group(bigint) to authenticated;
