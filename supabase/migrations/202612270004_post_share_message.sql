-- v266: مشاركة البوست في الشات كانت بتفشل لأن رسالة الكارت نصها فاضي،
-- وسياسة messages_insert بتشترط نص أو صورة أو ملف أو ستيكر.
-- بنسمح برسالة مشاركة بوست (payload.share = 'post' و payload.id موجود).
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert
with check (
  (sender_id = auth.uid())
  and (not deleted)
  and is_member(conv_id)
  and (not dm_blocked(conv_id))
  and (
    (char_length(text) > 0)
    or (image is not null)
    or (file_path is not null)
    or (sticker is not null and sticker <> '')
    or (
      payload is not null
      and payload->>'share' = 'post'
      and coalesce(payload->>'id', '') <> ''
    )
  )
  and (image is null or image like conv_id::text || '/%')
  and (file_path is null or file_path like conv_id::text || '/%')
);
