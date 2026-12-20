-- ٩ ستيكرات جداد: الصور جوّه التطبيق (assets/stickers/18..26.png)، والكتالوج على السيرفر.
insert into public.stickers (code,pack,label,asset,position,active) values
 ('bear_18','bear','بطة','assets/stickers/18.png',18,true),
 ('bear_19','bear','غترة','assets/stickers/19.png',19,true),
 ('bear_20','bear','خروف','assets/stickers/20.png',20,true),
 ('bear_21','bear','ضفدع','assets/stickers/21.png',21,true),
 ('bear_22','bear','نجم زعلان','assets/stickers/22.png',22,true),
 ('bear_23','bear','طاقية','assets/stickers/23.png',23,true),
 ('bear_24','bear','باروكة','assets/stickers/24.png',24,true),
 ('bear_25','bear','تلج','assets/stickers/25.png',25,true),
 ('bear_26','bear','سلام','assets/stickers/26.png',26,true)
on conflict (code) do update set label=excluded.label, asset=excluded.asset, position=excluded.position, active=true;
