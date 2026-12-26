-- شارة التوثيق في الإشعارات: عمود actor + تعبئة من التريجرات + رجوع آمن للقديم
alter table public.notifications add column if not exists actor uuid references public.profiles(id) on delete set null;
create index if not exists notifications_actor_idx on public.notifications(actor);

CREATE OR REPLACE FUNCTION public._notify_call()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare caller_name text;
begin
  if new.status <> 'ringing' then return new; end if;
  select coalesce(nullif(trim(name),''),'حد') into caller_name from public.profiles where id = new.caller;
  insert into public.notifications(user_id, kind, title, body, ref, actor)
  values (new.callee, 'call',
    case new.kind when 'video' then 'مكالمة فيديو واردة' else 'مكالمة صوتية واردة' end,
    coalesce(caller_name,'حد') || ' بيتصل بيك', new.id::text, new.caller);
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public._notify_friendship()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  actor uuid;
  recipient uuid;
  notification_kind text;
  actor_name text;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    actor := new.requester;
    recipient := new.addressee;
    notification_kind := 'friend_request';
  elsif tg_op = 'UPDATE' and old.status = 'pending' and new.status = 'accepted' then
    actor := new.addressee;
    recipient := new.requester;
    notification_kind := 'friend_accepted';
  else
    return new;
  end if;
  if not exists (select from public.profiles where id = recipient and status = 'active') or
     exists (select from public.blocks b where (b.blocker_id, b.blocked_id) in ((actor, recipient), (recipient, actor))) then
    return new;
  end if;
  select coalesce(nullif(trim(name), ''), 'حد') into actor_name from public.profiles where id = actor;
  insert into public.notifications(user_id, kind, title, body, ref, actor)
  values (recipient, notification_kind,
    case notification_kind when 'friend_request' then 'طلب صداقة جديد' else 'طلب الصداقة اتقبل' end,
    case notification_kind when 'friend_request' then coalesce(actor_name, 'حد') || ' بعتلك طلب صداقة' else coalesce(actor_name, 'حد') || ' قبل طلب صداقتك' end,
    actor::text, actor);
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public._notify_message()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  sender_name text;
  chat record;
  preview text;
begin
  if coalesce(new.deleted, false) or nullif(new.event, '') is not null then return new; end if;
  select c.type, c.name into chat from public.conversations c where c.id = new.conv_id and not c.deleted;
  if not found then return new; end if;
  select coalesce(nullif(trim(name), ''), 'حد') into sender_name from public.profiles where id = new.sender_id;
  preview := case when nullif(new.text, '') is not null then left(new.text, 140)
    when new.file_name is not null then 'ملف: ' || left(new.file_name, 100)
    when new.image is not null then 'صورة'
    when new.sticker is not null then 'ستيكر'
    else 'رسالة' end;
  insert into public.notifications(user_id, kind, title, body, ref, actor)
  select m.user_id,
    case when chat.type <> 'group' then 'message'
      when p.username in (select lower(a.parts[1]) from regexp_matches(coalesce(new.text, ''), '(?<![A-Za-z0-9_.%+@-])@([A-Za-z][A-Za-z0-9_]{2,19})(?![A-Za-z0-9_])', 'g') as a(parts))
        then 'group_mention'
      else 'group_message' end,
    case when chat.type = 'group' then coalesce(nullif(chat.name, ''), 'الجروب') else coalesce(sender_name, 'رسالة جديدة') end,
    case when chat.type = 'group' then coalesce(sender_name, 'حد') || ': ' || preview else preview end,
    new.conv_id::text,
    new.sender_id
  from public.members m join public.profiles p on p.id = m.user_id and p.status = 'active'
  where m.conv_id = new.conv_id and m.user_id <> new.sender_id
    and not exists (select 1 from public.removed r where r.conv_id = new.conv_id and r.user_id = m.user_id)
    and not exists (select 1 from public.blocks b where (b.blocker_id, b.blocked_id) in ((new.sender_id, m.user_id), (m.user_id, new.sender_id)));
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public._notify_post()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if coalesce(new.deleted, false) then return new; end if;
  insert into public.notifications(user_id, kind, title, body, ref, actor)
  select p.id, 'news', new.title, left(new.body, 140), new.id::text, new.author_id
  from public.profiles p where p.status = 'active';
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public.my_notifications(p_limit integer DEFAULT 50)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := auth.uid();
begin
  perform public._need('user');
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', n.id, 'kind', n.kind, 'title', n.title, 'body', n.body, 'ref', n.ref,
      'read', n.read_at is not null, 'created_at', n.created_at,
      'actor', case when a.id is null then null else jsonb_build_object(
        'id', a.id, 'name', a.name, 'verified_kind', a.verified_kind) end) order by n.created_at desc)
    from (select * from public.notifications where user_id = me
          order by created_at desc limit greatest(1, least(coalesce(p_limit, 50), 100))) n left join public.profiles a on a.id = n.actor), '[]'::jsonb);
end $function$;

-- رجوع للقديم: نعبّي اللي ينفع نعرف صاحبه من غير ما نلمس نص الإشعار
update public.notifications n set actor = c.caller from public.calls c where n.actor is null and n.kind = 'call' and c.id::text = n.ref;
update public.notifications n set actor = b.user_id from public.bookings b where n.actor is null and n.kind = 'booking' and b.id::text = n.ref;
update public.notifications n set actor = p.author_id from public.posts p where n.actor is null and n.kind = 'news' and p.id::text = n.ref;
update public.notifications set actor = ref::uuid where actor is null and kind in ('friend_request','friend_accepted') and ref ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and exists (select 1 from public.profiles p where p.id = ref::uuid);
