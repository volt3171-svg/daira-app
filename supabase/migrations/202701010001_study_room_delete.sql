-- حذف غرفة المذاكرة — لصاحبها بس (١ يناير ٢٠٢٧)
-- التحقق من الملكية جوه السيرفر، مش في الواجهة بس.
create or replace function public.study_room_delete(p_room bigint)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare me uuid := auth.uid(); v_owner uuid;
begin
  if me is null then raise exception 'not_signed_in'; end if;
  select owner_id into v_owner from public.study_rooms where id = p_room and active;
  if v_owner is null then raise exception 'not_found'; end if;
  if v_owner <> me then raise exception 'forbidden'; end if;

  -- ١) جلسات المذاكرة المفتوحة في الغرفة تتقفل
  update public.study_sessions s
     set ended_at = now(),
         minutes = greatest(0, floor(extract(epoch from (now() - s.started_at)) / 60)::int),
         discarded = (floor(extract(epoch from (now() - s.started_at)) / 60) < 1)
   where s.room_id = p_room and s.ended_at is null;

  -- ٢) الأعضاء يطلعوا (فمفيش عدادات ولا صفوف معلّقة)
  delete from public.study_room_members where room_id = p_room;

  -- ٣) الغرفة تتقفل، والمؤقت يقف، وكود الدعوة يبطل
  update public.study_rooms
     set active = false, focus_started_at = null, invite_code = null
   where id = p_room;

  return jsonb_build_object('ok', true);
end $$;
revoke all on function public.study_room_delete(bigint) from public;
revoke all on function public.study_room_delete(bigint) from anon;
grant execute on function public.study_room_delete(bigint) to authenticated;
