-- ميزة «درس جديد»: الدروس المحفوظة + محاولات الأسئلة.
create table if not exists public.lessons (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default '',
  bucket text not null default 'lessons',
  path text not null default '',
  source_kind text not null default 'pdf',
  pages int,
  content text,
  explanation text,
  ideas jsonb,
  questions jsonb,
  created_at timestamptz not null default now()
);
create index if not exists lessons_user_idx on public.lessons(user_id, created_at desc);

create table if not exists public.lesson_attempts (
  id bigserial primary key,
  lesson_id bigint not null references public.lessons(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  answers jsonb not null default '[]'::jsonb,
  results jsonb,
  score int not null default 0,
  total int not null default 0,
  weak jsonb,
  next_steps jsonb,
  created_at timestamptz not null default now()
);
create index if not exists lesson_attempts_lesson_idx on public.lesson_attempts(lesson_id, created_at desc);

alter table public.lessons enable row level security;
alter table public.lesson_attempts enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='lessons' and policyname='lessons_own') then
    create policy lessons_own on public.lessons for all to authenticated
      using (user_id = auth.uid()) with check (user_id = auth.uid());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='lesson_attempts' and policyname='lesson_attempts_own') then
    create policy lesson_attempts_own on public.lesson_attempts for all to authenticated
      using (user_id = auth.uid()) with check (user_id = auth.uid());
  end if;
end $$;
