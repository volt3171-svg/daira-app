-- Preserve all existing notification kinds while adding the new routes.
alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check
  check (kind in ('message', 'news', 'system', 'establishment', 'booking', 'plus',
    'group_message', 'group_mention', 'friend_request', 'friend_accepted'));

-- Keep one notification per message per recipient, including group mentions.
create or replace function public._notify_message()
returns trigger language plpgsql security definer set search_path = public
as $$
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
  insert into public.notifications(user_id, kind, title, body, ref)
  select m.user_id,
    case when chat.type <> 'group' then 'message'
      when p.username in (select lower(a.parts[1]) from regexp_matches(coalesce(new.text, ''), '(?<![A-Za-z0-9_.%+@-])@([A-Za-z][A-Za-z0-9_]{2,19})(?![A-Za-z0-9_])', 'g') as a(parts))
        then 'group_mention'
      else 'group_message' end,
    case when chat.type = 'group' then coalesce(nullif(chat.name, ''), 'الجروب') else coalesce(sender_name, 'رسالة جديدة') end,
    case when chat.type = 'group' then coalesce(sender_name, 'حد') || ': ' || preview else preview end,
    new.conv_id::text
  from public.members m join public.profiles p on p.id = m.user_id and p.status = 'active'
  where m.conv_id = new.conv_id and m.user_id <> new.sender_id
    and not exists (select 1 from public.removed r where r.conv_id = new.conv_id and r.user_id = m.user_id)
    and not exists (select 1 from public.blocks b where (b.blocker_id, b.blocked_id) in ((new.sender_id, m.user_id), (m.user_id, new.sender_id)));
  return new;
end $$;

create or replace function public._notify_friendship()
returns trigger language plpgsql security definer set search_path = public
as $$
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
  insert into public.notifications(user_id, kind, title, body, ref)
  values (recipient, notification_kind,
    case notification_kind when 'friend_request' then 'طلب صداقة جديد' else 'طلب الصداقة اتقبل' end,
    case notification_kind when 'friend_request' then coalesce(actor_name, 'حد') || ' بعتلك طلب صداقة' else coalesce(actor_name, 'حد') || ' قبل طلب صداقتك' end,
    actor::text);
  return new;
end $$;
revoke execute on function public._notify_friendship() from public, anon, authenticated;

drop trigger if exists notify_friendship on public.friendships;
create trigger notify_friendship after insert or update of status on public.friendships for each row
execute function public._notify_friendship();

-- Add the notification ID and intended recipient to authenticate the navigation context.
create or replace function public._push_notification()
returns trigger language plpgsql security definer set search_path = public
as $$
declare secret text;
begin
  select value into secret from public.app_settings where key = 'push_secret';
  if secret is null or secret = '' then return new; end if;
  begin
    perform net.http_post(
      url := 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co/functions/v1/push',
      headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', secret),
      body := jsonb_build_object('user_ids', jsonb_build_array(new.user_id), 'title', new.title,
        'body', new.body, 'data', jsonb_build_object('ref', coalesce(new.ref, ''), 'kind', new.kind,
          'id', new.id, 'recipient', new.user_id)),
      timeout_milliseconds := 10000
    );
  exception when others then null;
  end;
  return new;
end $$;
