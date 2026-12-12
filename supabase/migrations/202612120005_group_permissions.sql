begin;
alter table public.conversations add column if not exists admins_only boolean not null default false;
alter table public.conversations add column if not exists group_owner uuid;
update public.conversations set group_owner = created_by where type = 'group' and group_owner is null;

-- Creator remains the owner while in the group. For a departed or deleted
-- owner, pick the longest-serving remaining admin (otherwise member).
create or replace function public._group_owner(p_cid bigint)
returns uuid language sql stable security definer set search_path = '' as $$
  select m.user_id
  from public.conversations c join public.members m on m.conv_id=c.id
  where c.id=p_cid and c.type='group' and not c.deleted
  order by (m.user_id=coalesce(c.group_owner,c.created_by)) desc nulls last,
           (m.role='admin') desc, m.joined_at, m.user_id
  limit 1
$$;
revoke all on function public._group_owner(bigint) from public, anon, authenticated;

create or replace function public.group_permissions(p_cid bigint)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('admins_only', c.admins_only, 'owner_id', public._group_owner(c.id),
    'my_role', case when m.user_id=public._group_owner(c.id) then 'admin' else m.role end)
  from public.conversations c join public.members m on m.conv_id=c.id and m.user_id=auth.uid()
  where c.id=p_cid and c.type='group' and not c.deleted and public.me_active()
$$;
revoke all on function public.group_permissions(bigint) from public, anon;
grant execute on function public.group_permissions(bigint) to authenticated;

create or replace function public.set_group_admins_only(p_cid bigint, p_enabled boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public._need('user');
  perform 1 from public.conversations where id=p_cid and type='group' and not deleted for update;
  if not found or p_enabled is null then raise exception 'not_found'; end if;
  if not exists (select 1 from public.members m where m.conv_id=p_cid and m.user_id=auth.uid()
      and (m.role='admin' or m.user_id=public._group_owner(p_cid))) then raise exception 'forbidden'; end if;
  update public.conversations set admins_only=p_enabled where id=p_cid and admins_only is distinct from p_enabled;
end $$;
revoke all on function public.set_group_admins_only(bigint,boolean) from public, anon;
grant execute on function public.set_group_admins_only(bigint,boolean) to authenticated;

create or replace function public.set_group_member_admin(p_cid bigint, p_uid uuid, p_admin boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare owner_id uuid; actor uuid:=auth.uid();
begin
  perform public._need('user');
  perform 1 from public.conversations where id=p_cid and type='group' and not deleted for update;
  if not found or p_admin is null then raise exception 'not_found'; end if;
  owner_id:=public._group_owner(p_cid);
  if not exists (select 1 from public.members m where m.conv_id=p_cid and m.user_id=actor
      and (m.role='admin' or actor=owner_id)) then raise exception 'forbidden'; end if;
  if p_uid=owner_id then raise exception 'group_owner_protected'; end if;
  if not p_admin and actor is distinct from owner_id then raise exception 'forbidden'; end if;
  update public.members set role=case when p_admin then 'admin' else 'member' end where conv_id=p_cid and user_id=p_uid;
  if not found then raise exception 'not_found'; end if;
end $$;
revoke all on function public.set_group_member_admin(bigint,uuid,boolean) from public, anon;
grant execute on function public.set_group_member_admin(bigint,uuid,boolean) to authenticated;

create or replace function public.remove_member(p_cid bigint,p_uid uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare owner_id uuid; target_role text; actor uuid:=auth.uid();
begin
  perform public._need('user');
  if p_uid=actor then raise exception 'use_leave'; end if;
  perform 1 from public.conversations where id=p_cid and type='group' and not deleted for update;
  if not found then raise exception 'not_found'; end if;
  owner_id:=public._group_owner(p_cid);
  if not exists(select 1 from public.members m where m.conv_id=p_cid and m.user_id=actor
      and (m.role='admin' or actor=owner_id)) then raise exception 'forbidden'; end if;
  if p_uid=owner_id then raise exception 'group_owner_protected'; end if;
  select role into target_role from public.members where conv_id=p_cid and user_id=p_uid;
  if not found then raise exception 'not_found'; end if;
  if target_role='admin' and actor is distinct from owner_id then raise exception 'forbidden'; end if;
  delete from public.members where conv_id=p_cid and user_id=p_uid;
  insert into public.removed(conv_id,user_id,by_id) values(p_cid,p_uid,actor) on conflict do nothing;
  perform public._sys_msg(p_cid,jsonb_build_object('sys','leave','name',
    (select coalesce(nullif(p.name,''),p.username) from public.profiles p where p.id=p_uid)));
end $$;

create or replace function public.leave_group(p_cid bigint)
returns void language plpgsql security definer set search_path = '' as $$
declare actor uuid:=auth.uid(); owner_id uuid; next_owner uuid;
begin
  perform public._need('user');
  perform 1 from public.conversations where id=p_cid and type='group' and not deleted for update;
  if not found then raise exception 'not_found'; end if;
  owner_id:=public._group_owner(p_cid);
  delete from public.members where conv_id=p_cid and user_id=actor;
  if not found then raise exception 'not_found'; end if;
  if actor=owner_id then
    next_owner:=public._group_owner(p_cid);
    update public.conversations set group_owner=next_owner where id=p_cid;
    update public.members set role='admin' where conv_id=p_cid and user_id=next_owner;
  end if;
  perform public._sys_msg(p_cid,jsonb_build_object('sys','leave','name',
    (select coalesce(nullif(p.name,''),p.username) from public.profiles p where p.id=actor)));
end $$;

create or replace function public.group_message_allowed(p_cid bigint)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.conversations c join public.members m on m.conv_id=c.id and m.user_id=auth.uid()
    where c.id=p_cid and not c.deleted and public.me_active() and
      (c.type<>'group' or not c.admins_only or m.role='admin' or m.user_id=public._group_owner(c.id)))
$$;
revoke all on function public.group_message_allowed(bigint) from public, anon;
grant execute on function public.group_message_allowed(bigint) to authenticated;
-- Restrictive: this applies in addition to all existing content/membership policies.
drop policy if exists messages_group_send on public.messages;
create policy messages_group_send on public.messages as restrictive for insert to authenticated
with check (public.group_message_allowed(conv_id));

-- Direct client updates must not be used to move/edit a message into a locked chat.
drop policy if exists messages_group_update on public.messages;
create policy messages_group_update on public.messages as restrictive for update to authenticated
using (public.group_message_allowed(conv_id)) with check (public.group_message_allowed(conv_id));

-- Only trusted SQL workflows may create join/leave system events.
revoke execute on function public._sys_msg(bigint,jsonb) from public, anon, authenticated;

-- Publish setting changes so a chat already open updates its composer.
do $$ begin
  if exists (select 1 from pg_publication where pubname='supabase_realtime') and not exists (
    select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='conversations') then
    alter publication supabase_realtime add table public.conversations;
  end if;
end $$;
notify pgrst, 'reload schema';
commit;
