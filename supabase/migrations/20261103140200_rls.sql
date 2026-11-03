-- Row level security. Frontend route checks are not sufficient.
-- Technician visibility is limited to assigned jobs and the records those jobs require.

create or replace function internal.technician_can_access_customer(target uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.jobs
    where customer_id = target
      and technician_id = internal.current_technician_id()
  );
$$;

create or replace function internal.technician_can_access_object(target uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.jobs
    where object_id = target
      and technician_id = internal.current_technician_id()
  );
$$;

create or replace function internal.technician_can_access_project(target uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.jobs
    where project_id = target
      and technician_id = internal.current_technician_id()
    union all
    select 1
    from public.project_assignments
    where project_id = target
      and technician_id = internal.current_technician_id()
  );
$$;

create or replace function internal.technician_can_access_tour(target uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.tour_assignments
    where tour_id = target
      and technician_id = internal.current_technician_id()
  );
$$;

create or replace function internal.can_access_job(target uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.jobs
    where id = target
      and (
        internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
        or technician_id = internal.current_technician_id()
      )
  );
$$;

grant select, insert, update, delete on all tables in schema public to authenticated, service_role;
grant usage, select on all sequences in schema public to authenticated, service_role;
revoke all on all tables in schema public from anon, public;
revoke all on all sequences in schema public from anon, public;

do $$
declare
  target text;
begin
  foreach target in array array[
    'user_profiles', 'user_roles', 'technicians', 'customers', 'customer_contacts',
    'customer_objects', 'invoice_recipients', 'projects', 'project_assignments',
    'project_notes', 'quotations', 'quotation_items', 'orders', 'order_positions',
    'tours', 'tour_assignments', 'technician_unavailability', 'jobs', 'job_photos',
    'additional_work', 'invoices', 'invoice_lines', 'audit_logs'
  ]
  loop
    execute format('alter table public.%I enable row level security', target);
    execute format('alter table public.%I force row level security', target);
  end loop;
end $$;

create policy user_profiles_select on public.user_profiles
  for select to authenticated
  using (
    id = auth.uid()
    or internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
  );

create policy user_profiles_update on public.user_profiles
  for update to authenticated
  using (id = auth.uid() or internal.has_role('admin'))
  with check (id = auth.uid() or internal.has_role('admin'));

create policy user_roles_select on public.user_roles
  for select to authenticated
  using (user_id = auth.uid() or internal.has_role('admin'));

create policy user_roles_write on public.user_roles
  for all to authenticated
  using (internal.has_role('admin'))
  with check (internal.has_role('admin'));

create policy technicians_select on public.technicians
  for select to authenticated
  using (
    user_id = auth.uid()
    or internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
  );

create policy technicians_write on public.technicians
  for all to authenticated
  using (internal.has_role('admin'))
  with check (internal.has_role('admin'));

create policy customers_select on public.customers
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or internal.technician_can_access_customer(id)
  );

create policy customers_insert on public.customers
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy customers_update on public.customers
  for update to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy customer_contacts_select on public.customer_contacts
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or internal.technician_can_access_customer(customer_id)
  );

create policy customer_contacts_write on public.customer_contacts
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy customer_objects_select on public.customer_objects
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or internal.technician_can_access_object(id)
  );

create policy customer_objects_write on public.customer_objects
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy invoice_recipients_select on public.invoice_recipients
  for select to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy invoice_recipients_write on public.invoice_recipients
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy projects_select on public.projects
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or internal.technician_can_access_project(id)
  );

create policy projects_insert on public.projects
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy projects_update on public.projects
  for update to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy project_assignments_select on public.project_assignments
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or technician_id = internal.current_technician_id()
    or internal.technician_can_access_project(project_id)
  );

create policy project_assignments_write on public.project_assignments
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy project_notes_select on public.project_notes
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or internal.technician_can_access_project(project_id)
  );

create policy project_notes_insert on public.project_notes
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy project_notes_delete on public.project_notes
  for delete to authenticated
  using (
    internal.has_role('admin')
    or (internal.has_role('office') and author_id = auth.uid())
  );

