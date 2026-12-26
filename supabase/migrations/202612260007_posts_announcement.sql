-- بوستات المستخدمين تفضل بوستات: عمود واحد بيفرّق بين البوست والإعلان
alter table public.posts add column if not exists is_announcement boolean not null default false;
-- اللي كاتبه أدمن/سوبر أدمن هو الإعلان بس
update public.posts p set is_announcement = true where exists (select 1 from public.profiles pr where pr.id = p.author_id and pr.role in ('admin','super_admin'));
-- بوستات المستخدمين من غير عنوان (العنوان هو اللي كان بيخليها تبان «خبر»)
update public.posts set title = '' where not is_announcement;
CREATE OR REPLACE FUNCTION public.create_post(p_body text, p_images text[] DEFAULT '{}'::text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
  insert into public.posts (title, body, author_id, images, is_announcement)
  values ('', body, me, imgs, false)
  returning id into new_id;
  return jsonb_build_object('id', new_id);
end $function$;

CREATE OR REPLACE FUNCTION public.admin_create_post(p_title text, p_body text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare pid bigint;
begin perform public._need('super_admin');
  p_title := trim(coalesce(p_title, '')); p_body := trim(coalesce(p_body, ''));
  if p_title = '' or p_body = '' then raise exception 'bad_request'; end if;
  insert into public.posts(title, body, author_id, is_announcement)
  values (p_title, p_body, auth.uid(), true) returning id into pid;
  perform public._audit('post.create', 'post', pid::text, jsonb_build_object('title', p_title));
  return pid;
end $function$;

CREATE OR REPLACE FUNCTION public._notify_post()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  -- الإشعار بيمشي للإعلانات بس (بوستات الأدمن)، مش لبوستات المستخدمين.
  if coalesce(new.deleted, false) or not coalesce(new.is_announcement, false) then return new; end if;
  insert into public.notifications(user_id, kind, title, body, ref, actor)
  select p.id, 'news', new.title, left(new.body, 140), new.id::text, new.author_id
  from public.profiles p where p.status = 'active';
  return new;
end $function$;

-- إشعارات «خبر» اللي اتولدت غلط من بوستات المستخدمين تتشال
delete from public.notifications n using public.posts p where n.kind = 'news' and p.id::text = n.ref and not p.is_announcement;

-- تصحيح: اللي بيفرّق هو مسار الإنشاء مش دور الكاتب (صاحب الحساب نفسه سوبر أدمن)،
-- فالإعلانات بس هي اللي بتتكتب من لوحة الأدمن (admin_create_post).
update public.posts set is_announcement = false where is_announcement and title <> '' and not exists (select 1 from public.audit_log a where a.action = 'post.create' and a.entity = 'post' and a.entity_id = public.posts.id::text);
