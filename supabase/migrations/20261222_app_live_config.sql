-- Server-driven small updates: the admin publishes texts, verse, colours, greeting
-- and feature switches; the app reads the active version on open and falls back to
-- its own built-in values for anything missing. Every publish is a new version, so
-- rollback is one tap and an invalid publish leaves the last good version active.
create table if not exists public.app_live_config (
  id bigint generated always as identity primary key,
  version integer not null,
  payload jsonb not null,
  note text not null default '',
  published_by uuid,
  published_at timestamptz not null default now(),
  active boolean not null default false
);
create unique index if not exists app_live_config_one_active on public.app_live_config (active) where active;
grant select, insert, update on public.app_live_config to service_role;

-- what the app reads when it opens
create or replace function public.app_config_get()
returns jsonb language sql stable security definer set search_path to 'public' as $$
  select coalesce((select payload from public.app_live_config where active order by version desc limit 1), '{}'::jsonb)
$$;
grant execute on function public.app_config_get() to authenticated, anon, service_role;

-- validation: nothing published can empty a text, break a colour or unset a switch wrongly
create or replace function public._app_config_check(p jsonb)
returns void language plpgsql immutable as $$
declare k text; v jsonb; n int;
begin
  if p is null or jsonb_typeof(p) <> 'object' then raise exception 'invalid_config'; end if;
  if length(p::text) > 20000 then raise exception 'invalid_config'; end if;
  if p ? 'texts' then
    if jsonb_typeof(p->'texts') <> 'object' then raise exception 'invalid_config'; end if;
    for k, v in select * from jsonb_each(p->'texts') loop
      if jsonb_typeof(v) <> 'string' or length(btrim(v #>> '{}')) = 0 or length(v #>> '{}') > 300 then raise exception 'invalid_config'; end if;
    end loop;
  end if;
  if p ? 'verse' then
    if jsonb_typeof(p->'verse') <> 'array' then raise exception 'invalid_config'; end if;
    select count(*) into n from jsonb_array_elements(p->'verse');
    if n < 1 or n > 60 then raise exception 'invalid_config'; end if;
    for v in select * from jsonb_array_elements(p->'verse') loop
      if jsonb_typeof(v) <> 'string' or length(btrim(v #>> '{}')) = 0 or length(v #>> '{}') > 300 then raise exception 'invalid_config'; end if;
    end loop;
  end if;
  if p ? 'colors' then
    if jsonb_typeof(p->'colors') <> 'object' then raise exception 'invalid_config'; end if;
    for k, v in select * from jsonb_each(p->'colors') loop
      if jsonb_typeof(v) <> 'string' or (v #>> '{}') !~ '^#[0-9A-Fa-f]{6}$' then raise exception 'invalid_config'; end if;
    end loop;
  end if;
  if p ? 'greeting' then
    if jsonb_typeof(p->'greeting') <> 'string' or length(btrim(p->>'greeting')) = 0 or length(p->>'greeting') > 120 then raise exception 'invalid_config'; end if;
  end if;
  if p ? 'features' then
    if jsonb_typeof(p->'features') <> 'object' then raise exception 'invalid_config'; end if;
    for k, v in select * from jsonb_each(p->'features') loop
      if jsonb_typeof(v) <> 'boolean' then raise exception 'invalid_config'; end if;
    end loop;
  end if;
end $$;

create or replace function public.admin_app_config_list()
returns setof public.app_live_config language plpgsql security definer set search_path to 'public' as $$
begin
  perform public._need('super_admin');
  return query select * from public.app_live_config order by version desc limit 30;
end $$;
grant execute on function public.admin_app_config_list() to authenticated, service_role;

create or replace function public.admin_app_config_publish(p_payload jsonb, p_note text default '')
returns integer language plpgsql security definer set search_path to 'public' as $$
declare v int;
begin
  perform public._need('super_admin');
  perform public._app_config_check(p_payload);
  select coalesce(max(version), 0) + 1 into v from public.app_live_config;
  update public.app_live_config set active = false where active;
  insert into public.app_live_config(version, payload, note, published_by, active)
    values (v, p_payload, left(coalesce(p_note,''), 200), auth.uid(), true);
  perform public._audit('app.config.publish', 'app_live_config', v::text, jsonb_build_object('note', p_note));
  return v;
end $$;
grant execute on function public.admin_app_config_publish(jsonb, text) to authenticated, service_role;

create or replace function public.admin_app_config_rollback(p_version integer)
returns integer language plpgsql security definer set search_path to 'public' as $$
begin
  perform public._need('super_admin');
  if not exists (select 1 from public.app_live_config where version = p_version) then raise exception 'not_found'; end if;
  update public.app_live_config set active = (version = p_version);
  perform public._audit('app.config.rollback', 'app_live_config', p_version::text, '{}'::jsonb);
  return p_version;
end $$;
grant execute on function public.admin_app_config_rollback(integer) to authenticated, service_role;

-- a starting version from what the app already has, so the panel has something to edit
insert into public.app_live_config(version, payload, note, active)
select 1, jsonb_build_object(
  'greeting', 'أهلاً بيك في دايرة',
  'verse', jsonb_build_array('وَقُل رَّبِّ زِدْنِي عِلْمًا'),
  'texts', '{}'::jsonb,
  'colors', '{}'::jsonb,
  'features', jsonb_build_object('voice_live', true, 'ai_assistant', true, 'store', true)
), 'النسخة الأولى', true
where not exists (select 1 from public.app_live_config);
