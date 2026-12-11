-- الصوت بقى لكل الخطط مش برو بس.
create or replace function public.voice_config()
returns jsonb
language sql
stable security definer
set search_path to 'public'
as $function$
  select jsonb_build_object(
    'live', coalesce((select value from public.app_settings where key = 'voice_live'), '0') = '1',
    'pro_only', false
  );
$function$;
