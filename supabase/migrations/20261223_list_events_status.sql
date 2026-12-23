-- list_events was showing cancelled events to members: it filtered by time and
-- type but never by status. Cancelled (and done) events stay out of the list now.
create or replace function public.list_events(p_type text default null, p_area text default null, p_q text default '', p_include_past boolean default false)
returns table(id bigint, title text, type text, cover text, starts_at timestamptz, area text, city text, max_participants integer, taken integer, waitlisted integer, fee integer, status text, reg_deadline timestamptz, my_status text)
language plpgsql stable security definer set search_path to 'public' as $function$
declare me uuid := auth.uid();
begin perform public._need('user');
  return query select e.id, e.title, e.type, e.cover, e.starts_at, e.area, e.city, e.max_participants,
    public.event_taken(e.id), public.event_waiting(e.id), e.fee, e.status, e.reg_deadline,
    (select r.status from public.event_regs r where r.event_id = e.id and r.user_id = me)
  from public.events e
  where coalesce(e.status, 'published') = 'published'
    and (coalesce(p_include_past, false) or e.starts_at > now() - interval '6 hours')
    and (p_type is null or p_type = '' or e.type = p_type)
    and (p_area is null or p_area = '' or e.area ilike '%' || p_area || '%' or e.city ilike '%' || p_area || '%')
    and (coalesce(p_q, '') = '' or e.title ilike '%' || p_q || '%' or e.description ilike '%' || p_q || '%' or e.area ilike '%' || p_q || '%')
  order by e.starts_at limit 100;
end $function$;
