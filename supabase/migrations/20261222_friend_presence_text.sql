-- friend presence takes the member's own words: a friend's name inside the question is enough
drop function if exists public.friend_presence(text);
create or replace function public.friend_presence(p_text text)
returns jsonb language plpgsql stable security definer set search_path to 'public' as $$
declare me uuid := auth.uid(); f record; t text;
begin
  perform public._need('user');
  t := lower(btrim(coalesce(p_text, '')));
  select p.id, p.name, p.username, p.last_seen_at into f
    from public.friendships fr
    join public.profiles p on p.id = case when fr.requester = me then fr.addressee else fr.requester end
   where fr.status = 'accepted' and (fr.requester = me or fr.addressee = me)
     and (
       (coalesce(p.username,'') <> '' and position(lower(p.username) in t) > 0)
       or (coalesce(p.name,'') <> '' and position(lower(p.name) in t) > 0)
       or exists (
         select 1 from regexp_split_to_table(t, '\s+') w
          where length(w) >= 3
            and (position(w in lower(p.name)) > 0 or position(w in lower(coalesce(p.username,''))) > 0)
       )
     )
   order by length(p.name) desc
   limit 1;
  if f.id is null then return jsonb_build_object('found', false); end if;
  return jsonb_build_object('found', true, 'name', f.name, 'username', f.username,
    'online', f.last_seen_at is not null and f.last_seen_at > now() - interval '5 minutes',
    'last_seen_minutes', case when f.last_seen_at is null then null
                              else floor(extract(epoch from (now() - f.last_seen_at)) / 60)::int end);
end $$;
grant execute on function public.friend_presence(text) to authenticated, service_role;
notify pgrst, 'reload schema';
