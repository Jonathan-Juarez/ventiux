insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'backups',
  'backups',
  false,
  26214400,
  array['application/zip', 'application/octet-stream']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 26214400,
  allowed_mime_types = array['application/zip', 'application/octet-stream'];

drop policy if exists "backups_select_own" on storage.objects;
create policy "backups_select_own"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'backups'
    and name = (select auth.uid())::text || '/backup.zip'
  );

drop policy if exists "backups_insert_own" on storage.objects;
create policy "backups_insert_own"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'backups'
    and name = (select auth.uid())::text || '/backup.zip'
  );

drop policy if exists "backups_update_own_daily" on storage.objects;
create policy "backups_update_own_daily"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'backups'
    and name = (select auth.uid())::text || '/backup.zip'
    and coalesce(updated_at, created_at) <= now() - interval '24 hours'
  )
  with check (
    bucket_id = 'backups'
    and name = (select auth.uid())::text || '/backup.zip'
  );
