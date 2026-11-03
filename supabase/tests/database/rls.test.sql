begin;
select plan(8);

select tests.authenticate_as('lena.vogel@fieldops.demo');

select is(
  (select count(*)::int from public.invoices),
  0,
  'a technician cannot read invoices'
);

select is(
  (select count(*)::int from public.jobs where technician_id is distinct from internal.current_technician_id()),
  0,
  'a technician cannot read another technician job'
);

select cmp_ok(
  (select count(*)::int from public.jobs),
  '>',
  0,
  'a technician can read assigned jobs'
);

select is(
  (select count(*)::int from (update public.invoices set notes = 'unauthorised' returning 1) changed),
  0,
  'a technician cannot change invoices'
);

select tests.authenticate_as('office@fieldops.demo');

select cmp_ok(
  (select count(*)::int from public.customers),
  '>=',
  8,
  'office staff can read the customer base'
);

select lives_ok(
  $$select public.convert_quotation_to_order(id)
    from public.quotations
    where quotation_number = 'AN-2026-0151'$$,
  'office staff can convert an accepted quotation'
);

select tests.authenticate_as('lena.vogel@fieldops.demo');

select throws_ok(
  $$select public.set_user_role('44444444-4444-4444-8444-444444444444', 'admin')$$,
  '42501',
  'not authorized',
  'a technician cannot grant themselves administration'
);

select tests.clear_authentication();

select throws_ok(
  'select * from public.customers',
  '42501',
  null,
  'anonymous requests cannot read customers'
);

select * from finish();
rollback;
