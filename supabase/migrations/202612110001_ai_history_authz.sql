-- ai_history was executable only by postgres/service_role, so the app (signed in as the
-- user) got a permission error and every old conversation opened empty. Opening it to
-- authenticated users needs the function itself to scope rows to the caller.
--
-- Before: rows were filtered by the p_user argument the client sent, so any signed-in
-- user could pass someone else's uuid and read their chat. After: a signed-in caller can
-- only pass their own id (auth.uid()); server-side callers (service_role) still pass the
-- id they are working for.
create or replace function public.ai_history(p_user uuid, p_conv bigint)
 returns jsonb language plpgsql stable security definer set search_path to 'public'
as $function$
declare cid bigint; h jsonb; me uuid := auth.uid(); caller text := coalesce(auth.role(), '');
begin
  if caller not in ('service_role', 'postgres') then
    if me is null or me <> p_user then
      return jsonb_build_object('conversation_id', null, 'history', '[]'::jsonb);
    end if;
  end if;
  if p_conv is not null then
    select id into cid from public.ai_conversations where id = p_conv and user_id = p_user;
  end if;
  if cid is null then return jsonb_build_object('conversation_id', null, 'history', '[]'::jsonb); end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'role', m.role, 'content', m.content, 'created_at', m.created_at) order by m.id), '[]'::jsonb) into h
    from (select id, role, content, created_at from public.ai_messages where conversation_id = cid order by id desc limit 40) m;
  return jsonb_build_object('conversation_id', cid, 'history', h);
end $function$;

grant execute on function public.ai_history(uuid, bigint) to authenticated;

-- These take a p_user argument and were executable by PUBLIC (the default for a new
-- function), so any signed-in user could call them for someone else's id. Nothing in the
-- app calls them; the edge functions do, as service_role. ai_boot returns the user card,
-- persona and history; ai_save_turn writes turns; reset_guard reads password-reset
-- counters; _event_member and challenge_minutes are helpers used inside other
-- SECURITY DEFINER functions, which keep working because they run as the owner.
revoke execute on function public.ai_boot(uuid, bigint) from public, anon, authenticated;
revoke execute on function public.ai_save_turn(uuid, bigint, text, text, text, jsonb) from public, anon, authenticated;
revoke execute on function public.reset_guard(uuid) from public, anon, authenticated;
revoke execute on function public._event_member(bigint, uuid) from public, anon, authenticated;
revoke execute on function public.challenge_minutes(bigint, uuid) from public, anon, authenticated;

grant execute on function public.ai_boot(uuid, bigint) to service_role;
grant execute on function public.ai_save_turn(uuid, bigint, text, text, text, jsonb) to service_role;
grant execute on function public.reset_guard(uuid) to service_role;
grant execute on function public._event_member(bigint, uuid) to service_role;
grant execute on function public.challenge_minutes(bigint, uuid) to service_role;
