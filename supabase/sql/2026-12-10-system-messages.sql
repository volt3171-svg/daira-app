create or replace function public._sys_msg(p_conv bigint, p_payload jsonb)
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  insert into public.messages(conv_id, sender_id, text, event, payload)
  values (p_conv, auth.uid(), '', 'system', p_payload);
end $$;

create or replace function public.add_group_member(p_cid bigint, p_uid uuid)
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  if not public.me_active() then raise exception 'inactive'; end if;
  if not exists (select 1 from public.members where conv_id = p_cid and user_id = auth.uid() and role = 'admin') then raise exception 'not_admin'; end if;
  if not exists (select 1 from public.profiles p where p.id = p_uid and p.status = 'active') then raise exception 'not_found'; end if;
  if exists (select 1 from public.blocks b where (b.blocker_id = auth.uid() and b.blocked_id = p_uid) or (b.blocker_id = p_uid and b.blocked_id = auth.uid())) then raise exception 'blocked'; end if;
  insert into public.members(conv_id, user_id) values (p_cid, p_uid) on conflict do nothing;
  if found then
    perform public._sys_msg(p_cid, jsonb_build_object('sys', 'join',
      'name', (select coalesce(nullif(p.name, ''), p.username) from public.profiles p where p.id = p_uid)));
  end if;
end $$;

create or replace function public.join_group(p_cid bigint)
returns bigint language plpgsql security definer set search_path to 'public' as $$
begin
  perform public._need('user');
  if not exists(select 1 from public.conversations where id = p_cid and type = 'group' and not deleted) then raise exception 'not_found'; end if;
  if exists(select 1 from public.removed where conv_id = p_cid and user_id = auth.uid()) then raise exception 'removed_from_group'; end if;
  insert into public.members(conv_id, user_id) values (p_cid, auth.uid()) on conflict do nothing;
  if found then
    perform public._sys_msg(p_cid, jsonb_build_object('sys', 'join',
      'name', (select coalesce(nullif(p.name, ''), p.username) from public.profiles p where p.id = auth.uid())));
  end if;
  return p_cid;
end $$;

create or replace function public.join_group_by_code(p_code text)
returns bigint language plpgsql security definer set search_path to 'public' as $$
declare cid bigint;
begin
  perform public._need('user');
  select id into cid from public.conversations where upper(invite_code)=upper(trim(p_code)) and type='group' and not deleted;
  if cid is null then raise exception 'invalid_code'; end if;
  insert into public.members(conv_id,user_id,role) values(cid,auth.uid(),'member') on conflict do nothing;
  if found then
    perform public._sys_msg(cid, jsonb_build_object('sys', 'join',
      'name', (select coalesce(nullif(p.name, ''), p.username) from public.profiles p where p.id = auth.uid())));
  end if;
  return cid;
end $$;

create or replace function public.remove_member(p_cid bigint, p_uid uuid)
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  perform public._need('user');
  if p_uid = auth.uid() then raise exception 'use_leave'; end if;
  if not exists(select 1 from public.members m join public.conversations c on c.id = m.conv_id where m.conv_id = p_cid and m.user_id = auth.uid() and m.role = 'admin' and c.type = 'group' and not c.deleted) then raise exception 'forbidden'; end if;
  if not exists(select 1 from public.members where conv_id = p_cid and user_id = p_uid) then raise exception 'not_found'; end if;
  delete from public.members where conv_id = p_cid and user_id = p_uid;
  insert into public.removed(conv_id, user_id, by_id) values (p_cid, p_uid, auth.uid()) on conflict do nothing;
  perform public._sys_msg(p_cid, jsonb_build_object('sys', 'leave',
    'name', (select coalesce(nullif(p.name, ''), p.username) from public.profiles p where p.id = p_uid)));
end $$;

create or replace function public.leave_group(p_cid bigint)
returns void language plpgsql security definer set search_path to 'public' as $$
declare r text;
begin
  perform public._need('user');
  select role into r from public.members m join public.conversations c on c.id = m.conv_id where m.conv_id = p_cid and m.user_id = auth.uid() and c.type = 'group';
  if r is null then raise exception 'not_found'; end if;
  delete from public.members where conv_id = p_cid and user_id = auth.uid();
  if r = 'admin' and not exists(select 1 from public.members where conv_id = p_cid and role = 'admin') then
    update public.members set role = 'admin' where (conv_id, user_id) = (select conv_id, user_id from public.members where conv_id = p_cid order by joined_at limit 1);
  end if;
  perform public._sys_msg(p_cid, jsonb_build_object('sys', 'leave',
    'name', (select coalesce(nullif(p.name, ''), p.username) from public.profiles p where p.id = auth.uid())));
end $$;
