-- سياسة الإدخال كانت بتطلب نص أو صورة، فروسالة الستيكر (نص فاضي وصورة فاضية)
-- كانت بتترفض من غير ما توصل للtrigger. الستيكر بقى مسموح.
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert with check (
  sender_id = auth.uid()
  and not deleted
  and is_member(conv_id)
  and not dm_blocked(conv_id)
  and (
    char_length(text) > 0
    or image is not null
    or (sticker is not null and sticker <> '')
  )
  and (image is null or image like (conv_id::text || '/%'))
);
