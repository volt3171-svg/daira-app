create table if not exists public.ai_user_profile (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  grade integer,
  track text,
  subjects text[] default '{}',
  goals text,
  weak_subjects text[] default '{}',
  notes text,
  updated_at timestamptz not null default now()
);
alter table public.ai_user_profile enable row level security;
drop policy if exists ai_prof_own on public.ai_user_profile;
create policy ai_prof_own on public.ai_user_profile for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create or replace function public.ai_my_profile()
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare me uuid := auth.uid(); r public.ai_user_profile;
begin
  perform public._need('user');
  select * into r from public.ai_user_profile where user_id = me;
  if not found then return jsonb_build_object('ok', true, 'empty', true); end if;
  return jsonb_build_object('ok', true, 'empty', false, 'grade', r.grade, 'track', r.track,
    'subjects', to_jsonb(r.subjects), 'goals', r.goals,
    'weak_subjects', to_jsonb(r.weak_subjects), 'notes', r.notes, 'updated_at', r.updated_at);
end $$;

create or replace function public.ai_set_profile(p jsonb)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare me uuid := auth.uid(); g integer; t text; s text[]; w text[]; gl text; n text;
begin
  perform public._need('user');
  if p is null or jsonb_typeof(p) <> 'object' then return jsonb_build_object('ok', false, 'error', 'bad'); end if;
  g := nullif(p->>'grade','')::int;
  t := nullif(btrim(coalesce(p->>'track','')), '');
  gl := nullif(btrim(coalesce(p->>'goals','')), '');
  n := nullif(btrim(coalesce(p->>'notes','')), '');
  if p ? 'subjects' and jsonb_typeof(p->'subjects') = 'array' then
    select array_agg(left(x, 40)) into s from jsonb_array_elements_text(p->'subjects') x where btrim(x) <> '';
  end if;
  if p ? 'weak_subjects' and jsonb_typeof(p->'weak_subjects') = 'array' then
    select array_agg(left(x, 40)) into w from jsonb_array_elements_text(p->'weak_subjects') x where btrim(x) <> '';
  end if;
  insert into public.ai_user_profile as q (user_id, grade, track, subjects, goals, weak_subjects, notes, updated_at)
  values (me, g, t, coalesce(s,'{}'), gl, coalesce(w,'{}'), n, now())
  on conflict (user_id) do update set
    grade = coalesce(excluded.grade, q.grade),
    track = coalesce(excluded.track, q.track),
    subjects = case when excluded.subjects = '{}' then q.subjects else excluded.subjects end,
    goals = coalesce(excluded.goals, q.goals),
    weak_subjects = case when excluded.weak_subjects = '{}' then q.weak_subjects else excluded.weak_subjects end,
    notes = coalesce(excluded.notes, q.notes),
    updated_at = now();
  return jsonb_build_object('ok', true);
end $$;

create table if not exists public.ai_timing (
  id bigserial primary key,
  user_id uuid,
  provider text,
  model text,
  first_ms integer,
  total_ms integer,
  chars integer,
  kind text,
  ts timestamptz not null default now()
);
alter table public.ai_timing enable row level security;

create or replace function public.ai_log_timing(p_provider text, p_model text, p_first int, p_total int, p_chars int, p_kind text default 'text')
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  insert into public.ai_timing(user_id, provider, model, first_ms, total_ms, chars, kind)
  values (auth.uid(), left(p_provider,60), left(p_model,80), p_first, p_total, p_chars, left(p_kind,10));
end $$;
revoke all on public.ai_timing from authenticated;
grant execute on function public.ai_log_timing(text,text,int,int,int,text) to authenticated;
grant execute on function public.ai_my_profile() to authenticated;
grant execute on function public.ai_set_profile(jsonb) to authenticated;
select 'ok' as done;
