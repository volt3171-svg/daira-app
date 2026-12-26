-- «دايرتي»: بوستات + لايك + تعليق + شير.
-- كل حاجة بتتنفذ من RPCs بـsecurity definer، فالـRLS على الجداول بيقفل
-- الوصول المباشر من العميل وبيسيب القواعد في مكان واحد.
-- اتأكدت من الشيم الحي: posts فيه author_id خلاص، وmy_friends() بترجع jsonb
-- من friendships (requester/addressee/status='accepted')، فmy_circle_ids()
-- بتقرا friendships مباشرة.

-- ١) أعمدة البوست
alter table public.posts add column if not exists author_id uuid references auth.users(id) on delete cascade;
alter table public.posts add column if not exists images text[] not null default '{}';
alter table public.posts add column if not exists shared_from bigint references public.posts(id) on delete set null;
create index if not exists posts_created_idx on public.posts (created_at desc);
create index if not exists posts_author_idx on public.posts (author_id, created_at desc);

-- ٢) لايك / تعليق / شير
create table if not exists public.post_likes (
  post_id bigint not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);
create index if not exists post_likes_post_idx on public.post_likes (post_id);

create table if not exists public.post_comments (
  id bigint generated always as identity primary key,
  post_id bigint not null references public.posts(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 2000),
  created_at timestamptz not null default now(),
  deleted boolean not null default false
);
create index if not exists post_comments_post_idx on public.post_comments (post_id, created_at);

create table if not exists public.post_shares (
  id bigint generated always as identity primary key,
  post_id bigint not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  conv_id bigint,
  created_at timestamptz not null default now()
);
create index if not exists post_shares_post_idx on public.post_shares (post_id);

alter table public.post_likes enable row level security;
alter table public.post_comments enable row level security;
alter table public.post_shares enable row level security;

drop policy if exists post_likes_mine on public.post_likes;
create policy post_likes_mine on public.post_likes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists post_comments_read on public.post_comments;
create policy post_comments_read on public.post_comments for select to authenticated
  using (true);

drop policy if exists post_shares_mine on public.post_shares;
create policy post_shares_mine on public.post_shares for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select on public.post_likes, public.post_comments, public.post_shares to authenticated;

-- ٣) الدايرة: أنا + أصحابي (نفس friendships اللي my_friends() بتقرا منها)
create or replace function public.my_circle_ids()
returns uuid[] language sql stable security definer set search_path to 'public' as $$
  select coalesce(array_agg(distinct x), array[auth.uid()])
  from (
    select auth.uid() as x
    union all
    select case when f.requester = auth.uid() then f.addressee else f.requester end
    from public.friendships f
    where f.status = 'accepted' and auth.uid() in (f.requester, f.addressee)
  ) s
  where x is not null
$$;
grant execute on function public.my_circle_ids() to authenticated;

-- ٤) الفيد: بوستاتي وبوستات دايرتي، مع العدادات وحالة اللايك
-- بيرجع jsonb array عشان التطبيق يستلم لستة مباشرة من غير أي wrapper.
drop function if exists public.feed_posts(int);
create or replace function public.feed_posts(p_limit int default 50)
returns jsonb language sql stable security definer set search_path to 'public' as $$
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
$$;
grant execute on function public.feed_posts(int) to authenticated;

-- ٥) نشر بوست
create or replace function public.create_post(p_body text, p_images text[] default '{}')
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare
  me uuid := auth.uid();
  body text := btrim(coalesce(p_body, ''));
  imgs text[] := coalesce(p_images, '{}');
  new_id bigint;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if body = '' and coalesce(array_length(imgs, 1), 0) = 0 then raise exception 'empty_post'; end if;
  if char_length(body) > 5000 then raise exception 'post_too_long'; end if;
  if coalesce(array_length(imgs, 1), 0) > 6 then raise exception 'too_many_images'; end if;
  insert into public.posts (title, body, author_id, images)
  values (left(body, 80), body, me, imgs)
  returning id into new_id;
  return jsonb_build_object('id', new_id);
end $$;
grant execute on function public.create_post(text, text[]) to authenticated;

-- ٦) لايك / إلغاء لايك
create or replace function public.toggle_post_like(p_post bigint)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare
  me uuid := auth.uid();
  has boolean;
  n int;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if not exists (select 1 from public.posts where id = p_post and deleted = false) then
    raise exception 'post_not_found';
  end if;
  select exists(select 1 from public.post_likes where post_id = p_post and user_id = me) into has;
  if has then
    delete from public.post_likes where post_id = p_post and user_id = me;
  else
    insert into public.post_likes (post_id, user_id) values (p_post, me) on conflict do nothing;
  end if;
  select count(*) into n from public.post_likes where post_id = p_post;
  return jsonb_build_object('liked', not has, 'likes', n);
end $$;
grant execute on function public.toggle_post_like(bigint) to authenticated;

-- ٧) تعليقات
drop function if exists public.post_comments_list(bigint);
create or replace function public.post_comments_list(p_post bigint)
returns jsonb language sql stable security definer set search_path to 'public' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', c.id,
    'body', c.body,
    'created_at', c.created_at,
    'author', jsonb_build_object('id', c.author_id, 'name', coalesce(pr.name, ''), 'photo', pr.photo)
  ) order by c.created_at asc), '[]'::jsonb)
  from public.post_comments c left join public.profiles pr on pr.id = c.author_id
  where c.post_id = p_post and c.deleted = false
$$;
grant execute on function public.post_comments_list(bigint) to authenticated;

create or replace function public.add_post_comment(p_post bigint, p_body text)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare
  me uuid := auth.uid();
  body text := btrim(coalesce(p_body, ''));
  new_id bigint;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if body = '' then raise exception 'empty_comment'; end if;
  if char_length(body) > 2000 then raise exception 'comment_too_long'; end if;
  if not exists (select 1 from public.posts where id = p_post and deleted = false) then
    raise exception 'post_not_found';
  end if;
  insert into public.post_comments (post_id, author_id, body) values (p_post, me, body) returning id into new_id;
  return jsonb_build_object('id', new_id);
end $$;
grant execute on function public.add_post_comment(bigint, text) to authenticated;

-- ٨) شير: بيتسجل مرة لكل شير، ولو اتبعت في شات بيتحفظ معاه
create or replace function public.share_post(p_post bigint, p_conv bigint default null)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare
  me uuid := auth.uid();
  n int;
begin
  if me is null then raise exception 'not_logged_in'; end if;
  if not exists (select 1 from public.posts where id = p_post and deleted = false) then
    raise exception 'post_not_found';
  end if;
  insert into public.post_shares (post_id, user_id, conv_id) values (p_post, me, p_conv);
  select count(*) into n from public.post_shares where post_id = p_post;
  return jsonb_build_object('shares', n);
end $$;
grant execute on function public.share_post(bigint, bigint) to authenticated;

-- ٩) بكت صور البوستات
insert into storage.buckets (id, name, public) values ('posts', 'posts', false)
on conflict (id) do nothing;

drop policy if exists posts_images_write on storage.objects;
create policy posts_images_write on storage.objects for insert to authenticated
  with check (bucket_id = 'posts' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists posts_images_read on storage.objects;
create policy posts_images_read on storage.objects for select to authenticated
  using (bucket_id = 'posts');
