-- Structured free slots for the assistant's booking action (same rules as the member list).
create or replace function public.ai_free_slot_list(p_days integer default 7)
returns jsonb language sql stable security definer set search_path to 'public' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'slot', s.id, 'pitch', p.name, 'area', coalesce(p.area,''), 'city', coalesce(p.city,''),
    'date', d::date, 'dow', extract(isodow from d)::int,
    'hour', extract(hour from (public.slot_start(d::date, s.start_time) at time zone 'Africa/Cairo'))::int,
    'minute', extract(minute from (public.slot_start(d::date, s.start_time) at time zone 'Africa/Cairo'))::int,
    'minutes', coalesce(s.minutes,60),
    'price', coalesce(s.price_per_hour, p.price_per_hour, 0),
    'deposit', case when coalesce(e.deposit_fixed,0) > 0 then e.deposit_fixed
                    when coalesce(e.deposit_percent,0) > 0 then ceil(public.unit_total(coalesce(s.price_per_hour,p.price_per_hour,0), coalesce(s.minutes,60), coalesce(p.unit_kind,'pitch')) * e.deposit_percent / 100.0)::int
                    else 0 end,
    'place', coalesce(e.name, p.name)
  ) order by d, s.start_time, p.name), '[]'::jsonb)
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
                    where b.slot_id = s.id and b.play_date = d::date and b.status in ('pending','confirmed'));
$$;
grant execute on function public.ai_free_slot_list(integer) to authenticated, service_role;
