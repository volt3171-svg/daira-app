-- Room audio has its own bucket, since conversation and room IDs overlap.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('room-voice','room-voice',false,1048576,array['audio/mp4']) on conflict (id) do nothing;

create or replace function public._room_voice_member(p_room bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select public.me_active() and exists (select from public.study_room_members m join public.study_rooms r on r.id=m.room_id
    where m.room_id=p_room and m.user_id=auth.uid() and r.active and m.seen_at > now()-interval '3 minutes');
$$;
revoke all on function public._room_voice_member(bigint) from public,anon;
grant execute on function public._room_voice_member(bigint) to authenticated;

create or replace function public._room_voice_path_member(p_path text) returns boolean
language sql stable security definer set search_path = public as $$
  select case when split_part(p_path,'/',1) ~ '^[0-9]{1,15}$'
    then public._room_voice_member(split_part(p_path,'/',1)::bigint) else false end;
$$;
revoke all on function public._room_voice_path_member(text) from public,anon;
grant execute on function public._room_voice_path_member(text) to authenticated;

create policy room_voice_read on storage.objects for select to authenticated using (
  bucket_id='room-voice' and public._room_voice_path_member(name));
create policy room_voice_insert on storage.objects for insert to authenticated with check (
  bucket_id='room-voice' and public._room_voice_path_member(name)
  and split_part(split_part(name,'/',2),'_voice_',1)=auth.uid()::text
  and name ~ '^[0-9]{1,15}/[0-9a-f-]{36}_voice_[0-9a-f-]{36}\.m4a$');

alter table public.study_room_notes add column if not exists voice_id uuid;
alter table public.study_room_notes add column if not exists voice_ms integer;
alter table public.study_room_notes add column if not exists voice_levels jsonb;
alter table public.study_room_notes add column if not exists voice_path text;
create unique index if not exists room_voice_unique on public.study_room_notes(user_id,voice_id);

create or replace function public.study_room_voice_add(p_room bigint,p_id uuid,p_ms integer,p_levels jsonb) returns void
language plpgsql security definer set search_path=public,storage as $$
declare p text := concat(p_room,'/',auth.uid(),'_voice_',p_id,'.m4a');
begin
  if not public._room_voice_member(p_room) then raise exception 'not_member'; end if;
  if p_id is null or p_ms is null or p_ms not between 300 and 60000 or jsonb_typeof(p_levels) is distinct from 'array' then raise exception 'bad_voice_note'; end if;
  if jsonb_array_length(p_levels) not between 1 and 32 or exists (
    select from jsonb_array_elements(p_levels) v where case when jsonb_typeof(v)='number' then (v::text)::numeric not between 0 and 1 else true end) then raise exception 'bad_voice_note'; end if;
  if not exists (select from storage.objects where bucket_id='room-voice' and name=p and owner_id=auth.uid()::text
    and metadata->>'mimetype'='audio/mp4' and (metadata->>'size')::bigint between 1 and 1048576) then raise exception 'bad_voice_note'; end if;
  insert into public.study_room_notes(room_id,user_id,body,voice_id,voice_ms,voice_levels,voice_path)
  values (p_room,auth.uid(),'رسالة صوتية',p_id,p_ms,p_levels,p) on conflict (user_id,voice_id) do nothing;
end $$;
revoke all on function public.study_room_voice_add(bigint,uuid,integer,jsonb) from public,anon;
grant execute on function public.study_room_voice_add(bigint,uuid,integer,jsonb) to authenticated;

create or replace function public.study_room_voice_list(p_room bigint) returns jsonb
language sql stable security definer set search_path=public as $$
  select coalesce(jsonb_agg(to_jsonb(n)), '[]'::jsonb) from (
    select id,voice_path,voice_ms,voice_levels from public.study_room_notes
    where room_id=p_room and voice_id is not null and public._room_voice_member(p_room)
    order by id desc limit 40
  ) n;
$$;
revoke all on function public.study_room_voice_list(bigint) from public,anon;
grant execute on function public.study_room_voice_list(bigint) to authenticated;
