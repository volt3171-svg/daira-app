-- بوست بصورة من غير كلام: النص والتيتل يقدروا يبقوا فاضيين
alter table public.posts drop constraint if exists posts_body_check;
alter table public.posts add constraint posts_body_check check (char_length(body) <= 4000);
alter table public.posts drop constraint if exists posts_title_check;
alter table public.posts add constraint posts_title_check check (char_length(title) <= 120);
