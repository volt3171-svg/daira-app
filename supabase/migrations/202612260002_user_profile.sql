create or replace function public.user_posts(p_id uuid, p_limit int default 30)
returns jsonb language sql stable security definer set search_path = 'public' as $f$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', p.id,
    'body', coalesce(p.body, ''),
    'images', to_jsonb(p.images),
    'created_at', p.created_at,
    'author', jsonb_build_object(
      'id', p.author_id,
      'name', coalesce(pr.name, ''),
      'photo', pr.photo,
      'verified_kind', coalesce(pr.verified_kind, '')
    ),
    'likes', (select count(*) from public.post_likes l where l.post_id = p.id),
    'comments', (select count(*) from public.post_comments c where c.post_id = p.id and c.deleted = false),
    'shares', (select count(*) from public.post_shares s where s.post_id = p.id),
    'liked', exists(select 1 from public.post_likes l where l.post_id = p.id and l.user_id = auth.uid()),
    'shared_from', null
  ) order by p.created_at desc), '[]'::jsonb)
  from (
    select * from public.posts
    where author_id = p_id and deleted = false and public.me_active()
    order by created_at desc
    limit greatest(1, least(coalesce(p_limit, 30), 100))
  ) p
  left join public.profiles pr on pr.id = p.author_id;
$f$;

create or replace function public.user_profile_stats(p_id uuid)
returns jsonb language sql stable security definer set search_path = 'public' as $f$
  select jsonb_build_object(
    'points', coalesce((select points from public.profiles where id = p_id), 0),
    'rating', 0,
    'matches', (select count(*) from public.bookings b
                 where b.user_id = p_id and coalesce(b.status, '') <> 'cancelled'),
    'minutes', coalesce((select sum(coalesce(s.minutes, 0)) from public.study_sessions s
                 where s.user_id = p_id and coalesce(s.discarded, false) = false
                   and (s.created_at at time zone 'UTC')::date = (now() at time zone 'UTC')::date), 0)
  )
  where public.me_active();
$f$;

grant execute on function public.user_posts(uuid, int) to authenticated;
grant execute on function public.user_profile_stats(uuid) to authenticated;
