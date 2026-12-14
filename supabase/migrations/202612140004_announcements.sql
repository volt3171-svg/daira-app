-- إعلان مهم من لوحة الأدمن بيظهر في الرئيسية أول ما التطبيق يفتح.
-- إضافة بس: جدول جديد ودوال جديدة. مفيش أي تغيير على جدول أو دالة أو صلاحية موجودة.

create table if not exists public.announcements (
  id bigserial primary key,
  title text not null,
  body text not null,
  active boolean not null default true,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.announcements enable row level security;

-- فحص السوبر أدمن في مكان واحد، وبيرجع false لأي حد تاني.
create or replace function public.daira_is_super_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'super_admin'
  );
$$;

revoke all on function public.daira_is_super_admin() from public;
grant execute on function public.daira_is_super_admin() to authenticated;

drop policy if exists announcements_read on public.announcements;
create policy announcements_read on public.announcements
  for select to authenticated
  using (active or public.daira_is_super_admin());

drop policy if exists announcements_admin_write on public.announcements;
create policy announcements_admin_write on public.announcements
  for all to authenticated
  using (public.daira_is_super_admin())
  with check (public.daira_is_super_admin());

-- الإعلان الظاهر دلوقتي: الأحدث النشط، أو null لو مفيش.
create or replace function public.active_announcement() returns jsonb
language sql stable security definer set search_path = public as $$
  select to_jsonb(a) from public.announcements a
  where a.active
  order by a.created_at desc
  limit 1;
$$;

grant execute on function public.active_announcement() to authenticated;

create or replace function public.publish_announcement(p_title text, p_body text, p_active boolean default true)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare r public.announcements;
begin
  if not public.daira_is_super_admin() then raise exception 'not_admin'; end if;
  if char_length(btrim(coalesce(p_title, ''))) = 0 then raise exception 'announcement_title_required'; end if;
  if char_length(btrim(coalesce(p_body, ''))) = 0 then raise exception 'announcement_body_required'; end if;
  insert into public.announcements(title, body, active, created_by)
  values (btrim(p_title), btrim(p_body), coalesce(p_active, true), auth.uid())
  returning * into r;
  return to_jsonb(r);
end $$;

grant execute on function public.publish_announcement(text, text, boolean) to authenticated;

create or replace function public.list_announcements() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.daira_is_super_admin() then raise exception 'not_admin'; end if;
  return coalesce((
    select jsonb_agg(to_jsonb(a) order by a.created_at desc)
    from public.announcements a
  ), '[]'::jsonb);
end $$;

grant execute on function public.list_announcements() to authenticated;

create or replace function public.set_announcement_active(p_id bigint, p_active boolean) returns jsonb
language plpgsql security definer set search_path = public as $$
declare r public.announcements;
begin
  if not public.daira_is_super_admin() then raise exception 'not_admin'; end if;
  update public.announcements
     set active = coalesce(p_active, false), updated_at = now()
   where id = p_id
  returning * into r;
  if r.id is null then raise exception 'announcement_not_found'; end if;
  return to_jsonb(r);
end $$;

grant execute on function public.set_announcement_active(bigint, boolean) to authenticated;

create or replace function public.delete_announcement(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.daira_is_super_admin() then raise exception 'not_admin'; end if;
  delete from public.announcements where id = p_id;
end $$;

grant execute on function public.delete_announcement(bigint) to authenticated;
