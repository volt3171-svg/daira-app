-- اسم إنجليزي اختياري جانب الاسم العربي.
-- إضافة عمود جديد بس: مفيش تغيير على أي عمود أو دالة أو صلاحية موجودة،
-- والقراءة والكتابة بتمشي على نفس سياسات profiles الموجودة.
alter table public.profiles add column if not exists name_en text;
