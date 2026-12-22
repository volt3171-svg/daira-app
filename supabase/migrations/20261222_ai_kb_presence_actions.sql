-- Assistant: the knowledge base the admin edits, live app data for the member
-- asking, presence for friends only, and the one action it may take (a booking).

-- ---------- knowledge base ----------
create or replace function public.ai_kb_full()
returns text language sql stable security definer set search_path to 'public' as $$
  select left(coalesce(string_agg('- ' || title || ': ' || body, E'\n' order by id), ''), 16000)
  from (select id, title, body from public.ai_knowledge where active order by id limit 80) k
$$;
grant execute on function public.ai_kb_full() to authenticated, service_role;

create or replace function public.admin_ai_knowledge_delete(p_id bigint)
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  perform public._need('super_admin');
  delete from public.ai_knowledge where id = p_id;
  perform public._audit('ai.knowledge.delete', 'ai_knowledge', p_id::text, '{}'::jsonb);
end $$;
grant execute on function public.admin_ai_knowledge_delete(bigint) to authenticated, service_role;

-- ---------- free slots, member view only ----------
create or replace function public.ai_free_slots(p_days integer default 7)
returns text language plpgsql stable security definer set search_path to 'public' as $$
declare out_txt text;
begin
  perform public._need('user');
  select string_agg(line, E'\n' order by dt, nm) into out_txt from (
    select p.name nm, d::date dt,
      '- ' || p.name || ' — ' || coalesce(nullif(concat_ws('، ', nullif(p.area,''), nullif(p.city,'')), ''), 'مكان مش متسجل') ||
      ' — ' || to_char(public.slot_start(d::date, s.start_time) at time zone 'Africa/Cairo', 'DD/MM الساعة HH12:MI') ||
      case when extract(hour from (public.slot_start(d::date, s.start_time) at time zone 'Africa/Cairo')) < 12 then ' ص' else ' م' end ||
      ' — ' || coalesce(s.price_per_hour, p.price_per_hour, 0) || ' جنيه/ساعة' ||
      case when coalesce(e.deposit_fixed,0) > 0 then ' — عربون ' || e.deposit_fixed || ' جنيه'
           when coalesce(e.deposit_percent,0) > 0 then ' — عربون ' || e.deposit_percent || '%'
           else '' end as line
    from public.pitch_slots s
    join public.pitches p on p.id = s.pitch_id and p.active
    left join public.establishments e on e.id = p.establishment_id
    cross join generate_series((now() at time zone 'Africa/Cairo')::date,
                               (now() at time zone 'Africa/Cairo')::date + least(greatest(coalesce(p_days,7),1),14),
                               interval '1 day') d
    where s.active
      and (p.establishment_id is null or (e.status = 'approved' and e.active))
      and extract(isodow from d)::int = s.weekday
      and public.slot_start(d::date, s.start_time) > now()
      and public.slot_start(d::date, s.start_time) <= now() + make_interval(days => public.setting_int('booking_days_ahead',30))
      and not exists (select 1 from public.bookings b
                      where b.slot_id = s.id and b.play_date = d::date and b.status in ('pending','confirmed'))
  ) w;
  return coalesce(out_txt, '');
end $$;
grant execute on function public.ai_free_slots(integer) to authenticated, service_role;

-- ---------- one slot, priced, before anything is booked ----------
create or replace function public.ai_slot_preview(p_slot bigint, p_date date)
returns jsonb language plpgsql stable security definer set search_path to 'public' as $$
declare s public.pitch_slots%rowtype; st timestamptz; v record; tot int; dep int;
begin
  perform public._need('user');
  select * into s from public.pitch_slots where id = p_slot and active;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select p.name, p.area, p.city, p.unit_kind, p.price_per_hour as p_price,
         e.name as est_name, e.deposit_fixed, e.deposit_percent, e.pay_number, e.pay_method,
         (p.establishment_id is null or (e.status = 'approved' and e.active)) as est_ok
    into v
    from public.pitches p left join public.establishments e on e.id = p.establishment_id
   where p.id = s.pitch_id and p.active;
  if v is null or v.est_ok is not true then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if p_date is null or extract(isodow from p_date)::int <> s.weekday then return jsonb_build_object('ok', false, 'error', 'bad_date'); end if;
  st := public.slot_start(p_date, s.start_time);
  if st <= now() then return jsonb_build_object('ok', false, 'error', 'slot_in_past'); end if;
  if p_date > (now() at time zone 'Africa/Cairo')::date + public.setting_int('booking_days_ahead',30) then
    return jsonb_build_object('ok', false, 'error', 'too_far_ahead'); end if;
  if exists (select 1 from public.bookings b where b.slot_id = s.id and b.play_date = p_date and b.status in ('pending','confirmed')) then
    return jsonb_build_object('ok', false, 'error', 'slot_taken'); end if;
  tot := public.unit_total(coalesce(s.price_per_hour, v.p_price, 0), coalesce(s.minutes,60), coalesce(v.unit_kind,'pitch'));
  dep := case when coalesce(v.deposit_fixed,0) > 0 then v.deposit_fixed
              when coalesce(v.deposit_percent,0) > 0 then ceil(tot * v.deposit_percent / 100.0)::int
              else 0 end;
  return jsonb_build_object('ok', true, 'slot', s.id, 'place', coalesce(v.est_name, v.name),
    'unit', v.name, 'area', coalesce(v.area,''), 'city', coalesce(v.city,''),
    'date', p_date, 'starts_at', st, 'minutes', coalesce(s.minutes,60),
    'total', tot, 'deposit', dep, 'pay_number', coalesce(v.pay_number,''), 'pay_method', coalesce(v.pay_method,''));
