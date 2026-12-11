-- دالة voice-token بتقرا الغرفة والعضوية بمفتاح السيرفر عشان تطلع توكن المكالمة.
-- الجرانت ده للسيرفر بس، مفيش أي وصول جديد من التطبيق نفسه.
grant select on public.study_rooms to service_role;
grant select on public.study_room_members to service_role;
