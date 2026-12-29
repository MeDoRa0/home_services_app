insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
select id, id, id = 'portfolio', 5 * 1024 * 1024, array['image/jpeg']
from unnest(array['portfolio', 'request-media', 'chat-media', 'identity']) as id;

-- RLS is already enabled on storage.objects by Supabase. There is no UPDATE policy, so nobody can
-- overwrite or move a file, and no policy reads request-media (F-04) or chat-media (F-05) yet.

create policy "Users upload images to their own folder" on storage.objects
  for insert to authenticated
  with check (
    bucket_id in ('portfolio', 'request-media', 'chat-media', 'identity')
    and name ~ (
      '^' || (select auth.uid())::text
      || '/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.jpg$'
    )
  );

create policy "Admins read identity images" on storage.objects
  for select to authenticated
  using (bucket_id = 'identity' and (select private.is_admin()));

-- Public URLs of the portfolio bucket skip policies. Deleting a file also needs to select it.
create policy "Users read their own portfolio files" on storage.objects
  for select to authenticated
  using (bucket_id = 'portfolio' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users delete their own portfolio files" on storage.objects
  for delete to authenticated
  using (bucket_id = 'portfolio' and (storage.foldername(name))[1] = (select auth.uid())::text);
