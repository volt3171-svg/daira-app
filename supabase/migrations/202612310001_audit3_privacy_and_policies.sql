-- تقرير الأمان الثالث (٣١ ديسمبر ٢٠٢٦) — الخصوصية والسياسات
-- كل ده مبني على فحص الكود الحقيقي والاستعلام على الداتابيز، مش على كلام التقرير.

-- ١) دالة واحدة تحدد مين يقدر يشوف بوستات صاحب معيّن:
--    صاحب الحساب نفسه أو حد في دايرته، ومع استبعاد المحظورين في الاتجاهين.
create or replace function public.can_see_author(a uuid)
returns boolean language sql stable security definer set search_path to 'public' as $$
  select a is null
     or a = auth.uid()
     or (
       a = any(public.my_circle_ids())
       and not exists (
         select 1 from public.blocks b
         where (b.blocker_id = auth.uid() and b.blocked_id = a)
            or (b.blocker_id = a and b.blocked_id = auth.uid())
       )
     )
$$;
revoke all on function public.can_see_author(uuid) from public;
grant execute on function public.can_see_author(uuid) to authenticated, service_role;

-- ٢) user_posts: بوستات صاحب الحساب تبقى لدايرته بس (زي الفيد).
create or replace function public.user_posts(p_id uuid, p_limit integer DEFAULT 30)
returns jsonb
language sql
stable security definer
set search_path to 'public'
as $fn$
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
      and public.can_see_author(p_id)
    order by created_at desc
    limit greatest(1, least(coalesce(p_limit, 30), 100))
  ) p
  left join public.profiles pr on pr.id = p.author_id;
$fn$;

-- ٣) تعليقات البوستات: قراءة للي يشوف صاحب البوست بس (كانت using (true)).
drop policy if exists post_comments_read on public.post_comments;
create policy post_comments_read on public.post_comments
  for select to authenticated
  using (exists (
    select 1 from public.posts p
    where p.id = post_comments.post_id
      and p.deleted = false
      and public.can_see_author(p.author_id)
  ));

-- ٤) صور البوستات والحالات: القراءة مربوطة بفولدر صاحبها (كانت bucket_id='posts' وبس).
drop policy if exists posts_images_read on storage.objects;
create policy posts_images_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'posts'
    and public.can_see_author(((storage.foldername(name))[1])::uuid)
  );

-- ٥) الحظر: كل واحد يشوف حظره هو بس (كانت using (true)).
drop policy if exists user_bans_self on public.user_bans;
create policy user_bans_self on public.user_bans
  for select to authenticated
  using (user_id = auth.uid());

-- ٦) إشعارات المنشن: القيد مكانش بيسمح بـmention فالإشعار كان بيتبلع.
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check
  check (kind in ('message','news','system','establishment','booking','plus',
                  'group_message','group_mention','friend_request','friend_accepted',
                  'mention','call'));

-- ٧) رسايل النظام: العميل مينفعش يزوّر event أو created_at.
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and not deleted
    and event is null
    and is_member(conv_id)
    and not dm_blocked(conv_id)
    and (
      char_length(text) > 0
      or image is not null
      or file_path is not null
      or (sticker is not null and sticker <> '')
      or (payload is not null and payload->>'share' = 'post' and coalesce(payload->>'id','') <> '')
    )
    and (image is null or (image like (conv_id::text || '/%') and position('..' in image) = 0))
    and (file_path is null or (file_path like (conv_id::text || '/%') and position('..' in file_path) = 0))
    and (file_name is null or (file_name not like '%/%' and file_name not like '%\%' and position('..' in file_name) = 0))
  );

create or replace function public.messages_stamp_created()
returns trigger language plpgsql security definer set search_path to 'public' as $$
begin
  if auth.uid() is not null then
    new.created_at := now();
  end if;
  return new;
end $$;
drop trigger if exists messages_stamp_created on public.messages;
create trigger messages_stamp_created before insert on public.messages
  for each row execute function public.messages_stamp_created();

-- ٨) البحث عن مستخدم بالإيميل للتسجيل (بدل listUsers أول ٢٠٠ حساب).
create or replace function public.user_by_email(p text)
returns table(id uuid, confirmed timestamptz)
language sql security definer set search_path = '' as $$
  select u.id, u.email_confirmed_at from auth.users u where lower(u.email) = lower(p) limit 1
$$;
revoke all on function public.user_by_email(text) from public;
revoke all on function public.user_by_email(text) from anon, authenticated;
grant execute on function public.user_by_email(text) to service_role;