end $$;
grant execute on function public.ai_slot_preview(bigint, date) to authenticated, service_role;

-- ---------- presence, friends only ----------
alter table public.profiles add column if not exists last_seen_at timestamptz;

create or replace function public.touch_presence()
returns void language plpgsql security definer set search_path to 'public' as $$
declare me uuid := auth.uid();
begin
  if me is null then return; end if;
  update public.profiles set last_seen_at = now()
   where id = me and (last_seen_at is null or last_seen_at < now() - interval '2 minutes');
exception when others then null;
end $$;
grant execute on function public.touch_presence() to authenticated, service_role;

-- the app records presence on its own home load, so nothing extra has to be built
create or replace function public.home_summary()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); ev jsonb; bk jsonb; mins int; nw jsonb;
begin
  if me is null then raise exception 'forbidden'; end if;
  begin perform public.touch_presence(); exception when others then null; end;
  select to_jsonb(x) into ev from (
    select e.id, e.title, e.starts_at, e.type, e.area, e.city
      from public.events e
     where e.starts_at > now() and e.status = 'published'
     order by e.starts_at limit 1) x;
  select to_jsonb(y) into bk from (
    select b.id, b.starts_at, b.status, b.players, p.name as pitch, p.area, p.city
      from public.bookings b join public.pitches p on p.id = b.pitch_id
     where b.user_id = me and b.starts_at > now() and b.status in ('pending','confirmed')
     order by b.starts_at limit 1) y;
  select coalesce(sum(minutes), 0) into mins from public.study_minutes_all
   where user_id = me and not discarded
     and (started_at at time zone 'Africa/Cairo')::date = (now() at time zone 'Africa/Cairo')::date;
  select jsonb_build_object(
    'studying', (select count(*) from (select distinct s.user_id from public.study_minutes_all s
        where s.ended_at is null and not s.discarded and s.last_seen_at > now() - interval '10 minutes') q),
    'playing', (select count(*) from (select distinct b.user_id from public.bookings b
        where b.play_date = (now() at time zone 'Africa/Cairo')::date and b.status in ('pending','confirmed')) q),
    'people', (select coalesce(jsonb_agg(jsonb_build_object('id',z.id,'name',z.name,'photo',z.photo,'state',z.state)),'[]'::jsonb) from (
        select p.id, p.name, p.photo, x.state from (
          select s.user_id, 'study'::text as state, max(s.last_seen_at) as t from public.study_minutes_all s
            where s.ended_at is null and not s.discarded and s.last_seen_at > now() - interval '10 minutes' group by s.user_id
          union all
          select b.user_id, 'play'::text, max(b.created_at) from public.bookings b
            where b.play_date = (now() at time zone 'Africa/Cairo')::date and b.status in ('pending','confirmed') group by b.user_id
        ) x join public.profiles p on p.id = x.user_id order by x.t desc limit 4) z))
  into nw;
  return jsonb_build_object('next_event', ev, 'next_match', bk, 'study_today', mins, 'now', nw);
end $function$;

create or replace function public.friend_presence(p_name text)
returns jsonb language plpgsql stable security definer set search_path to 'public' as $$
declare me uuid := auth.uid(); f record; q text;
begin
  perform public._need('user');
  q := lower(btrim(coalesce(p_name,'')));
  q := replace(replace(q, '@', ''), ' ', '');
  select p.id, p.name, p.username, p.last_seen_at into f
    from public.friendships fr
    join public.profiles p on p.id = case when fr.requester = me then fr.addressee else fr.requester end
   where fr.status = 'accepted' and (fr.requester = me or fr.addressee = me)
     and (lower(coalesce(p.username,'')) = q or lower(p.name) like '%' || q || '%')
   order by (lower(coalesce(p.username,'')) = q) desc, p.name
   limit 1;
  if f.id is null then return jsonb_build_object('found', false); end if;
  return jsonb_build_object('found', true, 'name', f.name, 'username', f.username,
    'online', f.last_seen_at is not null and f.last_seen_at > now() - interval '5 minutes',
    'last_seen_minutes', case when f.last_seen_at is null then null
                              else floor(extract(epoch from (now() - f.last_seen_at)) / 60)::int end);
end $$;
grant execute on function public.friend_presence(text) to authenticated, service_role;

-- ---------- one action waiting for the member's yes ----------
create table if not exists public.ai_pending_actions (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  kind text not null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table public.ai_pending_actions enable row level security;
grant select, insert, update, delete on public.ai_pending_actions to service_role;
