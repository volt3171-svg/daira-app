-- v248: الفيد مابيقرأش الإعلانات. الإعلانات بتتقرأ من مسار واحد بس (Api.posts)
-- اللي بيفلتر is_announcement = true، وكارت «شارك من» بقى بيرجّع شارة التوثيق.
create or replace function public.feed_posts(p_limit integer default 50)
returns jsonb
language sql
stable security definer
set search_path to 'public'
as $function$
  with ids as (select unnest(public.my_circle_ids()) as uid),
  page as (
    select * from public.posts
    where deleted = false
      and is_announcement = false
      and (author_id is null or author_id in (select uid from ids))
    order by created_at desc
    limit greatest(1, least(coalesce(p_limit, 50), 100))
  )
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
    'my_reaction', coalesce((select l.kind from public.post_likes l where l.post_id = p.id and l.user_id = auth.uid()), ''),
    'comments', (select count(*) from public.post_comments c where c.post_id = p.id and c.deleted = false),
    'shares', (select count(*) from public.post_shares s where s.post_id = p.id),
    'liked', exists(select 1 from public.post_likes l where l.post_id = p.id and l.user_id = auth.uid()),
    'shared_from', case when p.shared_from is null then null else (
      select jsonb_build_object(
        'id', o.id,
        'body', coalesce(o.body, ''),
        'author', jsonb_build_object(
          'id', o.author_id,
          'name', coalesce(pr2.name, ''),
          'photo', pr2.photo,
          'verified_kind', coalesce(pr2.verified_kind, '')
        )
      )
      from public.posts o left join public.profiles pr2 on pr2.id = o.author_id
      where o.id = p.shared_from
    ) end
  ) order by p.created_at desc), '[]'::jsonb)
  from page p left join public.profiles pr on pr.id = p.author_id
$function$;
