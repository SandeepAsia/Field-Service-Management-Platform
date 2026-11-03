-- Private job photo bucket. Policies are skipped when this migration is
-- applied somewhere without Supabase Storage.

do $$
begin
  if not exists (select 1 from pg_namespace where nspname = 'storage') then
    raise notice 'storage schema is absent; skipping job photo bucket';
    return;
  end if;

  insert into storage.buckets (id, name, "public", file_size_limit, allowed_mime_types)
  values (
    'job-photos',
    'job-photos',
    false,
    10485760,
    array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif']
  )
  on conflict (id) do update
    set "public" = false,
        file_size_limit = excluded.file_size_limit,
        allowed_mime_types = excluded.allowed_mime_types;

  execute 'drop policy if exists job_photos_storage_select on storage.objects';
  execute 'drop policy if exists job_photos_storage_insert on storage.objects';
  execute 'drop policy if exists job_photos_storage_delete on storage.objects';

  execute $policy$
    create policy job_photos_storage_select on storage.objects
      for select to authenticated
      using (
        bucket_id = 'job-photos'
        and internal.can_access_job(((storage.foldername(name))[1])::uuid)
      )
  $policy$;

  execute $policy$
    create policy job_photos_storage_insert on storage.objects
      for insert to authenticated
      with check (
        bucket_id = 'job-photos'
        and (
          internal.has_any_role(array['admin', 'dispatcher']::public.app_role[])
          or exists (
            select 1
            from public.jobs
            where jobs.id = ((storage.foldername(name))[1])::uuid
              and jobs.technician_id = internal.current_technician_id()
          )
        )
      )
  $policy$;

  execute $policy$
    create policy job_photos_storage_delete on storage.objects
      for delete to authenticated
      using (
        bucket_id = 'job-photos'
        and (internal.has_role('admin') or owner = auth.uid())
      )
  $policy$;
end $$;
