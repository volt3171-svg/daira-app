-- مفتاح تشغيل الصوت الجديد (LiveKit). مقفول لحد ما المفاتيح توصل.
insert into public.app_settings(key, value) values ('voice_live', '0')
on conflict (key) do nothing;

-- التطبيق بيقرأ منه: الصوت الجديد شغال ولا لأ، والغرف المفتوحة.
create or replace function public.voice_config()
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'live', coalesce((select value from public.app_settings where key = 'voice_live'), '0') = '1',
    'pro_only', true
  );
$$;
revoke all on function public.voice_config() from public;
grant execute on function public.voice_config() to anon, authenticated;
