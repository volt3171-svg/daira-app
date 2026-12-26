-- منشن: استخراج @username من نص البوست/التعليق وإشعار المذكور

CREATE OR REPLACE FUNCTION public._notify_mentions(p_text text, p_kind text, p_ref text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  me uuid := auth.uid();
  r record;
begin
  if me is null or coalesce(btrim(p_text), '') = '' then return; end if;
  for r in
    select distinct p.id
    from regexp_matches(p_text,
        '(?<![A-Za-z0-9_.%+@-])@([A-Za-z][A-Za-z0-9_]{2,19})(?![A-Za-z0-9_])', 'g') as m(parts)
    join public.profiles p on lower(coalesce(p.username, '')) = lower(m.parts[1])
    where p.status = 'active' and p.id <> me
  loop
    begin
      insert into public.notifications(user_id, kind, title, body, ref, actor)
      values (r.id, 'mention', 'حد عملك منشن',
              case p_kind when 'post' then 'عمل لك منشن في بوست.' else 'عمل لك منشن في تعليق.' end,
              p_ref, me);
    exception when others then null;
    end;
  end loop;
end $function$;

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
  values (left(body, 80), body, me, imgs, false)
  returning id into new_id;
  perform public._notify_mentions(body, 'post', new_id::text);
  return jsonb_build_object('id', new_id);
end $function$;

CREATE OR REPLACE FUNCTION public.add_post_comment(p_post bigint, p_body text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
  perform public._notify_mentions(body, 'comment', new_id::text);
  return jsonb_build_object('id', new_id);
end $function$;
