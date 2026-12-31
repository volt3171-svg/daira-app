-- «رد» على التعليقات + لايك للتعليق (٣١ ديسمبر ٢٠٢٦)
-- الرد بيتحفظ بـparent_id على التعليق الأصلي، وبيظهر تحته في التطبيق.
-- الرد على رد بيتعلّق على الجذر (مستوى واحد بس) زي فيسبوك.

alter table public.post_comments
  add column if not exists parent_id bigint references public.post_comments(id) on delete cascade;
create index if not exists post_comments_parent_idx on public.post_comments (parent_id);

create table if not exists public.post_comment_likes (
  comment_id bigint not null references public.post_comments(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (comment_id, user_id)
);
create index if not exists post_comment_likes_comment_idx
  on public.post_comment_likes (comment_id);

alter table public.post_comment_likes enable row level security;

drop policy if exists post_comment_likes_mine on public.post_comment_likes;
create policy post_comment_likes_mine on public.post_comment_likes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select on public.post_comment_likes to authenticated;

-- اللستة بقت بترجّع parent_id وحالة اللايك وعدده، وشكل صاحب التعليق بالتوثيق
drop function if exists public.post_comments_list(bigint);
create or replace function public.post_comments_list(p_post bigint)
returns jsonb language sql stable security definer set search_path to 'public' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', c.id,
    'body', c.body,
    'created_at', c.created_at,
    'parent_id', c.parent_id,
    'author', jsonb_build_object(
      'id', c.author_id,
      'name', coalesce(pr.name, ''),
      'photo', pr.photo,
      'verified_kind', coalesce(pr.verified_kind, '')
    ),
    'likes', (select count(*) from public.post_comment_likes l where l.comment_id = c.id),
    'liked', exists(select 1 from public.post_comment_likes l where l.comment_id = c.id and l.user_id = auth.uid())
  ) order by c.created_at asc), '[]'::jsonb)
  from public.post_comments c left join public.profiles pr on pr.id = c.author_id
  join public.posts p on p.id = c.post_id
  where c.post_id = p_post and c.deleted = false
    -- الدالة SECURITY DEFINER فبتتخطى RLS، فشرط الخصوصية لازم يكون جواها:
    -- تعليقات بوست بيشوفها بس اللي يشوف صاحبه (دايرته) زي باقي البوستات.
    and p.deleted = false and public.can_see_author(p.author_id)
$$;
grant execute on function public.post_comments_list(bigint) to authenticated;

drop function if exists public.add_post_comment(bigint, text);
create or replace function public.add_post_comment(p_post bigint, p_body text, p_parent bigint default null)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare
  me uuid := auth.uid();
  body text := btrim(coalesce(p_body, ''));
  new_id bigint;
  root bigint;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if body = '' then raise exception 'empty_comment'; end if;
  if char_length(body) > 2000 then raise exception 'comment_too_long'; end if;
  if not exists (
    select 1 from public.posts p
    where p.id = p_post and p.deleted = false and public.can_see_author(p.author_id)
  ) then
    raise exception 'post_not_found';
  end if;
  if p_parent is not null then
    select coalesce(c.parent_id, c.id) into root
    from public.post_comments c
    where c.id = p_parent and c.post_id = p_post and c.deleted = false;
    if root is null then raise exception 'comment_not_found'; end if;
  end if;
  insert into public.post_comments (post_id, author_id, body, parent_id)
  values (p_post, me, body, root) returning id into new_id;
  return jsonb_build_object('id', new_id, 'parent_id', root);
end $$;
grant execute on function public.add_post_comment(bigint, text, bigint) to authenticated;

drop function if exists public.toggle_comment_like(bigint);
create or replace function public.toggle_comment_like(p_comment bigint)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare
  me uuid := auth.uid();
  n int;
  on_ boolean;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if not exists (select 1 from public.post_comments where id = p_comment and deleted = false) then
    raise exception 'comment_not_found';
  end if;
  delete from public.post_comment_likes where comment_id = p_comment and user_id = me;
  if found then
    on_ := false;
  else
    insert into public.post_comment_likes (comment_id, user_id) values (p_comment, me);
    on_ := true;
  end if;
  select count(*) into n from public.post_comment_likes where comment_id = p_comment;
  return jsonb_build_object('liked', on_, 'likes', n);
end $$;
grant execute on function public.toggle_comment_like(bigint) to authenticated;
