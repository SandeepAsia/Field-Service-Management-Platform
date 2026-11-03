-- Business rules, audit logging, and privileged operations.
-- Trigger helpers live in the internal schema so PostgREST cannot expose them.
-- Money rounding matches src/domain/money.ts: round the net line, then round VAT.

create schema if not exists internal;

create or replace function internal.has_role(requested public.app_role)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles
    where user_id = auth.uid()
      and role = requested
  );
$$;

create or replace function internal.has_any_role(requested public.app_role[])
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles
    where user_id = auth.uid()
      and role = any (requested)
  );
$$;

create or replace function internal.current_technician_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.technicians
  where user_id = auth.uid()
    and is_active
  limit 1;
$$;

create or replace function internal.is_trusted_writer()
returns boolean
language sql
stable
set search_path = public
as $$
  select current_user in ('postgres', 'supabase_admin', 'service_role');
$$;

create or replace function internal.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function internal.assign_customer_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.customer_number is null or btrim(new.customer_number) = '' then
    new.customer_number := 'KD-' || lpad(nextval('public.customer_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_object_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.object_number is null or btrim(new.object_number) = '' then
    new.object_number := 'OB-' || lpad(nextval('public.object_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_project_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.project_number is null or btrim(new.project_number) = '' then
    new.project_number := 'PR-' || lpad(nextval('public.project_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_quotation_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.quotation_number is null or btrim(new.quotation_number) = '' then
    new.quotation_number := 'AN-' || lpad(nextval('public.quotation_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_order_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.order_number is null or btrim(new.order_number) = '' then
    new.order_number := 'AU-' || lpad(nextval('public.order_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_job_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.job_number is null or btrim(new.job_number) = '' then
    new.job_number := 'EB-' || lpad(nextval('public.job_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_tour_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.tour_number is null or btrim(new.tour_number) = '' then
    new.tour_number := 'TR-' || lpad(nextval('public.tour_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_invoice_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.invoice_number is null or btrim(new.invoice_number) = '' then
    new.invoice_number := 'RE-' || lpad(nextval('public.invoice_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.assign_employee_number()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.employee_number is null or btrim(new.employee_number) = '' then
    new.employee_number := 'MA-' || lpad(nextval('public.employee_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create or replace function internal.quotation_transition_allowed(
  from_status public.quotation_status,
  to_status public.quotation_status
)
returns boolean
language sql
immutable
as $$
  select case
    when from_status = to_status then true
    when from_status = 'draft' and to_status in ('sent', 'rejected') then true
    when from_status = 'sent' and to_status in ('accepted', 'rejected', 'expired') then true
    when from_status = 'accepted' and to_status = 'converted' then true
    else false
  end;
$$;

create or replace function internal.order_transition_allowed(
  from_status public.order_status,
  to_status public.order_status
)
returns boolean
language sql
immutable
as $$
  select case
    when from_status = to_status then true
    when from_status = 'open' and to_status in ('in_progress', 'cancelled') then true
    when from_status = 'in_progress' and to_status in ('completed', 'cancelled') then true
    when from_status = 'completed' and to_status = 'invoiced' then true
    else false
  end;
$$;

create or replace function internal.invoice_transition_allowed(
  from_status public.invoice_status,
  to_status public.invoice_status
)
returns boolean
language sql
immutable
as $$
  select case
    when from_status = to_status then true
    when from_status = 'draft' and to_status in ('review', 'cancelled') then true
    when from_status = 'review' and to_status in ('ready', 'draft', 'cancelled') then true
    when from_status = 'ready' and to_status in ('sent', 'review', 'cancelled') then true
    when from_status = 'sent' and to_status in ('paid', 'overdue', 'dunning') then true
    when from_status = 'overdue' and to_status in ('paid', 'dunning') then true
    when from_status = 'dunning' and to_status = 'paid' then true
    else false
  end;
$$;

-- Keep in sync with src/domain/jobs.ts.
create or replace function internal.job_transition_allowed(
  actor text,
  from_status public.job_status,
  to_status public.job_status
)
returns boolean
language sql
immutable
as $$
  select case
    when from_status = to_status then true
    when actor = 'office' then false
    when actor = 'technician' then
      (from_status = 'scheduled' and to_status in ('en_route', 'in_progress'))
      or (from_status = 'en_route' and to_status = 'in_progress')
      or (from_status = 'in_progress' and to_status = 'completed')
    else
      (from_status = 'scheduled' and to_status in ('en_route', 'in_progress', 'cancelled'))
      or (from_status = 'en_route' and to_status in ('in_progress', 'cancelled'))
      or (from_status = 'in_progress' and to_status in ('completed', 'cancelled'))
  end;
$$;

create or replace function internal.price_line()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  net bigint;
  vat bigint;
begin
  net := round(new.quantity * new.unit_price_cents::numeric, 0)::bigint;
  vat := round((net * new.vat_rate) / 100, 0)::bigint;
  new.line_net_cents := net;
  new.line_vat_cents := vat;
  new.line_gross_cents := net + vat;
  return new;
end;
$$;

create or replace function internal.refresh_quotation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  parent uuid := coalesce(new.quotation_id, old.quotation_id);
begin
  update public.quotations q
  set subtotal_cents = totals.net,
      vat_cents = totals.vat,
      total_cents = totals.gross
  from (
    select
      coalesce(sum(line_net_cents), 0)::bigint as net,
      coalesce(sum(line_vat_cents), 0)::bigint as vat,
      coalesce(sum(line_gross_cents), 0)::bigint as gross
    from public.quotation_items
    where quotation_id = parent
  ) totals
  where q.id = parent;
  return null;
exception
  when triggered_data_change_violation then
    return null;
end;
$$;

create or replace function internal.refresh_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  parent uuid := coalesce(new.order_id, old.order_id);
begin
  update public.orders o
  set subtotal_cents = totals.net,
      vat_cents = totals.vat,
      total_cents = totals.gross
  from (
    select
      coalesce(sum(line_net_cents), 0)::bigint as net,
      coalesce(sum(line_vat_cents), 0)::bigint as vat,
      coalesce(sum(line_gross_cents), 0)::bigint as gross
    from public.order_positions
    where order_id = parent
  ) totals
  where o.id = parent;
  return null;
exception
  when triggered_data_change_violation then
    return null;
end;
$$;

create or replace function internal.refresh_invoice()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  parent uuid := coalesce(new.invoice_id, old.invoice_id);
begin
  update public.invoices i
  set subtotal_cents = totals.net,
      vat_cents = totals.vat,
      total_cents = totals.gross
  from (
    select
      coalesce(sum(line_net_cents), 0)::bigint as net,
      coalesce(sum(line_vat_cents), 0)::bigint as vat,
      coalesce(sum(line_gross_cents), 0)::bigint as gross
    from public.invoice_lines
    where invoice_id = parent
  ) totals
  where i.id = parent;
  return null;
exception
  when triggered_data_change_violation then
    return null;
end;
$$;

create or replace function internal.protect_quotation()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if internal.is_trusted_writer() then
    return new;
  end if;

  new.quotation_number := old.quotation_number;
  new.customer_id := old.customer_id;
  new.subtotal_cents := old.subtotal_cents;
  new.vat_cents := old.vat_cents;
  new.total_cents := old.total_cents;
  new.converted_order_id := old.converted_order_id;
  new.currency := old.currency;

  if new.status = 'converted' and old.status is distinct from 'converted' then
    raise exception 'quotations are converted by convert_quotation_to_order'
      using errcode = '42501';
  end if;
  if not internal.quotation_transition_allowed(old.status, new.status) then
    raise exception 'invalid quotation status transition from % to %', old.status, new.status
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace function internal.protect_order()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if internal.is_trusted_writer() then
    return new;
  end if;

  new.order_number := old.order_number;
  new.quotation_id := old.quotation_id;
  new.customer_id := old.customer_id;
  new.subtotal_cents := old.subtotal_cents;
  new.vat_cents := old.vat_cents;
  new.total_cents := old.total_cents;

  if not internal.order_transition_allowed(old.status, new.status) then
    raise exception 'invalid order status transition from % to %', old.status, new.status
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace function internal.protect_invoice()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if internal.is_trusted_writer() then
    return new;
  end if;

  new.invoice_number := old.invoice_number;
  new.customer_id := old.customer_id;
  new.order_id := old.order_id;
  new.subtotal_cents := old.subtotal_cents;
  new.vat_cents := old.vat_cents;
  new.total_cents := old.total_cents;

  if not internal.invoice_transition_allowed(old.status, new.status) then
    raise exception 'invalid invoice status transition from % to %', old.status, new.status
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace function internal.guard_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' or auth.uid() is null or internal.has_role('admin') then
    return new;
  end if;
  if new.id <> auth.uid() then
    raise exception 'cannot edit another profile' using errcode = '42501';
  end if;
  if new.email is distinct from old.email
    or new.is_active is distinct from old.is_active then
    raise exception 'cannot change protected profile fields' using errcode = '42501';
  end if;
  return new;
end;
$$;

create or replace function internal.guard_role()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    return coalesce(new, old);
  end if;
  if not internal.has_role('admin') then
    raise exception 'only administrators can assign roles' using errcode = '42501';
  end if;
  return coalesce(new, old);
end;
$$;

create or replace function internal.enforce_job()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  actor text;
begin
  if auth.uid() is null or internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]) then
    actor := 'dispatcher';
  elsif internal.has_role('technician') then
    actor := 'technician';
  else
    actor := 'office';
  end if;

  if tg_op = 'INSERT' then
    if auth.uid() is not null and actor <> 'dispatcher' then
      raise exception 'not authorized to create jobs' using errcode = '42501';
    end if;
  else
    if actor = 'office' then
      raise exception 'not authorized to modify jobs' using errcode = '42501';
    end if;

    if actor = 'technician' then
      if old.technician_id is distinct from internal.current_technician_id() then
        raise exception 'not authorized to modify this job' using errcode = '42501';
      end if;
      new.customer_id := old.customer_id;
      new.object_id := old.object_id;
      new.project_id := old.project_id;
      new.order_id := old.order_id;
      new.order_position_id := old.order_position_id;
      new.tour_id := old.tour_id;
      new.technician_id := old.technician_id;
      new.job_number := old.job_number;
      new.title := old.title;
      new.description := old.description;
      new.priority := old.priority;
      new.scheduled_start := old.scheduled_start;
      new.scheduled_end := old.scheduled_end;
      new.created_by := old.created_by;
      new.created_at := old.created_at;
      if new.status is not distinct from old.status then
        new.started_at := old.started_at;
        new.completed_at := old.completed_at;
      elsif new.status = 'completed' then
        new.completed_at := now();
        new.started_at := coalesce(old.started_at, now());
      elsif new.status = 'in_progress' then
        new.started_at := coalesce(old.started_at, now());
        new.completed_at := old.completed_at;
      else
        new.started_at := old.started_at;
        new.completed_at := old.completed_at;
      end if;
    end if;

    if not internal.job_transition_allowed(actor, old.status, new.status) then
      raise exception 'invalid job status transition from % to %', old.status, new.status
        using errcode = '23514';
    end if;
  end if;

  if new.status in ('in_progress', 'completed') and new.started_at is null then
    new.started_at := coalesce(new.scheduled_start, now());
  end if;
  if new.status = 'completed' and new.completed_at is null then
    new.completed_at := now();
  end if;
  return new;
end;
$$;

create or replace function internal.assert_customer_scope()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  payload jsonb := to_jsonb(new);
  customer uuid := (payload ->> 'customer_id')::uuid;
  object_customer uuid;
  project_customer uuid;
  project_object uuid;
  order_customer uuid;
  recipient_customer uuid;
begin
  if customer is null then
    raise exception 'customer is required' using errcode = '23514';
  end if;

  if nullif(payload ->> 'object_id', '') is not null then
    select o.customer_id into object_customer
    from public.customer_objects o
    where o.id = (payload ->> 'object_id')::uuid;
    if object_customer is distinct from customer then
      raise exception 'object does not belong to the customer' using errcode = '23514';
    end if;
  end if;

  if nullif(payload ->> 'project_id', '') is not null then
    select p.customer_id, p.object_id
    into project_customer, project_object
    from public.projects p
    where p.id = (payload ->> 'project_id')::uuid;
    if project_customer is distinct from customer then
      raise exception 'project does not belong to the customer' using errcode = '23514';
    end if;
    if project_object is not null
      and nullif(payload ->> 'object_id', '') is not null
      and project_object is distinct from (payload ->> 'object_id')::uuid then
      raise exception 'object does not match the project' using errcode = '23514';
    end if;
  end if;

  if nullif(payload ->> 'order_id', '') is not null then
    select o.customer_id into order_customer
    from public.orders o
    where o.id = (payload ->> 'order_id')::uuid;
    if order_customer is distinct from customer then
      raise exception 'order does not belong to the customer' using errcode = '23514';
    end if;
  end if;

  if nullif(payload ->> 'invoice_recipient_id', '') is not null then
    select r.customer_id into recipient_customer
    from public.invoice_recipients r
    where r.id = (payload ->> 'invoice_recipient_id')::uuid;
    if recipient_customer is distinct from customer then
      raise exception 'invoice recipient does not belong to the customer' using errcode = '23514';
    end if;
  end if;

  return new;
end;
$$;

create or replace function internal.guard_photo()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.storage_path !~ ('^' || new.job_id::text || '/[^/].+') then
    raise exception 'storage path must stay inside the job folder' using errcode = '23514';
  end if;
  if new.content_type not in ('image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif') then
    raise exception 'unsupported photo type' using errcode = '23514';
  end if;
  if auth.uid() is not null and not internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]) then
    new.uploaded_by := auth.uid();
  end if;
  return new;
end;
$$;

create or replace function internal.guard_additional_work()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null and not internal.has_any_role(array['admin', 'office']::public.app_role[]) then
    if not exists (
      select 1
      from public.jobs
      where id = new.job_id
        and technician_id = internal.current_technician_id()
    ) then
      raise exception 'not authorized to record additional work' using errcode = '42501';
    end if;
    new.created_by := auth.uid();
  end if;
  return new;
end;
$$;

create or replace function internal.audit_row()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  new_json jsonb;
  old_json jsonb;
  row_id uuid;
begin
  if tg_op in ('INSERT', 'UPDATE') then
    new_json := to_jsonb(new);
    row_id := (new_json ->> 'id')::uuid;
  end if;
  if tg_op in ('UPDATE', 'DELETE') then
    old_json := to_jsonb(old);
    row_id := coalesce(row_id, (old_json ->> 'id')::uuid);
  end if;

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, old_data, new_data)
  values (
    auth.uid(),
    lower(tg_op)::public.audit_action,
    tg_table_name,
    row_id,
    case when tg_op = 'INSERT' then null else old_json end,
    case when tg_op = 'DELETE' then null else new_json end
  );

  return coalesce(new, old);
end;
$$;

create or replace function internal.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  resolved_name text;
begin
  resolved_name := coalesce(
    nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Neuer Benutzer'
  );
  if char_length(resolved_name) < 2 then
    resolved_name := 'Neuer Benutzer';
  end if;

  insert into public.user_profiles (id, email, full_name)
  values (
    new.id,
    coalesce(new.email, new.id::text || '@users.fieldops.local'),
    left(resolved_name, 120)
  );
  return new;
end;
$$;

create trigger assign_customer_number
  before insert on public.customers
  for each row execute function internal.assign_customer_number();
create trigger assign_object_number
  before insert on public.customer_objects
  for each row execute function internal.assign_object_number();
create trigger assign_project_number
  before insert on public.projects
  for each row execute function internal.assign_project_number();
create trigger assign_quotation_number
  before insert on public.quotations
  for each row execute function internal.assign_quotation_number();
create trigger assign_order_number
  before insert on public.orders
  for each row execute function internal.assign_order_number();
create trigger assign_job_number
  before insert on public.jobs
  for each row execute function internal.assign_job_number();
create trigger assign_tour_number
  before insert on public.tours
  for each row execute function internal.assign_tour_number();
create trigger assign_invoice_number
  before insert on public.invoices
  for each row execute function internal.assign_invoice_number();
create trigger assign_employee_number
  before insert on public.technicians
  for each row execute function internal.assign_employee_number();

create trigger trg_a_customer_scope
  before insert or update on public.projects
  for each row execute function internal.assert_customer_scope();
create trigger trg_a_customer_scope
  before insert or update on public.quotations
  for each row execute function internal.assert_customer_scope();
create trigger trg_a_customer_scope
  before insert or update on public.orders
  for each row execute function internal.assert_customer_scope();
create trigger trg_a_customer_scope
  before insert or update on public.jobs
  for each row execute function internal.assert_customer_scope();
create trigger trg_a_customer_scope
  before insert or update on public.invoices
  for each row execute function internal.assert_customer_scope();

create trigger trg_a_protect
  before update on public.quotations
  for each row execute function internal.protect_quotation();
create trigger trg_a_protect
  before update on public.orders
  for each row execute function internal.protect_order();
create trigger trg_a_protect
  before update on public.invoices
  for each row execute function internal.protect_invoice();
create trigger trg_a_guard_profile
  before update on public.user_profiles
  for each row execute function internal.guard_profile();
create trigger trg_a_guard_role
  before insert or update or delete on public.user_roles
  for each row execute function internal.guard_role();
create trigger trg_a_enforce_job
  before insert or update on public.jobs
  for each row execute function internal.enforce_job();
create trigger trg_a_guard_photo
  before insert or update on public.job_photos
  for each row execute function internal.guard_photo();
create trigger trg_a_guard_additional_work
  before insert or update on public.additional_work
  for each row execute function internal.guard_additional_work();

create trigger trg_a_price_line
  before insert or update on public.quotation_items
  for each row execute function internal.price_line();
create trigger trg_a_price_line
  before insert or update on public.order_positions
  for each row execute function internal.price_line();
create trigger trg_a_price_line
  before insert or update on public.invoice_lines
  for each row execute function internal.price_line();
create trigger trg_a_price_line
  before insert or update on public.additional_work
  for each row execute function internal.price_line();

create trigger trg_z_refresh
  after insert or update or delete on public.quotation_items
  for each row execute function internal.refresh_quotation();
create trigger trg_z_refresh
  after insert or update or delete on public.order_positions
  for each row execute function internal.refresh_order();
create trigger trg_z_refresh
  after insert or update or delete on public.invoice_lines
  for each row execute function internal.refresh_invoice();

do $$
declare
  target text;
begin
  foreach target in array array[
    'user_profiles', 'user_roles', 'technicians', 'customers', 'customer_contacts',
    'customer_objects', 'invoice_recipients', 'projects', 'quotations', 'quotation_items',
    'orders', 'order_positions', 'tours', 'jobs', 'additional_work', 'invoices', 'invoice_lines'
  ]
  loop
    execute format(
      'create trigger trg_b_updated_at before update on public.%I for each row execute function internal.set_updated_at()',
      target
    );
  end loop;

  foreach target in array array[
    'user_profiles', 'user_roles', 'technicians', 'customers', 'customer_contacts',
    'customer_objects', 'invoice_recipients', 'projects', 'project_assignments',
    'project_notes', 'quotations', 'quotation_items', 'orders', 'order_positions',
    'tours', 'tour_assignments', 'technician_unavailability', 'jobs', 'job_photos',
    'additional_work', 'invoices', 'invoice_lines'
  ]
  loop
    execute format(
      'create trigger trg_z_audit after insert or update or delete on public.%I for each row execute function internal.audit_row()',
      target
    );
  end loop;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function internal.handle_new_user();

create or replace function public.convert_quotation_to_order(target_quotation uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  source public.quotations;
  new_order_id uuid;
  new_number text;
begin
  if auth.uid() is null or not internal.has_any_role(array['admin', 'office']::public.app_role[]) then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  select * into source
  from public.quotations
  where id = target_quotation
  for update;

  if not found then
    raise exception 'quotation not found' using errcode = 'P0002';
  end if;
  if source.status <> 'accepted' then
    raise exception 'only accepted quotations can be converted' using errcode = '23514';
  end if;
  if source.converted_order_id is not null then
    raise exception 'quotation is already converted' using errcode = '23514';
  end if;
  if not exists (select 1 from public.quotation_items where quotation_id = source.id) then
    raise exception 'quotation has no positions' using errcode = '23514';
  end if;

  new_number := 'AU-' || lpad(nextval('public.order_number_seq')::text, 5, '0');

  insert into public.orders (
    order_number, quotation_id, customer_id, object_id, project_id,
    invoice_recipient_id, status, title, order_date, notes, created_by
  ) values (
    new_number, source.id, source.customer_id, source.object_id, source.project_id,
    source.invoice_recipient_id, 'open', source.title, current_date, source.notes, auth.uid()
  )
  returning id into new_order_id;

  insert into public.order_positions (
    order_id, source_quotation_item_id, position_number, kind, sku, description,
    quantity, unit, unit_price_cents, vat_rate
  )
  select
    new_order_id, item.id, item.position_number, item.kind, item.sku, item.description,
    item.quantity, item.unit, item.unit_price_cents, item.vat_rate
  from public.quotation_items item
  where item.quotation_id = source.id
  order by item.position_number;

  update public.quotations
  set status = 'converted',
      converted_order_id = new_order_id
  where id = source.id;

  return new_order_id;
end;
$$;

create or replace function public.start_job(target_job uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  job public.jobs;
  actor text;
begin
  select * into job from public.jobs where id = target_job for update;
  if not found then
    raise exception 'job not found' using errcode = 'P0002';
  end if;

  if auth.uid() is null then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  if internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]) then
    actor := 'dispatcher';
  elsif job.technician_id = internal.current_technician_id() then
    actor := 'technician';
  else
    raise exception 'not authorized' using errcode = '42501';
  end if;

  if not internal.job_transition_allowed(actor, job.status, 'in_progress') then
    raise exception 'job cannot be started from status %', job.status using errcode = '23514';
  end if;

  update public.jobs
  set status = 'in_progress'
  where id = target_job;

  return target_job;
end;
$$;

create or replace function public.complete_job(target_job uuid, completion_notes text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  job public.jobs;
  actor text;
begin
  select * into job from public.jobs where id = target_job for update;
  if not found then
    raise exception 'job not found' using errcode = 'P0002';
  end if;

  if auth.uid() is null then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  if internal.has_any_role(array['admin', 'dispatcher']::public.app_role[]) then
    actor := 'dispatcher';
  elsif job.technician_id = internal.current_technician_id() then
    actor := 'technician';
  else
    raise exception 'not authorized' using errcode = '42501';
  end if;

  if not internal.job_transition_allowed(actor, job.status, 'completed') then
    raise exception 'job cannot be completed from status %', job.status using errcode = '23514';
  end if;

  update public.jobs
  set status = 'completed',
      work_notes = case
        when completion_notes is null or btrim(completion_notes) = '' then work_notes
        else completion_notes
      end
  where id = target_job;

  return target_job;
end;
$$;

create or replace function public.set_user_role(target_user uuid, new_role public.app_role)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or not internal.has_role('admin') then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  if not exists (select 1 from public.user_profiles where id = target_user) then
    raise exception 'user not found' using errcode = 'P0002';
  end if;

  if target_user = auth.uid() and new_role <> 'admin' then
    if (select count(*) from public.user_roles where role = 'admin') < 2 then
      raise exception 'the last administrator cannot be demoted' using errcode = '42501';
    end if;
  end if;

  insert into public.user_roles (user_id, role)
  values (target_user, new_role)
  on conflict (user_id) do update
    set role = excluded.role;
end;
$$;

create or replace function public.dashboard_summary()
returns jsonb
language plpgsql
stable
security invoker
set search_path = public
as $$
declare
  today_start timestamptz;
  today_end timestamptz;
  week_start timestamptz;
  week_end timestamptz;
begin
  today_start := date_trunc('day', now() at time zone 'Europe/Berlin') at time zone 'Europe/Berlin';
  today_end := today_start + interval '1 day';
  week_start := date_trunc('week', now() at time zone 'Europe/Berlin') at time zone 'Europe/Berlin';
  week_end := week_start + interval '1 week';

  return jsonb_build_object(
    'customers', (select count(*)::int from public.customers),
    'active_projects', (select count(*)::int from public.projects where status = 'active'),
    'open_orders', (select count(*)::int from public.orders where status in ('open', 'in_progress')),
    'jobs_today', (
      select count(*)::int
      from public.jobs
      where scheduled_start >= today_start
        and scheduled_start < today_end
        and status <> 'cancelled'
    ),
    'invoices_in_review', case
      when internal.has_role('admin') or internal.has_role('office')
        then (select count(*)::int from public.invoices where status = 'review')
      else null
    end,
    'workload', coalesce((
      select jsonb_agg(to_jsonb(row) order by row.display_name)
      from (
        select
          t.id as technician_id,
          t.display_name,
          count(j.id)::int as job_count,
          (count(j.id) filter (where j.status = 'completed'))::int as completed_count
        from public.technicians t
        left join public.jobs j
          on j.technician_id = t.id
         and j.scheduled_start >= week_start
         and j.scheduled_start < week_end
         and j.status <> 'cancelled'
        where t.is_active
        group by t.id, t.display_name
      ) row
    ), '[]'::jsonb),
    'todays_jobs', coalesce((
      select jsonb_agg(to_jsonb(row) order by row.scheduled_start)
      from (
        select
          jobs.id,
          jobs.job_number,
          jobs.title,
          jobs.status,
          jobs.scheduled_start,
          jobs.scheduled_end,
          customers.company_name as customer_name,
          customer_objects.name as object_name,
          customer_objects.city as object_city,
          technicians.display_name as technician_name
        from public.jobs jobs
        join public.customers customers on customers.id = jobs.customer_id
        join public.customer_objects customer_objects on customer_objects.id = jobs.object_id
        left join public.technicians technicians on technicians.id = jobs.technician_id
        where jobs.scheduled_start >= today_start
          and jobs.scheduled_start < today_end
          and jobs.status <> 'cancelled'
      ) row
    ), '[]'::jsonb)
  );
end;
$$;

revoke all on schema internal from public, anon;
grant usage on schema internal to authenticated, service_role;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'supabase_auth_admin') then
    grant usage on schema internal to supabase_auth_admin;
    grant execute on function internal.handle_new_user() to supabase_auth_admin;
  end if;
end $$;

grant execute on all functions in schema internal to authenticated, service_role;
revoke all on all functions in schema public from public, anon;

alter default privileges in schema internal
  grant execute on functions to authenticated, service_role;

comment on function public.convert_quotation_to_order(uuid) is
  'Creates an order from an accepted quotation. Office and admin only.';
comment on function public.start_job(uuid) is
  'Moves an assigned job to in progress and stamps the server start time.';
comment on function public.complete_job(uuid, text) is
  'Completes an in-progress job and stamps the server completion time.';
comment on function public.set_user_role(uuid, public.app_role) is
  'Replaces the single business role of a user. Administrators only.';
comment on function public.dashboard_summary() is
  'Role-scoped dashboard counts. Runs as the caller so RLS filters every table.';
