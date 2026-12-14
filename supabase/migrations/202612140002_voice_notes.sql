-- Same private conversation storage, with a sender-owned path and an idempotent note key.
alter table public.messages add column if not exists voice_id uuid;
alter table public.messages add column if not exists voice_ms integer;
alter table public.messages add column if not exists voice_levels jsonb;
create unique index if not exists messages_voice_key on public.messages(sender_id, voice_id);

create or replace function public._guard_voice_note() returns trigger
language plpgsql security definer set search_path = public, storage as $$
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
    or new.file_path is distinct from concat(new.conv_id,'/',new.sender_id,'_voice_',new.voice_id,'.m4a')
    or new.voice_levels is null or jsonb_typeof(new.voice_levels) is distinct from 'array' then raise exception 'bad_voice_note'; end if;
  if jsonb_array_length(new.voice_levels) not between 1 and 32 then raise exception 'bad_voice_note'; end if;
  if exists (select from jsonb_array_elements(new.voice_levels) v where case when jsonb_typeof(v)='number' then (v::text)::numeric not between 0 and 1 else true end)
    then raise exception 'bad_voice_note'; end if;
  select (metadata->>'size')::bigint into stored_bytes from storage.objects
  where bucket_id='chat' and name=new.file_path and owner_id=new.sender_id::text and metadata->>'mimetype'='audio/mp4';
  if stored_bytes is distinct from new.file_size then raise exception 'bad_voice_note'; end if;
  return new;
end $$;
revoke all on function public._guard_voice_note() from public, anon, authenticated;
drop trigger if exists guard_voice_note on public.messages;
create trigger guard_voice_note before insert or update on public.messages for each row execute function public._guard_voice_note();

-- The existing INSERT policy checks membership. This additional restrictive policy only
-- applies extra namespace, MIME and size checks to reserved voice-note paths.
drop policy if exists chat_voice_upload on storage.objects;
create policy chat_voice_upload on storage.objects as restrictive for insert to authenticated
with check (bucket_id <> 'chat' or split_part(name,'/',2) not like '%\_voice\_%' or (
  name ~ '^[0-9]{1,15}/[0-9a-f-]{36}_voice_[0-9a-f-]{36}\.m4a$'
  and split_part(split_part(name,'/',2),'_voice_',1) = auth.uid()::text
  and metadata->>'mimetype' = 'audio/mp4'
  and case when metadata->>'size' ~ '^[0-9]{1,8}$' then (metadata->>'size')::bigint between 1 and 1048576 else false end
));
