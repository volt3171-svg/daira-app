-- تقييم البلاغات بالذكاء الاصطناعي: تصنيف + شدة + ملخص + اقتراح إجراء + رد للعضو.
-- التقييم بيحصل بعد ما البلاغ يتسجل، فلو المزوّد وقع البلاغ محفوظ عادي وبيفضل من غير تقييم.
alter table public.reports
  add column if not exists ai_type text,
  add column if not exists ai_severity text,
  add column if not exists ai_summary text,
  add column if not exists ai_action text,
  add column if not exists ai_reply text,
  add column if not exists ai_model text,
  add column if not exists ai_status text,
  add column if not exists ai_replied_at timestamptz,
  add column if not exists ai_checked_at timestamptz,
  add column if not exists ai_new_type boolean not null default false,
  add column if not exists needs_human boolean not null default false;

create table if not exists public.report_types (
  code text primary key,
  label_ar text not null,
  severity_default text not null default 'normal',
  action_ar text,
  active boolean not null default true,
  proposed boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.report_types enable row level security;

insert into public.report_types (code,label_ar,severity_default,action_ar) values
 ('harassment','تحرش أو إساءة','high','إنذار للمستخدم وإخفاء المحتوى'),
 ('spam','سبام أو إعلانات','low','حذف المحتوى'),
 ('fake_account','حساب مزيف','normal','مراجعة الحساب'),
 ('hate','كلام كراهية','high','حذف المحتوى وإنذار'),
 ('nudity','محتوى غير لائق','high','حذف المحتوى'),
 ('scam','نصب أو احتيال','high','إيقاف الحساب مؤقتًا'),
 ('bug','مشكلة تقنية','normal','تحويل للفريق التقني'),
 ('other','حاجة تانية','normal','مراجعة يدوية')
on conflict (code) do nothing;
