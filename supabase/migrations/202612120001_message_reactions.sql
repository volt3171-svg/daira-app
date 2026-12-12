-- رياكشنز على رسايل الشات: رياكشن واحد لكل مستخدم لكل رسالة.
-- الشيب بيعرض الإيموجي والعدد، والقايمة بتبعت 'react:<emoji>' والتطبيق بينادي toggle.

create table if not exists public.message_reactions (
  message_id bigint not null references public.messages(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  emoji text not null,
  created_at timestamptz not null default now(),
  primary key (message_id, user_id)
);

alter table public.message_reactions drop constraint if exists message_reactions_emoji_check;
alter table public.message_reactions add constraint message_reactions_emoji_check
  check (emoji in ('❤','😂','👍','😮','😢','🔥'));

create index if not exists message_reactions_msg on public.message_reactions(message_id);

-- الأعضاء بس اللي يشوفوا رياكشنز رسايل الروم. security definer عشان مفيش لخبطة مع RLS بتاعة messages.
create or replace function public._reactions_visible(p_msg bigint)
 returns boolean language sql stable security definer set search_path to 'public'
as $fn$
  select exists (
    select 1
    from public.messages m
    join public.members mb on mb.conv_id = m.conv_id
    where m.id = p_msg and mb.user_id = auth.uid()
  );
$fn$;

grant execute on function public._reactions_visible(bigint) to authenticated;

alter table public.message_reactions enable row level security;

drop policy if exists message_reactions_select on public.message_reactions;
create policy message_reactions_select on public.message_reactions
  for select using (public._reactions_visible(message_id));

drop policy if exists message_reactions_insert on public.message_reactions;
create policy message_reactions_insert on public.message_reactions
  for insert with check (user_id = auth.uid() and public._reactions_visible(message_id));

drop policy if exists message_reactions_delete on public.message_reactions;
create policy message_reactions_delete on public.message_reactions
  for delete using (user_id = auth.uid());

grant select, insert, delete on public.message_reactions to authenticated;

-- التحديث لايف زي باقي الشات.
do $$
begin
  alter publication supabase_realtime add table public.message_reactions;
exception when duplicate_object then null;
end $$;
