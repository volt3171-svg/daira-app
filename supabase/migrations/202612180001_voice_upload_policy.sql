-- إصلاح سياسة رفع الرسايل الصوتية في بكت chat
-- السبب: السياسة القديمة كانت شرطية (RESTRICTIVE) وبتقرا metadata->>'size'
-- و metadata->>'mimetype' وقت الـINSERT، والحقول دي بتتكتب بعد ما الملف يترفع،
-- فكل رفع صوت كان بيترفض بخطأ RLS.
-- الشكل والمسار والملكية بتتفحص هنا؛ الحجم ونوع الملف بيتفحصوا في تريجر
-- _guard_voice_note بعد الرفع (file_size <= 1MB و mimetype = audio/mp4).

drop policy if exists chat_voice_upload on storage.objects;

create policy chat_voice_upload on storage.objects
  as restrictive
  for insert
  to authenticated
  with check (
    bucket_id <> 'chat'
    or split_part(name, '/', 2) !~~ '%\_voice\_%'
    or (
      name ~ '^[0-9]{1,15}/[0-9a-f-]{36}_voice_[0-9a-f-]{36}\.m4a$'
      and split_part(split_part(name, '/', 2), '_voice_', 1) = (auth.uid())::text
    )
  );
