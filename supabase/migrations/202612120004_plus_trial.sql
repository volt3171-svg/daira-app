begin;

-- The claim survives account deletion. No phone or email is stored here.
create table if not exists public.plus_trial_claims (
  user_id uuid primary key,
  identity_key bytea not null unique,
  started_at timestamptz not null,
  ends_at timestamptz not null
);
create table if not exists public.plus_trial_secret (
  singleton boolean primary key check (singleton),
  secret bytea not null
);
alter table public.plus_trial_claims enable row level security;
alter table public.plus_trial_secret enable row level security;
revoke all on public.plus_trial_claims, public.plus_trial_secret from public, anon, authenticated;
insert into public.plus_trial_secret values (true, extensions.gen_random_bytes(32)) on conflict do nothing;

create or replace function public._plus_trial_key(p_user uuid)
returns bytea language sql stable security definer set search_path = '' as $$
  select extensions.hmac(pg_catalog.convert_to(case
    when digits ~ '^01[0125][0-9]{8}$' then 'phone:+20' || substr(digits, 2)
    when digits ~ '^00201[0125][0-9]{8}$' then 'phone:+' || substr(digits, 3)
    when digits ~ '^201[0125][0-9]{8}$' then 'phone:+' || digits
    when digits ~ '^[1-9][0-9]{7,14}$' then 'phone:+' || digits
    when email ~ '^01[0125][0-9]{8}@phone[.](lammetna|dayra)[.]app$' then 'phone:+20' || substr(email, 2, 10)
    when email <> '' then 'email:' || email
  end, 'UTF8'), s.secret, 'sha256')
  from (select lower(btrim(coalesce(u.email, ''))) as email,
    case when u.phone_confirmed_at is not null then regexp_replace(coalesce(u.phone,''), '[^0-9]', '', 'g') else '' end as digits
    from auth.users u where u.id = p_user) a
  cross join public.plus_trial_secret s;
$$;
revoke all on function public._plus_trial_key(uuid) from public, anon, authenticated;

create or replace function public.plus_trial_status()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare me uuid := auth.uid(); k bytea; trial_until timestamptz; paid_until timestamptz; eligible boolean;
begin
  perform public._need('user');
  select t.ends_at, p.plan_until into trial_until, paid_until
  from public.profiles p left join public.plus_trial_claims t on t.user_id = p.id where p.id = me;
  if trial_until > now() and trial_until = paid_until and public._plan_of(me) = 'monthly' and not public._is_pro(me) then
    return jsonb_build_object('eligible', false, 'active', true);
  end if;
  k := public._plus_trial_key(me);
  eligible := k is not null and public._plan_of(me) = 'free' and trial_until is null
    and not exists(select 1 from public.plus_trial_claims where identity_key = k)
    and not exists(select 1 from public.plus_requests where user_id = me and status = 'pending');
  return jsonb_build_object('eligible', coalesce(eligible,false), 'active', false);
end;
$$;
revoke all on function public.plus_trial_status() from public, anon;
grant execute on function public.plus_trial_status() to authenticated;

create or replace function public.plus_trial_start()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare me uuid := auth.uid(); k bytea; expires timestamptz := now() + interval '168 hours';
begin
  perform public._need('user');
  perform 1 from public.profiles where id = me and status = 'active' for update;
  if not found then raise exception 'forbidden'; end if;
  if public._plan_of(me) <> 'free' or exists(select 1 from public.plus_requests where user_id = me and status = 'pending') then
    raise exception 'plus_trial_unavailable';
  end if;
  k := public._plus_trial_key(me);
  if k is null then raise exception 'plus_trial_unavailable'; end if;
  insert into public.plus_trial_claims(user_id, identity_key, started_at, ends_at)
    values (me, k, now(), expires) on conflict do nothing;
  if not found then raise exception 'plus_trial_used'; end if;
  update public.profiles set plan = 'plus', plan_kind = 'monthly', plan_until = expires where id = me;
  return jsonb_build_object('active', true, 'ends_at', expires);
end;
$$;
revoke all on function public.plus_trial_start() from public, anon;
grant execute on function public.plus_trial_start() to authenticated;
notify pgrst, 'reload schema';
commit;