create policy quotations_select on public.quotations
  for select to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy quotations_insert on public.quotations
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy quotations_update on public.quotations
  for update to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy quotation_items_all on public.quotation_items
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy orders_select on public.orders
  for select to authenticated
  using (internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[]));

create policy orders_insert on public.orders
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy orders_update on public.orders
  for update to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy order_positions_all on public.order_positions
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy tours_select on public.tours
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or internal.technician_can_access_tour(id)
  );

create policy tours_write on public.tours
  for all to authenticated
  using (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]));

create policy tour_assignments_select on public.tour_assignments
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or technician_id = internal.current_technician_id()
  );

create policy tour_assignments_write on public.tour_assignments
  for all to authenticated
  using (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]));

create policy unavailability_select on public.technician_unavailability
  for select to authenticated
  using (
    technician_id = internal.current_technician_id()
    or internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
  );

create policy unavailability_write on public.technician_unavailability
  for all to authenticated
  using (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]));

create policy jobs_select on public.jobs
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office', 'dispatcher']::public.app_role[])
    or technician_id = internal.current_technician_id()
  );

create policy jobs_insert on public.jobs
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]));

create policy jobs_update on public.jobs
  for update to authenticated
  using (
    internal.has_any_role(array['admin', 'dispatcher']::public.app_role[])
    or technician_id = internal.current_technician_id()
  )
  with check (
    internal.has_any_role(array['admin', 'dispatcher']::public.app_role[])
    or technician_id = internal.current_technician_id()
  );

create policy jobs_delete on public.jobs
  for delete to authenticated
  using (internal.has_role('admin'));

create policy job_photos_select on public.job_photos
  for select to authenticated
  using (internal.can_access_job(job_id));

create policy job_photos_insert on public.job_photos
  for insert to authenticated
  with check (
    uploaded_by = auth.uid()
    and (
      internal.has_any_role(array['admin', 'dispatcher']::public.app_role[])
      or exists (
        select 1
        from public.jobs
        where jobs.id = job_photos.job_id
          and jobs.technician_id = internal.current_technician_id()
      )
    )
  );

create policy job_photos_delete on public.job_photos
  for delete to authenticated
  using (internal.has_role('admin') or uploaded_by = auth.uid());

create policy additional_work_select on public.additional_work
  for select to authenticated
  using (
    internal.has_any_role(array['admin', 'office']::public.app_role[])
    or exists (
      select 1
      from public.jobs
      where jobs.id = additional_work.job_id
        and jobs.technician_id = internal.current_technician_id()
    )
  );

create policy additional_work_insert on public.additional_work
  for insert to authenticated
  with check (
    internal.has_any_role(array['admin', 'office']::public.app_role[])
    or exists (
      select 1
      from public.jobs
      where jobs.id = additional_work.job_id
        and jobs.technician_id = internal.current_technician_id()
    )
  );

create policy additional_work_update on public.additional_work
  for update to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy additional_work_delete on public.additional_work
  for delete to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy invoices_select on public.invoices
  for select to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy invoices_insert on public.invoices
  for insert to authenticated
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy invoices_update on public.invoices
  for update to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy invoice_lines_all on public.invoice_lines
  for all to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]))
  with check (internal.has_any_role(array['admin', 'office']::public.app_role[]));

create policy audit_logs_select on public.audit_logs
  for select to authenticated
  using (internal.has_any_role(array['admin', 'office']::public.app_role[]));

revoke all on table public.audit_logs from authenticated, service_role;
grant select on table public.audit_logs to authenticated, service_role;

grant execute on function public.dashboard_summary() to authenticated;
grant execute on function public.convert_quotation_to_order(uuid) to authenticated;
grant execute on function public.start_job(uuid) to authenticated;
grant execute on function public.complete_job(uuid, text) to authenticated;
grant execute on function public.set_user_role(uuid, public.app_role) to authenticated;
