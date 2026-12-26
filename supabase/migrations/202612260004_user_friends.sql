-- أصحاب أي شخص (مش أنا بس): بيغذي تبويب «أصحاب» في البروفايل.
create or replace function public.user_friends(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', o.id,
    'name', o.name,
    'username', o.username,
    'photo', o.photo,
    'city', o.city,
    'verified_kind', coalesce(o.verified_kind, '')
  ) order by o.name), '[]'::jsonb)
  from (
    select p.id, p.name, p.username, p.photo, p.city, p.verified_kind
    from public.friendships f
    join public.profiles p
      on p.id = case when f.requester = p_id then f.addressee else f.requester end
    where f.status = 'accepted'
      and p_id in (f.requester, f.addressee)
      and p.status = 'active'
  ) o
  where public.me_active();
$function$;

grant execute on function public.user_friends(uuid) to authenticated;
