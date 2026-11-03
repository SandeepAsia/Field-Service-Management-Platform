-- FieldOps core schema.
-- Money is stored in euro cents. VAT is calculated by database triggers,
-- not by the client. See 20261103140100_business_rules.sql.

create extension if not exists pgcrypto;

create type public.app_role as enum ('admin', 'office', 'dispatcher', 'technician');
create type public.customer_status as enum ('active', 'inactive', 'prospect');
create type public.project_status as enum ('draft', 'active', 'on_hold', 'completed', 'cancelled');
create type public.quotation_status as enum ('draft', 'sent', 'accepted', 'rejected', 'expired', 'converted');
create type public.order_status as enum ('open', 'in_progress', 'completed', 'cancelled', 'invoiced');
create type public.job_status as enum ('scheduled', 'en_route', 'in_progress', 'completed', 'cancelled');
create type public.tour_status as enum ('planned', 'in_progress', 'completed', 'cancelled');
create type public.invoice_status as enum ('draft', 'review', 'ready', 'sent', 'paid', 'overdue', 'dunning', 'cancelled');
create type public.line_item_kind as enum ('service', 'product', 'travel', 'flat_rate');
create type public.audit_action as enum ('insert', 'update', 'delete');

create sequence public.customer_number_seq start with 20001;
create sequence public.object_number_seq start with 20001;
create sequence public.project_number_seq start with 20001;
create sequence public.quotation_number_seq start with 20001;
create sequence public.order_number_seq start with 20001;
create sequence public.job_number_seq start with 20001;
create sequence public.tour_number_seq start with 20001;
create sequence public.invoice_number_seq start with 20001;
create sequence public.employee_number_seq start with 20001;

