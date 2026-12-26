-- شارة التوثيق في التعليقات: author.verified_kind زي ما البوستات بترجّعه.
create or replace function public.post_comments_list(p_post bigint)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $function$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', c.id,
    'body', c.body,
    'created_at', c.created_at,
    'author', jsonb_build_object(
      'id', c.author_id,
      'name', coalesce(pr.name, ''),
      'photo', pr.photo,
      'verified_kind', coalesce(pr.verified_kind, '')
    )
  ) order by c.created_at asc), '[]'::jsonb)
  from public.post_comments c left join public.profiles pr on pr.id = c.author_id
  where c.post_id = p_post and c.deleted = false
$function$;
