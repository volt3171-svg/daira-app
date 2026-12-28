-- جداول جديدة = مفيش grants افتراضية، فبنمنحها صراحة (RLS لسه هي الحاكم).
grant select, insert, update, delete on public.lessons to authenticated, service_role;
grant select, insert, update, delete on public.lesson_attempts to authenticated, service_role;
grant usage, select on sequence public.lessons_id_seq to authenticated, service_role;
grant usage, select on sequence public.lesson_attempts_id_seq to authenticated, service_role;

-- «حفظ في مكتبتي»: الدرس بيتعمل مش محفوظ، والزرار بيحفظه.
alter table public.lessons add column if not exists saved boolean not null default false;
