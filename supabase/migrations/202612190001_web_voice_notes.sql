-- الرسائل الصوتية من الويب: كروم بيسجل webm/opus (مش mp4/aac زي الأندرويد).
-- التخزين كان بيرفض النوع ده، والباكيت كان مسموح له audio/mp4 بس،
-- وguard الرسالة كان بيفرض اسم الملف ينتهي بـ .m4a ونوع audio/mp4.

update storage.buckets
set allowed_mime_types = (select array_agg(distinct x) from unnest(allowed_mime_types || array['audio/webm']::text[]) x)
where id in ('chat','room-voice');

alter policy chat_voice_upload on storage.objects with check (
  bucket_id <> 'chat'
  or split_part(name, '/', 2) !~~ '%\_voice\_%'
  or (
    name ~ '^[0-9]{1,15}/[0-9a-f-]{36}_voice_[0-9a-f-]{36}\.(m4a|webm)$'
    and split_part(split_part(name, '/', 2), '_voice_', 1) = auth.uid()::text
  )
);

alter policy room_voice_insert on storage.objects with check (
  bucket_id = 'room-voice'
  and _room_voice_path_member(name)
  and split_part(split_part(name, '/', 2), '_voice_', 1) = auth.uid()::text
  and name ~ '^[0-9]{1,15}/[0-9a-f-]{36}_voice_[0-9a-f-]{36}\.(m4a|webm)$'
);

create or replace function public._guard_voice_note()
returns trigger language plpgsql security definer set search_path to 'public','storage'
as $function$
declare stored_bytes bigint;
begin
  if tg_op = 'UPDATE' then
    if (old.voice_id,old.voice_ms,old.voice_levels) is distinct from (new.voice_id,new.voice_ms,new.voice_levels)
      or (old.voice_id is not null and (old.conv_id,old.sender_id,old.file_path,old.file_size) is distinct from
          (new.conv_id,new.sender_id,new.file_path,new.file_size)) then
      raise exception 'bad_voice_note';
    end if;
    return new;
  end if;
  if new.voice_id is null and new.voice_ms is null and new.voice_levels is null then return new; end if;
  if new.voice_id is null or new.voice_ms is null or new.voice_ms not between 300 and 60000
    or new.file_size is null or new.file_size not between 1 and 1048576
    or new.file_path not in (
      concat(new.conv_id,'/',new.sender_id,'_voice_',new.voice_id,'.m4a'),
      concat(new.conv_id,'/',new.sender_id,'_voice_',new.voice_id,'.webm'))
    or new.voice_levels is null or jsonb_typeof(new.voice_levels) is distinct from 'array' then raise exception 'bad_voice_note'; end if;
  if jsonb_array_length(new.voice_levels) not between 1 and 32 then raise exception 'bad_voice_note'; end if;
  if exists (select from jsonb_array_elements(new.voice_levels) v where case when jsonb_typeof(v)='number' then (v::text)::numeric not between 0 and 1 else true end)
    then raise exception 'bad_voice_note'; end if;
  select (metadata->>'size')::bigint into stored_bytes from storage.objects
  where bucket_id='chat' and name=new.file_path and owner_id=new.sender_id::text
    and metadata->>'mimetype' in ('audio/mp4','audio/webm');
  if stored_bytes is distinct from new.file_size then raise exception 'bad_voice_note'; end if;
  return new;
end $function$;

create or replace function public.study_room_voice_add(p_room bigint, p_id uuid, p_ms integer, p_levels jsonb)
returns void language plpgsql security definer set search_path to 'public','storage'
as $function$
declare p text; n text;
begin
  if not public._room_voice_member(p_room) then raise exception 'not_member'; end if;
  if p_id is null or p_ms is null or p_ms not between 300 and 60000 or jsonb_typeof(p_levels) is distinct from 'array' then raise exception 'bad_voice_note'; end if;
  if jsonb_array_length(p_levels) not between 1 and 32 or exists (
    select from jsonb_array_elements(p_levels) v where case when jsonb_typeof(v)='number' then (v::text)::numeric not between 0 and 1 else true end) then raise exception 'bad_voice_note'; end if;
  p := concat(p_room,'/',auth.uid(),'_voice_',p_id,'.m4a');
  n := concat(p_room,'/',auth.uid(),'_voice_',p_id,'.webm');
  select name into p from storage.objects where bucket_id='room-voice' and name in (p, n) and owner_id=auth.uid()::text
    and metadata->>'mimetype' in ('audio/mp4','audio/webm') and (metadata->>'size')::bigint between 1 and 1048576 limit 1;
  if p is null then raise exception 'bad_voice_note'; end if;
  insert into public.study_room_notes(room_id,user_id,body,voice_id,voice_ms,voice_levels,voice_path)
  values (p_room,auth.uid(),'رسالة صوتية',p_id,p_ms,p_levels,p) on conflict (user_id,voice_id) do nothing;
end $function$;

-- اشتراكات الويب: لازم صلاحيات صريحة للـ service_role، وإلا الـ edge function
-- مش بتشوف الجدول وبتبعت صفر إشعارات (الصلاحيات بتتاخد من default privileges مش من RLS).
grant select, insert, update, delete on public.web_push_subs to service_role;
grant select, insert, update, delete on public.web_push_subs to authenticated;
