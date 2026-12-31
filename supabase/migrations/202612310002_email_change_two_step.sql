-- تغيير الإيميل بقى على خطوتين: تأكيد من الإيميل القديم، وبعدها لينك على الجديد.
-- قبل كده كان التأكيد على القديم بس، فأي حد يقدر يحجز إيميل حد تاني مش مسجل.
alter table public.email_changes add column if not exists old_ok_at timestamptz;
alter table public.email_changes add column if not exists token2_hash text;
