-- ريأكشنز البوست: نوع لكل مستخدم (like/love/haha/wow/sad) بدل لايك واحد
alter table public.post_likes add column if not exists kind text not null default 'like';

alter table public.post_likes drop constraint if exists post_likes_kind_check;

alter table public.post_likes add constraint post_likes_kind_check check (kind in ('like','love','haha','wow','sad'));

CREATE OR REPLACE FUNCTION public.set_post_reaction(p_post bigint, p_kind text DEFAULT 'like')
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  me uuid := auth.uid();
  k text := lower(btrim(coalesce(p_kind, 'like')));
  cur text;
  n int;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if k not in ('like','love','haha','wow','sad') then raise exception 'bad_reaction'; end if;
  if not exists (select 1 from public.posts where id = p_post and deleted = false) then
    raise exception 'post_not_found';
  end if;
  select kind into cur from public.post_likes where post_id = p_post and user_id = me;
  if cur is not null and cur = k then
    -- نفس الريأكشن تاني = إلغاء
    delete from public.post_likes where post_id = p_post and user_id = me;
    k := '';
  elsif cur is null then
    insert into public.post_likes (post_id, user_id, kind) values (p_post, me, k);
  else
    update public.post_likes set kind = k where post_id = p_post and user_id = me;
  end if;
  select count(*) into n from public.post_likes where post_id = p_post;
  return jsonb_build_object('kind', k, 'liked', k <> '', 'likes', n);
end $function$;

CREATE OR REPLACE FUNCTION public.toggle_post_like(p_post bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  -- متوافق مع القديم: لايك عادي، والريأكشن بقى في set_post_reaction.
  return public.set_post_reaction(p_post, 'like');
end $function$;

CREATE OR REPLACE FUNCTION public.feed_posts(p_limit integer DEFAULT 50)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  with ids as (select unnest(public.my_circle_ids()) as uid),
  page as (
    select * from public.posts
    where deleted = false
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
        'author', jsonb_build_object('id', o.author_id, 'name', coalesce(pr2.name, ''), 'photo', pr2.photo)
      )
      from public.posts o left join public.profiles pr2 on pr2.id = o.author_id
      where o.id = p.shared_from
    ) end
  ) order by p.created_at desc), '[]'::jsonb)
  from page p left join public.profiles pr on pr.id = p.author_id
$function$;
