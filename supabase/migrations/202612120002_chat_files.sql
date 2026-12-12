-- مشاركة الملفات في الشات: مسار الملف واسمه وحجمه على الرسالة،
-- وبكت الشات بقى يقبل مستندات مش صور بس.

alter table public.messages add column if not exists file_path text;
alter table public.messages add column if not exists file_name text;
alter table public.messages add column if not exists file_size bigint;

-- رسالة فيها ملف من غير نص: لازم تعدّي سياسة الإدراج.
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert to public
with check (
  sender_id = auth.uid()
  and not deleted
  and is_member(conv_id)
  and not dm_blocked(conv_id)
  and (
    char_length(text) > 0
    or image is not null
    or file_path is not null
    or (sticker is not null and sticker <> '')
  )
  and (image is null or image like (conv_id::text || '/%'))
  and (file_path is null or file_path like (conv_id::text || '/%'))
);

-- البكت: مستندات + صوت + فيديو، وسقف ٢٠ ميجا.
update storage.buckets
set allowed_mime_types = array[
      'image/jpeg','image/png','image/webp','image/gif',
      'application/pdf',
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.ms-excel',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'application/vnd.ms-powerpoint',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'text/plain','text/csv',
      'application/zip','application/x-rar-compressed',
      'audio/mpeg','audio/mp4','audio/aac','audio/ogg','audio/wav',
      'video/mp4','video/quicktime',
      'application/octet-stream'
    ],
    file_size_limit = 20971520
where id = 'chat';

-- الإشعار: لو الرسالة ملف، النص يبان فيه اسم الملف بدل «رسالة».
create or replace function public._notify_message()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare nm text;
begin
  if coalesce(new.deleted, false) then return new; end if;
  select coalesce(nullif(trim(p.name), ''), 'حد') into nm from public.profiles p where p.id = new.sender_id;
  insert into public.notifications(user_id, kind, title, body, ref)
  select m.user_id, 'message', coalesce(nm, 'رسالة جديدة'),
         case when new.text <> '' then left(new.text, 140)
              when new.file_name is not null then 'ملف: ' || new.file_name
              when new.image is not null then 'صورة'
              else 'رسالة' end,
         new.conv_id::text
  from public.members m
  where m.conv_id = new.conv_id
    and m.user_id <> new.sender_id
    and not exists (select 1 from public.removed r where r.conv_id = new.conv_id and r.user_id = m.user_id);
  return new;
end $function$;

-- الرد على ملف: المقتبس يبان فيه اسم الملف.
create or replace function public.messages_fill_reply()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare r record;
begin
  if new.reply_to is null then
    new.reply_name := null; new.reply_snip := null; new.reply_image := null;
    return new;
  end if;
  select x.text, x.image, x.file_name, x.deleted, p.name as nm into r
    from public.messages x left join public.profiles p on p.id = x.sender_id
    where x.id = new.reply_to and x.conv_id = new.conv_id;
  if not found or r.deleted then
    new.reply_to := null; new.reply_name := null; new.reply_snip := null; new.reply_image := null;
  else
    new.reply_name := r.nm;
    new.reply_snip := left(coalesce(nullif(r.text, ''), case when r.file_name is not null then r.file_name else '' end), 140);
    new.reply_image := (r.image is not null);
  end if;
  return new;
end $function$;

-- قائمة المحادثات: آخر رسالة لو ملف تبان «ملف» مش «ستيكر».
drop function if exists public.my_conversations();
create function public.my_conversations()
 returns table(id bigint, type text, name text, kind text, description text, my_role text, other_id uuid, photo text, unread bigint, members bigint, last_id bigint, last_text text, last_image text, last_sender text, last_at timestamp with time zone, pinned_at timestamp with time zone, last_file text)
 language sql
 stable security definer
 set search_path to 'public'
as $function$
  select c.id, c.type, case when c.type = 'dm' then op.name else c.name end, c.kind, c.description, m.role, o.user_id,
    case when c.type = 'dm' then op.photo else c.photo end,
    (select count(*) from public.messages x where x.conv_id = c.id and x.id > m.last_read_id and not x.deleted and x.sender_id <> auth.uid()
       and not exists(select 1 from public.blocks b where b.blocker_id = auth.uid() and b.blocked_id = x.sender_id)
       and not exists(select 1 from public.message_hides h where h.message_id = x.id and h.user_id = auth.uid())),
    (select count(*) from public.members mm where mm.conv_id = c.id),
    l.id, l.text, l.image, lp.name, l.created_at, m.pinned_at, l.file_name
  from public.members m
  join public.conversations c on c.id = m.conv_id and not c.deleted
  left join lateral (select user_id from public.members where conv_id = c.id and user_id <> auth.uid() limit 1) o on c.type = 'dm'
  left join public.profiles op on op.id = o.user_id
  left join lateral (select x.* from public.messages x where x.conv_id = c.id and not x.deleted
       and not exists(select 1 from public.blocks b where b.blocker_id = auth.uid() and b.blocked_id = x.sender_id)
       and not exists(select 1 from public.message_hides h where h.message_id = x.id and h.user_id = auth.uid()) order by x.id desc limit 1) l on true
  left join public.profiles lp on lp.id = l.sender_id
  where m.user_id = auth.uid() and public.me_active()
    and not (m.cleared_at is not null and l.id is null)
  order by m.pinned_at desc nulls last, coalesce(l.id, 0) desc
$function$;
