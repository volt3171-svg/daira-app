-- Read-only: return only the five quota settings shown on the Plus page.
begin;
create or replace function public.plus_plan_limits()
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $function$
begin
  perform public._need('user');
  return (
    select jsonb_object_agg(key, value::int)
    from public.app_settings
    where key in ('ai_free_daily', 'ai_free_monthly', 'ai_plus_daily', 'ai_plus_monthly', 'ai_plus_quarterly')
  );
end;
$function$;
revoke all on function public.plus_plan_limits() from public, anon;
grant execute on function public.plus_plan_limits() to authenticated;
notify pgrst, 'reload schema';
commit;