create table public.user_profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null unique,
  full_name text not null check (char_length(full_name) between 2 and 120),
  phone text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.user_profiles (id) on delete cascade,
  role public.app_role not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.technicians (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.user_profiles (id) on delete cascade,
  employee_number text not null unique,
  display_name text not null,
  phone text,
  specialization text not null,
  base_location text not null,
  weekly_hours numeric(4, 1) not null default 40 check (weekly_hours > 0 and weekly_hours <= 50),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  customer_number text not null unique,
  company_name text not null check (char_length(company_name) between 2 and 200),
  status public.customer_status not null default 'prospect',
  vat_id text,
  tax_number text,
  street text not null,
  postal_code text not null,
  city text not null,
  country char(2) not null default 'DE' check (country ~ '^[A-Z]{2}$'),
  phone text,
  email text,
  website text,
  notes text,
  payment_terms_days integer not null default 14 check (payment_terms_days between 0 and 120),
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.customer_contacts (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers (id) on delete cascade,
  first_name text not null,
  last_name text not null,
  job_title text,
  email text,
  phone text,
  mobile text,
  is_primary boolean not null default false,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index customer_contacts_one_primary
  on public.customer_contacts (customer_id)
  where is_primary;

create table public.customer_objects (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers (id) on delete cascade,
  object_number text not null unique,
  name text not null,
  object_type text not null,
  street text not null,
  postal_code text not null,
  city text not null,
  country char(2) not null default 'DE' check (country ~ '^[A-Z]{2}$'),
  access_notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.invoice_recipients (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers (id) on delete cascade,
  name text not null,
  email text,
  street text not null,
  postal_code text not null,
  city text not null,
  country char(2) not null default 'DE' check (country ~ '^[A-Z]{2}$'),
  vat_id text,
  reference_text text,
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index invoice_recipients_one_default
  on public.invoice_recipients (customer_id)
  where is_default;

create table public.projects (
  id uuid primary key default gen_random_uuid(),
  project_number text not null unique,
  customer_id uuid not null references public.customers (id),
  object_id uuid references public.customer_objects (id),
  title text not null,
  description text,
  status public.project_status not null default 'draft',
  starts_on date,
  ends_on date,
  budget_cents bigint check (budget_cents is null or budget_cents >= 0),
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_on is null or starts_on is null or ends_on >= starts_on)
);

create table public.project_assignments (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects (id) on delete cascade,
  technician_id uuid not null references public.technicians (id),
  responsibility text not null,
  assigned_at timestamptz not null default now(),
  unique (project_id, technician_id)
);

create table public.project_notes (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects (id) on delete cascade,
  author_id uuid not null references public.user_profiles (id),
  body text not null check (char_length(body) between 1 and 4000),
  created_at timestamptz not null default now()
);

create table public.quotations (
  id uuid primary key default gen_random_uuid(),
  quotation_number text not null unique,
  customer_id uuid not null references public.customers (id),
  object_id uuid references public.customer_objects (id),
  project_id uuid references public.projects (id),
  invoice_recipient_id uuid references public.invoice_recipients (id),
  status public.quotation_status not null default 'draft',
  title text not null,
  valid_until date,
  currency char(3) not null default 'EUR' check (currency = 'EUR'),
  notes text,
  internal_notes text,
  subtotal_cents bigint not null default 0 check (subtotal_cents >= 0),
  vat_cents bigint not null default 0 check (vat_cents >= 0),
  total_cents bigint not null default 0 check (total_cents >= 0),
  converted_order_id uuid,
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.quotation_items (
  id uuid primary key default gen_random_uuid(),
  quotation_id uuid not null references public.quotations (id) on delete cascade,
  position_number integer not null check (position_number > 0),
  kind public.line_item_kind not null,
  sku text,
  description text not null,
  quantity numeric(12, 3) not null check (quantity > 0),
  unit text not null check (char_length(unit) between 1 and 20),
  unit_price_cents bigint not null check (unit_price_cents >= 0),
  vat_rate numeric(4, 2) not null check (vat_rate in (0, 7, 19)),
  line_net_cents bigint not null default 0 check (line_net_cents >= 0),
  line_vat_cents bigint not null default 0 check (line_vat_cents >= 0),
  line_gross_cents bigint not null default 0 check (line_gross_cents >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (quotation_id, position_number)
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  quotation_id uuid unique references public.quotations (id),
  customer_id uuid not null references public.customers (id),
  object_id uuid references public.customer_objects (id),
  project_id uuid references public.projects (id),
  invoice_recipient_id uuid references public.invoice_recipients (id),
  status public.order_status not null default 'open',
  title text not null,
  order_date date not null default current_date,
  requested_on date,
  notes text,
  subtotal_cents bigint not null default 0 check (subtotal_cents >= 0),
  vat_cents bigint not null default 0 check (vat_cents >= 0),
  total_cents bigint not null default 0 check (total_cents >= 0),
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.quotations
  add constraint quotations_converted_order_id_fkey
  foreign key (converted_order_id) references public.orders (id);

create table public.order_positions (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  source_quotation_item_id uuid references public.quotation_items (id),
  position_number integer not null check (position_number > 0),
  kind public.line_item_kind not null,
  sku text,
  description text not null,
  quantity numeric(12, 3) not null check (quantity > 0),
  unit text not null check (char_length(unit) between 1 and 20),
  unit_price_cents bigint not null check (unit_price_cents >= 0),
  vat_rate numeric(4, 2) not null check (vat_rate in (0, 7, 19)),
  line_net_cents bigint not null default 0 check (line_net_cents >= 0),
  line_vat_cents bigint not null default 0 check (line_vat_cents >= 0),
  line_gross_cents bigint not null default 0 check (line_gross_cents >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (order_id, position_number)
);

create table public.tours (
  id uuid primary key default gen_random_uuid(),
  tour_number text not null unique,
  tour_date date not null,
  name text not null,
  region text not null,
  status public.tour_status not null default 'planned',
  dispatcher_id uuid references public.user_profiles (id),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.tour_assignments (
  id uuid primary key default gen_random_uuid(),
  tour_id uuid not null references public.tours (id) on delete cascade,
  technician_id uuid not null references public.technicians (id),
  vehicle_label text,
  sort_order integer not null default 1 check (sort_order > 0),
  unique (tour_id, technician_id)
);

create table public.technician_unavailability (
  id uuid primary key default gen_random_uuid(),
  technician_id uuid not null references public.technicians (id) on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  reason text not null,
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create table public.jobs (
  id uuid primary key default gen_random_uuid(),
  job_number text not null unique,
  customer_id uuid not null references public.customers (id),
  object_id uuid not null references public.customer_objects (id),
  project_id uuid references public.projects (id),
  order_id uuid references public.orders (id),
  order_position_id uuid references public.order_positions (id),
  tour_id uuid references public.tours (id),
  technician_id uuid references public.technicians (id),
  title text not null,
  description text,
  status public.job_status not null default 'scheduled',
  priority smallint not null default 3 check (priority between 1 and 5),
  scheduled_start timestamptz not null,
  scheduled_end timestamptz not null,
  started_at timestamptz,
  completed_at timestamptz,
  work_notes text,
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (scheduled_end > scheduled_start),
  check (completed_at is null or started_at is null or completed_at >= started_at),
  check (status not in ('in_progress', 'completed') or started_at is not null),
  check (status <> 'completed' or completed_at is not null)
);

create table public.job_photos (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs (id) on delete cascade,
  storage_path text not null unique,
  file_name text not null,
  content_type text not null,
  size_bytes integer not null check (size_bytes > 0 and size_bytes <= 10485760),
  caption text,
  uploaded_by uuid not null references public.user_profiles (id),
  created_at timestamptz not null default now()
);

create table public.additional_work (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs (id) on delete cascade,
  description text not null,
  quantity numeric(12, 3) not null check (quantity > 0),
  unit text not null check (char_length(unit) between 1 and 20),
  unit_price_cents bigint not null check (unit_price_cents >= 0),
  vat_rate numeric(4, 2) not null check (vat_rate in (0, 7, 19)),
  line_net_cents bigint not null default 0 check (line_net_cents >= 0),
  line_vat_cents bigint not null default 0 check (line_vat_cents >= 0),
  line_gross_cents bigint not null default 0 check (line_gross_cents >= 0),
  billable boolean not null default true,
  created_by uuid not null references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.invoices (
  id uuid primary key default gen_random_uuid(),
  invoice_number text not null unique,
  customer_id uuid not null references public.customers (id),
  invoice_recipient_id uuid references public.invoice_recipients (id),
  order_id uuid references public.orders (id),
  project_id uuid references public.projects (id),
  status public.invoice_status not null default 'draft',
  issue_date date not null,
  due_date date not null,
  subtotal_cents bigint not null default 0 check (subtotal_cents >= 0),
  vat_cents bigint not null default 0 check (vat_cents >= 0),
  total_cents bigint not null default 0 check (total_cents >= 0),
  paid_cents bigint not null default 0 check (paid_cents >= 0),
  dunning_level integer not null default 0 check (dunning_level between 0 and 3),
  dunning_proposed_at timestamptz,
  payment_clarification boolean not null default false,
  payment_note text,
  notes text,
  created_by uuid references public.user_profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (due_date >= issue_date),
  check (paid_cents <= total_cents)
);

create table public.invoice_lines (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices (id) on delete cascade,
  position_number integer not null check (position_number > 0),
  source_order_position_id uuid references public.order_positions (id),
  source_additional_work_id uuid references public.additional_work (id),
  kind public.line_item_kind not null,
  description text not null,
  quantity numeric(12, 3) not null check (quantity > 0),
  unit text not null check (char_length(unit) between 1 and 20),
  unit_price_cents bigint not null check (unit_price_cents >= 0),
  vat_rate numeric(4, 2) not null check (vat_rate in (0, 7, 19)),
  line_net_cents bigint not null default 0 check (line_net_cents >= 0),
  line_vat_cents bigint not null default 0 check (line_vat_cents >= 0),
  line_gross_cents bigint not null default 0 check (line_gross_cents >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (invoice_id, position_number)
);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid,
  action public.audit_action not null,
  entity_type text not null,
  entity_id uuid not null,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now(),
  constraint audit_logs_actor_id_fkey foreign key (actor_id) references public.user_profiles (id)
);

create index customers_status_idx on public.customers (status);
create index customers_company_name_idx on public.customers (company_name);
create index customer_contacts_customer_idx on public.customer_contacts (customer_id);
create index customer_objects_customer_idx on public.customer_objects (customer_id);
create index invoice_recipients_customer_idx on public.invoice_recipients (customer_id);
create index projects_customer_idx on public.projects (customer_id);
create index projects_status_idx on public.projects (status);
create index quotations_customer_idx on public.quotations (customer_id);
create index quotations_status_idx on public.quotations (status);
create index orders_customer_idx on public.orders (customer_id);
create index orders_status_idx on public.orders (status);
create index jobs_technician_idx on public.jobs (technician_id, scheduled_start);
create index jobs_schedule_idx on public.jobs (scheduled_start);
create index jobs_status_idx on public.jobs (status);
create index jobs_customer_idx on public.jobs (customer_id);
create index jobs_tour_idx on public.jobs (tour_id);
create index jobs_order_idx on public.jobs (order_id);
create index tours_date_idx on public.tours (tour_date);
create index invoices_status_idx on public.invoices (status, due_date);
create index invoices_customer_idx on public.invoices (customer_id);
create index additional_work_job_idx on public.additional_work (job_id);
create index job_photos_job_idx on public.job_photos (job_id);
create index unavailability_technician_idx on public.technician_unavailability (technician_id, starts_at);
create index audit_logs_entity_idx on public.audit_logs (entity_type, entity_id, created_at desc);
create index audit_logs_created_idx on public.audit_logs (created_at desc);

comment on table public.customers is 'Bill-to companies and organisations served by Rheinland Technikdienst.';
comment on column public.quotations.subtotal_cents is 'Net document total in euro cents. Maintained by trigger.';
comment on column public.invoices.paid_cents is 'Amount received in euro cents. Cannot exceed the gross total.';
comment on table public.audit_logs is 'Append-only record of business table changes. Clients cannot write this table.';
