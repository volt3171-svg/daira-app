create or replace function public.delete_post(p_id bigint)
returns boolean language plpgsql security definer set search_path = 'public' as $f$
declare n int;
begin
  if not public.me_active() then return false; end if;
  update public.posts set deleted = true
   where id = p_id and author_id = auth.uid() and deleted = false;
  get diagnostics n = row_count;
  return n > 0;
end $f$;

create or replace function public.edit_post(p_id bigint, p_body text, p_images text[] default null)
returns jsonb language plpgsql security definer set search_path = 'public' as $f$
declare r public.posts;
begin
  if not public.me_active() then return null; end if;
  update public.posts
     set body = coalesce(p_body, ''),
         images = case when p_images is null then images else p_images end
   where id = p_id and author_id = auth.uid() and deleted = false
   returning * into r;
  if r.id is null then return null; end if;
  return jsonb_build_object('id', r.id, 'body', coalesce(r.body,''), 'images', to_jsonb(r.images));
end $f$;

grant execute on function public.delete_post(bigint) to authenticated;
grant execute on function public.edit_post(bigint, text, text[]) to authenticated;
