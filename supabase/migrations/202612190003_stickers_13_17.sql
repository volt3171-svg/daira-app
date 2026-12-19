-- ٥ ستيكرات جداد: الصور جوّه التطبيق (assets/stickers/13..17.png)، والسيرفر عنده الكتالوج بس.
insert into public.stickers (code,pack,label,asset,position) values
 ('bear_13','bear','علبة','assets/stickers/13.png',13),
 ('bear_14','bear','طيار','assets/stickers/14.png',14),
 ('bear_15','bear','حلة','assets/stickers/15.png',15),
 ('bear_16','bear','بخار','assets/stickers/16.png',16),
 ('bear_17','bear','شباك','assets/stickers/17.png',17)
on conflict (code) do update set label=excluded.label, asset=excluded.asset, position=excluded.position;
