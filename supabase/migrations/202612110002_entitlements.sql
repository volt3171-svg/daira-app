-- Entitlements: one server-side source of truth for what a plan unlocks, plus the
-- checks that stop a premium write when the plan does not cover it. The app only reads
-- my_entitlements() and draws locks; it never decides what is allowed.
--
-- Also closes two admin gaps: a super_admin gets a notification when a Plus request
-- arrives, and the same transfer reference cannot be submitted twice.

create table if not exists public.cosmetic_frames (
  id text primary key,
  label text not null,
  tier text not null check (tier in ('plus','pro')),
  ring jsonb not null default '{}'::jsonb,
  position int not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.profiles add column if not exists frame text;

insert into public.cosmetic_frames (id,label,tier,ring,position) values
 ('mint','أخضر دايرة','plus','{"a":"#1FA37B","b":"#4FD1A5"}',1),
 ('gold','دهبي','plus','{"a":"#E0A63C","b":"#F2CE84"}',2),
 ('ink','كريمي هادي','plus','{"a":"#F4FBF7","b":"#9DB4D9"}',3),
 ('owner','تاج دايرة','pro','{"a":"#1FA37B","b":"#E0A63C","crown":true}',4)
on conflict (id) do nothing;

alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check
  check (kind = any (array['message','news','system','establishment','booking','plus']));

create unique index if not exists plus_requests_ref_uniq on public.plus_requests (lower(trim(ref))) where ref is not null;

CREATE OR REPLACE FUNCTION public.my_entitlements()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := auth.uid(); k text; vt text; lim int; plim int; win int; pro boolean; fr jsonb; f text;
begin
  perform public._need('user');
  pro := public._is_pro(me);
  k := coalesce(public._plan_of(me), 'free');
  vt := case when pro then 'pro' when k in ('monthly','quarterly') then 'plus' else 'free' end;
  if vt = 'free' then
    select coalesce(value::int, 50) into lim from public.app_settings where key = 'ai_free_daily';
    select coalesce(value::int, 1500) into plim from public.app_settings where key = 'ai_free_monthly';
    win := 30;
  elsif k = 'quarterly' then
    select coalesce(value::int, 250) into lim from public.app_settings where key = 'ai_plus_daily';
    select coalesce(value::int, 22500) into plim from public.app_settings where key = 'ai_plus_quarterly';
    win := 90;
  elsif pro then
    select coalesce(value::int, 1000) into lim from public.app_settings where key = 'ai_limit_pro';
    select coalesce(value::int, 30000) into plim from public.app_settings where key = 'ai_pro_period';
    win := 30;
  else
    select coalesce(value::int, 250) into lim from public.app_settings where key = 'ai_plus_daily';
    select coalesce(value::int, 7500) into plim from public.app_settings where key = 'ai_plus_monthly';
    win := 30;
  end if;
  select frame into f from public.profiles where id = me;
  select coalesce(jsonb_agg(jsonb_build_object('id', cf.id, 'label', cf.label, 'tier', cf.tier, 'ring', cf.ring) order by cf.position), '[]'::jsonb)
    into fr from public.cosmetic_frames cf
    where cf.active and (cf.tier = 'plus' or (cf.tier = 'pro' and vt = 'pro'));
  return jsonb_build_object(
    'plan', k, 'tier', vt, 'is_pro', pro,
    'frame', f,
    'frames', fr,
    'emoji', vt in ('plus','pro'),
    'badge', vt,
    'voice', pro,
    'ai_daily', lim, 'ai_period', plim, 'period_days', win,
    'plan_until', (select plan_until from public.profiles where id = me));
end $function$

CREATE OR REPLACE FUNCTION public.set_frame(p_frame text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := auth.uid(); tier text; t text; k text;
begin
  perform public._need('user');
  k := coalesce(public._plan_of(me), 'free');
  tier := case when public._is_pro(me) then 'pro' when k in ('monthly','quarterly') then 'plus' else 'free' end;
  if p_frame is null or p_frame = '' then
    update public.profiles set frame = null where id = me;
    return jsonb_build_object('ok', true, 'frame', null);
  end if;
  select cf.tier into t from public.cosmetic_frames cf where cf.id = p_frame and cf.active;
  if t is null then raise exception 'frame_unknown'; end if;
  if tier = 'free' then raise exception 'plan_required'; end if;
  if t = 'pro' and tier <> 'pro' then raise exception 'plan_required'; end if;
  update public.profiles set frame = p_frame where id = me;
  return jsonb_build_object('ok', true, 'frame', p_frame);
end $function$

CREATE OR REPLACE FUNCTION public.plus_submit(p_kind text, p_method text, p_ref text, p_proof text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := auth.uid(); amt int; rid bigint; nref text; adm record;
begin
  perform public._need('user');
  if p_kind not in ('monthly', 'quarterly') then raise exception 'bad_plan'; end if;
  if p_method not in ('vodafone', 'instapay') then raise exception 'bad_method'; end if;
  if length(trim(coalesce(p_ref, ''))) < 4 then raise exception 'bad_ref'; end if;
  nref := lower(trim(p_ref));
  -- نفس رقم العملية مايتقبلش مرتين، لا من نفس الحساب ولا من حساب تاني.
  if exists (select 1 from public.plus_requests where lower(trim(ref)) = nref) then
    raise exception 'ref_used';
  end if;
  if exists (select 1 from public.plus_requests where user_id = me and status = 'pending') then
    raise exception 'pending_exists';
  end if;
  select coalesce(value::int, case when p_kind = 'monthly' then 49 else 129 end) into amt
    from public.app_settings
    where key = case when p_kind = 'monthly' then 'plus_price_monthly' else 'plus_price_quarterly' end;
  amt := coalesce(amt, case when p_kind = 'monthly' then 49 else 129 end);
  insert into public.plus_requests(user_id, plan_kind, amount, method, ref, proof_path)
    values (me, p_kind, amt, p_method, left(trim(p_ref), 120), nullif(trim(coalesce(p_proof, '')), ''))
    returning id into rid;
  perform public._audit('plus_request', 'plus_requests', rid::text,
    jsonb_build_object('kind', p_kind, 'method', p_method, 'amount', amt));
  -- الأدمن لازم يعرف إن فيه طلب جديد من غير ما يفتح الشاشة.
  for adm in select id from public.profiles where role = 'super_admin' and status = 'active' loop
    insert into public.notifications(user_id, kind, title, body, ref)
      values (adm.id, 'plus', 'طلب بلس جديد',
              'وصل طلب ' || case when p_kind = 'quarterly' then '٣ شهور' else 'شهري' end || ' بمبلغ ' || amt || ' جنيه. راجعه من شاشة الإدارة.',
              rid::text);
  end loop;
  return jsonb_build_object('ok', true, 'id', rid, 'amount', amt);
end $function$


grant execute on function public.my_entitlements() to authenticated;
grant execute on function public.set_frame(text) to authenticated;
