-- Stickers: a Plus/Pro perk. The pack ships inside the app (assets/stickers), the server
-- keeps the catalog and the plan check. A message carries only the sticker code, and the
-- trigger on messages rejects the insert when the sender's plan does not include stickers,
-- so editing the app does not get anyone past it.

create table if not exists public.stickers (
  code text primary key,
  pack text not null default 'bear',
  label text not null,
  asset text not null,
  position int not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.messages add column if not exists sticker text;

insert into public.stickers (code,pack,label,asset,position) values
 ('bear_01','bear','نوم عميق','assets/stickers/01.png',1),
 ('bear_02','bear','واقف كده','assets/stickers/02.png',2),
 ('bear_03','bear','وشي فيّ','assets/stickers/03.png',3),
 ('bear_04','bear','قلبي','assets/stickers/04.png',4),
 ('bear_05','bear','برد','assets/stickers/05.png',5),
 ('bear_06','bear','عيد ميلادي','assets/stickers/06.png',6),
 ('bear_07','bear','المراية','assets/stickers/07.png',7),
 ('bear_08','bear','رحلة فضاء','assets/stickers/08.png',8),
 ('bear_09','bear','تصبح على خير','assets/stickers/09.png',9),
 ('bear_10','bear','مش شايفك','assets/stickers/10.png',10),
 ('bear_11','bear','مبسوط بنفسي','assets/stickers/11.png',11),
 ('bear_12','bear','شربت','assets/stickers/12.png',12)
on conflict (code) do update set label=excluded.label, asset=excluded.asset, position=excluded.position;

create or replace function public.messages_sticker_guard()
 returns trigger language plpgsql security definer set search_path to 'public'
as $function$
declare k text; vt text;
begin
  if new.sticker is null or new.sticker = '' then return new; end if;
  if not exists (select 1 from public.stickers s where s.code = new.sticker and s.active) then
    raise exception 'sticker_unknown';
  end if;
  k := coalesce(public._plan_of(new.sender_id), 'free');
  vt := case when public._is_pro(new.sender_id) then 'pro'
             when k in ('monthly','quarterly') then 'plus' else 'free' end;
  if vt = 'free' then raise exception 'plan_required'; end if;
  return new;
end $function$;

drop trigger if exists messages_sticker_guard on public.messages;
create trigger messages_sticker_guard before insert on public.messages
  for each row execute function public.messages_sticker_guard();
