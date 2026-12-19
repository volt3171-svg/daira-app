-- التقييم بيشتغل لوحده بعد ما البلاغ يتسجل: pg_net بيبعت الطلب في الخلفية، فمستحيل يأخر أو يمنع تسجيل البلاغ.
create or replace function public.reports_ai_triage() returns trigger
language plpgsql security definer set search_path to 'public'
as $fn$
begin
  perform net.http_post(
    url := 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co/functions/v1/report-triage',
    headers := jsonb_build_object('Content-Type','application/json',
      'Authorization','Bearer sb_publishable_dvQYtv956hRCxH8eKg99xg_GGqp_zto'),
    body := jsonb_build_object('report_id', new.id),
    timeout_milliseconds := 15000);
  return new;
end $fn$;
drop trigger if exists reports_ai_triage on public.reports;
create trigger reports_ai_triage after insert on public.reports
  for each row execute function public.reports_ai_triage();
