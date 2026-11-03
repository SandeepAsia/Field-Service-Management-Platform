-- Local demo data for Rheinland Technikdienst GmbH.
-- Password for every account: FieldOps#Demo1
-- Dates are relative to current_date so "today" stays current after a reset.

create or replace function public._seed_demo_user(
  user_id uuid,
  user_email text,
  full_name text,
  assigned_role public.app_role,
  phone text
)
returns void
language plpgsql
security definer
set search_path = public, auth, extensions
as $$
begin
  if exists (select 1 from auth.users where id = user_id or email = user_email) then
    update public.user_profiles
    set full_name = _seed_demo_user.full_name,
        phone = _seed_demo_user.phone
    where id = user_id;

    insert into public.user_roles (user_id, role)
    values (user_id, assigned_role)
    on conflict (user_id) do nothing;
    return;
  end if;

  insert into auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    confirmation_token,
    email_change,
    email_change_token_new,
    recovery_token
  ) values (
    '00000000-0000-0000-0000-000000000000',
    user_id,
    'authenticated',
    'authenticated',
    user_email,
    crypt('FieldOps#Demo1', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('full_name', full_name),
    now(),
    now(),
    encode(gen_random_bytes(16), 'hex'),
    '',
    encode(gen_random_bytes(16), 'hex'),
    encode(gen_random_bytes(16), 'hex')
  );

  insert into auth.identities (
    id,
    user_id,
    identity_data,
    provider,
    provider_id,
    last_sign_in_at,
    created_at,
    updated_at
  ) values (
    gen_random_uuid(),
    user_id,
    jsonb_build_object('sub', user_id::text, 'email', user_email, 'email_verified', true),
    'email',
    user_id::text,
    now(),
    now(),
    now()
  );

  update public.user_profiles
  set full_name = _seed_demo_user.full_name,
      phone = _seed_demo_user.phone
  where id = user_id;

  insert into public.user_roles (user_id, role)
  values (user_id, assigned_role);
end;
$$;

select public._seed_demo_user(
  '11111111-1111-4111-8111-111111111111',
  'admin@fieldops.demo',
  'Sabine Krämer',
  'admin',
  '+49 221 998810'
);
select public._seed_demo_user(
  '22222222-2222-4222-8222-222222222222',
  'office@fieldops.demo',
  'Thomas Weber',
  'office',
  '+49 221 998811'
);
select public._seed_demo_user(
  '33333333-3333-4333-8333-333333333333',
  'dispatcher@fieldops.demo',
  'Nadine Schulz',
  'dispatcher',
  '+49 221 998812'
);
select public._seed_demo_user(
  '44444444-4444-4444-8444-444444444444',
  'lena.vogel@fieldops.demo',
  'Lena Vogel',
  'technician',
  '+49 172 4401181'
);
select public._seed_demo_user(
  '55555555-5555-4555-8555-555555555555',
  'omar.hassan@fieldops.demo',
  'Omar Hassan',
  'technician',
  '+49 172 4401182'
);
select public._seed_demo_user(
  '66666666-6666-4666-8666-666666666666',
  'pia.berg@fieldops.demo',
  'Pia Berg',
  'technician',
  '+49 172 4401183'
);

drop function public._seed_demo_user(uuid, text, text, public.app_role, text);

do $$
declare
  sabine uuid := '11111111-1111-4111-8111-111111111111';
  thomas uuid := '22222222-2222-4222-8222-222222222222';
  nadine uuid := '33333333-3333-4333-8333-333333333333';
  lena_user uuid := '44444444-4444-4444-8444-444444444444';
  omar_user uuid := '55555555-5555-4555-8555-555555555555';
  pia_user uuid := '66666666-6666-4666-8666-666666666666';
  lena uuid;
  omar uuid;
  pia uuid;
  mueller uuid;
  klinik uuid;
  stadtwerke uuid;
  becker uuid;
  hafen uuid;
  hoffmann uuid;
  campus uuid;
  kranz uuid;
  mueller_werk uuid;
  klinik_haus uuid;
  stadt_nord uuid;
  becker_objekt uuid;
  hafen_halle uuid;
  hoffmann_filiale uuid;
  kranz_werkstatt uuid;
  mueller_recipient uuid;
  projekt_mueller uuid;
  projekt_klinik uuid;
  projekt_becker uuid;
  projekt_hafen uuid;
  angebot_offen uuid;
  angebot_klinik uuid;
  angebot_becker uuid;
  angebot_hafen uuid;
  auftrag_hafen uuid;
  auftrag_mueller uuid;
  auftrag_klinik uuid;
  auftrag_alt uuid;
  tour_lena uuid;
  tour_omar uuid;
  tour_pia uuid;
  job_klinik uuid;
begin
  if exists (select 1 from public.customers where customer_number = 'KD-10041') then
    return;
  end if;

  insert into public.technicians (
    user_id, employee_number, display_name, phone, specialization, base_location, weekly_hours
  ) values
    (lena_user, 'MA-1008', 'Lena Vogel', '+49 172 4401181', 'Heizung und Sanitär', 'Köln', 39),
    (omar_user, 'MA-1014', 'Omar Hassan', '+49 172 4401182', 'Elektro und Lüftung', 'Düsseldorf', 40),
    (pia_user, 'MA-1021', 'Pia Berg', '+49 172 4401183', 'Kälte- und Klimatechnik', 'Köln', 35);

  select id into omar from public.technicians where user_id = omar_user;
  select id into pia from public.technicians where user_id = pia_user;
  select id into lena from public.technicians where user_id = lena_user;

  insert into public.customers (
    customer_number, company_name, status, vat_id, street, postal_code, city, phone, email,
    payment_terms_days, notes, created_by
  ) values
    ('KD-10041', 'Müller Anlagenbau GmbH', 'active', 'DE214880101', 'Industriestraße 18', '51063', 'Köln', '+49 221 640210', 'rechnung@mueller-anlagenbau.example', 14, 'Rahmenvertrag Heizung und Störungsdienst Werk 2.', thomas),
    ('KD-10042', 'Klinik am Rhein gGmbH', 'active', 'DE198220334', 'Rheinufer 7', '40213', 'Düsseldorf', '+49 211 550010', 'technik@klinik-am-rhein.example', 30, 'Zutritt über Technikhof, Anmeldung bei Pforte B.', thomas),
    ('KD-10043', 'Stadtwerke Bonn GmbH', 'active', 'DE122009811', 'Theaterstraße 24', '53111', 'Bonn', '+49 228 7110', 'einkauf@stadtwerke-bonn.example', 30, 'Wartung nur nach Freigabe der Netzleitung.', thomas),
    ('KD-10044', 'Becker Immobilien KG', 'active', 'DE277651009', 'Ehrenfeldgürtel 90', '50823', 'Köln', '+49 221 473300', 'verwaltung@becker-immobilien.example', 14, 'Zwölf Wohneinheiten, Hausmeister vor Ort ab 8 Uhr.', thomas),
    ('KD-10045', 'Hafenlogistik Duisburg GmbH', 'active', 'DE144908772', 'Hafenstraße 51', '47119', 'Duisburg', '+49 203 880040', 'facility@hafenlogistik-duisburg.example', 21, 'Kälteanlage Halle 4, Sicherheitsunterweisung erforderlich.', thomas),
    ('KD-10046', 'Bäckerei Hoffmann OHG', 'active', 'DE309441228', 'Hauptstraße 12', '51373', 'Leverkusen', '+49 214 66019', 'info@baeckerei-hoffmann.example', 7, 'Produktion läuft ab 3 Uhr. Einsätze nach 9 Uhr legen.', thomas),
    ('KD-10047', 'RheinEnergie Campus Services GmbH', 'prospect', 'DE255019934', 'Parkgürtel 24', '50823', 'Köln', '+49 221 1780', 'campus@rheinenergie-services.example', 14, 'Erstgespräch für Wartungsrahmen liegt im Entwurf.', thomas),
    ('KD-10048', 'Autohaus Kranz GmbH', 'active', 'DE166702451', 'Siegburger Straße 210', '53229', 'Bonn', '+49 228 430060', 'werkstatt@autohaus-kranz.example', 14, 'Ladeinfrastruktur und Werkstattlüftung.', thomas);

  select id into mueller from public.customers where customer_number = 'KD-10041';
  select id into klinik from public.customers where customer_number = 'KD-10042';
  select id into stadtwerke from public.customers where customer_number = 'KD-10043';
  select id into becker from public.customers where customer_number = 'KD-10044';
  select id into hafen from public.customers where customer_number = 'KD-10045';
  select id into hoffmann from public.customers where customer_number = 'KD-10046';
  select id into campus from public.customers where customer_number = 'KD-10047';
  select id into kranz from public.customers where customer_number = 'KD-10048';

  insert into public.customer_contacts (
    customer_id, first_name, last_name, job_title, email, phone, is_primary
  ) values
    (mueller, 'Karin', 'Müller', 'Geschäftsführung', 'karin.mueller@mueller-anlagenbau.example', '+49 221 640211', true),
    (mueller, 'Jörg', 'Schmidt', 'Instandhaltung', 'j.schmidt@mueller-anlagenbau.example', '+49 221 640240', false),
    (klinik, 'Dr. Helen', 'Arndt', 'Technische Leitung', 'h.arndt@klinik-am-rhein.example', '+49 211 550019', true),
    (stadtwerke, 'Markus', 'Klein', 'Netzbetrieb', 'm.klein@stadtwerke-bonn.example', '+49 228 711220', true),
    (becker, 'Silke', 'Becker', 'Verwaltung', 's.becker@becker-immobilien.example', '+49 221 473301', true),
    (hafen, 'Deniz', 'Yilmaz', 'Facility Management', 'd.yilmaz@hafenlogistik-duisburg.example', '+49 203 880041', true),
    (hoffmann, 'Petra', 'Hoffmann', 'Inhaberin', 'petra@baeckerei-hoffmann.example', '+49 214 66019', true),
    (kranz, 'Holger', 'Kranz', 'Werkstattleitung', 'h.kranz@autohaus-kranz.example', '+49 228 430061', true),
    (campus, 'Ines', 'Vogel', 'Einkauf', 'i.vogel@rheinenergie-services.example', '+49 221 178210', true);

  insert into public.customer_objects (
    customer_id, object_number, name, object_type, street, postal_code, city, access_notes
  ) values
    (mueller, 'OB-10041', 'Werk 2 Heizhaus', 'Betrieb', 'Industriestraße 18a', '51063', 'Köln', 'Schlüssel im Schlüsseltresor, Code beim Innendienst.'),
    (klinik, 'OB-10042', 'Haus B Technikzentrale', 'Klinik', 'Rheinufer 7', '40213', 'Düsseldorf', 'Begleitung durch Haustechnik erforderlich.'),
    (stadtwerke, 'OB-10043', 'Umspannwerk Nord', 'Anlage', 'Am Nordhafen 4', '53117', 'Bonn', 'PSA und Anmeldung 24 Stunden vorher.'),
    (becker, 'OB-10044', 'Wohnanlage Ehrenfeld', 'Wohnen', 'Ehrenfeldgürtel 90', '50823', 'Köln', 'Hausmeisterbüro im Erdgeschoss.'),
    (hafen, 'OB-10045', 'Halle 4 Kälte', 'Logistik', 'Hafenstraße 51', '47119', 'Duisburg', 'Sicherheitsunterweisung am Tor 2.'),
    (hoffmann, 'OB-10046', 'Filiale Wiesdorf', 'Laden', 'Hauptstraße 12', '51373', 'Leverkusen', 'Hinterhof, Klingel Backstube.'),
    (kranz, 'OB-10048', 'Werkstatt Beuel', 'Werkstatt', 'Siegburger Straße 210', '53229', 'Bonn', 'Einfahrt über die Kundenzufahrt.'),
    (campus, 'OB-10047', 'Campus Nord', 'Büro', 'Parkgürtel 24', '50823', 'Köln', 'Noch kein dauerhafter Zugang.');

  select id into mueller_werk from public.customer_objects where object_number = 'OB-10041';
  select id into klinik_haus from public.customer_objects where object_number = 'OB-10042';
  select id into stadt_nord from public.customer_objects where object_number = 'OB-10043';
  select id into becker_objekt from public.customer_objects where object_number = 'OB-10044';
  select id into hafen_halle from public.customer_objects where object_number = 'OB-10045';
  select id into hoffmann_filiale from public.customer_objects where object_number = 'OB-10046';
  select id into kranz_werkstatt from public.customer_objects where object_number = 'OB-10048';

  insert into public.invoice_recipients (
    customer_id, name, email, street, postal_code, city, vat_id, is_default, reference_text
  ) values
    (mueller, 'Müller Anlagenbau GmbH', 'rechnung@mueller-anlagenbau.example', 'Industriestraße 18', '51063', 'Köln', 'DE214880101', true, 'Kostenstelle Werk 2'),
    (mueller, 'Müller Immobilien GmbH & Co. KG', 'immo@mueller-anlagenbau.example', 'Clevischer Ring 4', '51063', 'Köln', 'DE214880288', false, 'Nur Gebäudehülle'),
    (klinik, 'Klinik am Rhein gGmbH', 'kreditoren@klinik-am-rhein.example', 'Rheinufer 7', '40213', 'Düsseldorf', 'DE198220334', true, 'Bestellung über Technikleitung'),
    (becker, 'Becker Immobilien KG', 'buchhaltung@becker-immobilien.example', 'Ehrenfeldgürtel 90', '50823', 'Köln', 'DE277651009', true, null),
    (hafen, 'Hafenlogistik Duisburg GmbH', 'kreditoren@hafenlogistik-duisburg.example', 'Hafenstraße 51', '47119', 'Duisburg', 'DE144908772', true, 'Halle 4'),
    (hoffmann, 'Bäckerei Hoffmann OHG', 'info@baeckerei-hoffmann.example', 'Hauptstraße 12', '51373', 'Leverkusen', 'DE309441228', true, null),
    (kranz, 'Autohaus Kranz GmbH', 'buchhaltung@autohaus-kranz.example', 'Siegburger Straße 210', '53229', 'Bonn', 'DE166702451', true, null),
    (stadtwerke, 'Stadtwerke Bonn GmbH', 'kreditoren@stadtwerke-bonn.example', 'Theaterstraße 24', '53111', 'Bonn', 'DE122009811', true, null),
    (campus, 'RheinEnergie Campus Services GmbH', 'campus@rheinenergie-services.example', 'Parkgürtel 24', '50823', 'Köln', 'DE255019934', true, null);

  select id into mueller_recipient
  from public.invoice_recipients
  where customer_id = mueller and is_default;

  insert into public.projects (
    project_number, customer_id, object_id, title, description, status, starts_on, ends_on, budget_cents, created_by
  ) values
    ('PR-2026-014', mueller, mueller_werk, 'Heizungsmodernisierung Werk 2', 'Austausch der Verteilung und hydraulischer Abgleich der Hallenheizung.', 'active', current_date - 40, current_date + 80, 8600000, thomas),
    ('PR-2026-015', klinik, klinik_haus, 'Wartungsvertrag RLT 2026', 'Vier Wartungen der raumlufttechnischen Anlagen in Haus B.', 'active', date_trunc('year', current_date)::date, date_trunc('year', current_date)::date + 364, 2720000, thomas),
    ('PR-2026-011', stadtwerke, stadt_nord, 'Prüfung Umspannwerk Nord', 'Sicht- und Funktionsprüfung der Eigenbedarfsversorgung.', 'draft', current_date + 14, current_date + 16, 640000, thomas),
    ('PR-2026-009', becker, becker_objekt, 'Hydraulischer Abgleich Ehrenfeld', 'Abgleich von zwölf Wohneinheiten inklusive Dokumentation.', 'active', current_date - 5, current_date + 25, 2280000, thomas),
    ('PR-2026-008', hafen, hafen_halle, 'Kälteanlage Halle 4', 'Instandsetzung und Wiederinbetriebnahme der Verbundanlage.', 'on_hold', current_date - 20, current_date + 40, 5400000, thomas);

  select id into projekt_mueller from public.projects where project_number = 'PR-2026-014';
  select id into projekt_klinik from public.projects where project_number = 'PR-2026-015';
  select id into projekt_becker from public.projects where project_number = 'PR-2026-009';
  select id into projekt_hafen from public.projects where project_number = 'PR-2026-008';

  insert into public.project_assignments (project_id, technician_id, responsibility) values
    (projekt_mueller, lena, 'Anlagenmechanik'),
    (projekt_klinik, omar, 'Lüftungstechnik'),
    (projekt_becker, pia, 'Regelung'),
    (projekt_hafen, pia, 'Kältetechnik');

  insert into public.project_notes (project_id, author_id, body) values
    (projekt_mueller, thomas, 'Kunde erwartet die neue Verteilung noch in diesem Quartal. Material ist bestellt.'),
    (projekt_klinik, thomas, 'Filterwechsel nur außerhalb der Besuchszeit zwischen 9 und 12 Uhr.'),
    (projekt_hafen, sabine, 'Projekt pausiert, bis der Kunde die Sicherheitsunterweisung neu terminiert.');

  insert into public.quotations (
    quotation_number, customer_id, object_id, project_id, invoice_recipient_id, status, title,
    valid_until, notes, internal_notes, created_by
  ) values
    ('AN-2026-0160', mueller, mueller_werk, projekt_mueller, mueller_recipient, 'draft', 'Erneuerung Heizungsverteilung Werk 2', current_date + 30, 'Angebot umfasst Demontage, Rohrleitung und Inbetriebnahme.', 'Noch nicht mit der Fertigung abgestimmt.', thomas),
    ('AN-2026-0161', klinik, klinik_haus, projekt_klinik, null, 'sent', 'Wartungsvertrag RLT 2027', current_date + 14, 'Vier Wartungspauschalen inklusive Anfahrt im Stadtgebiet.', null, thomas),
    ('AN-2026-0151', becker, becker_objekt, projekt_becker, null, 'accepted', 'Hydraulischer Abgleich 12 Wohneinheiten', current_date + 7, 'Ausführung nach Freigabe der Mietertermine.', 'Kann in einen Auftrag übernommen werden.', thomas),
    ('AN-2026-0137', hafen, hafen_halle, projekt_hafen, null, 'converted', 'Instandsetzung Kälteanlage Halle 4', current_date - 12, 'Verbundanlage einschließlich Probelauf.', null, thomas);

  select id into angebot_offen from public.quotations where quotation_number = 'AN-2026-0160';
  select id into angebot_klinik from public.quotations where quotation_number = 'AN-2026-0161';
  select id into angebot_becker from public.quotations where quotation_number = 'AN-2026-0151';
  select id into angebot_hafen from public.quotations where quotation_number = 'AN-2026-0137';

  insert into public.quotation_items (
    quotation_id, position_number, kind, description, quantity, unit, unit_price_cents, vat_rate
  ) values
    (angebot_offen, 1, 'service', 'Demontage der bestehenden Verteilung', 1, 'psch', 240000, 19),
    (angebot_offen, 2, 'product', 'Rohrleitung Kupfer einschließlich Formteile', 28, 'm', 8500, 19),
    (angebot_offen, 3, 'service', 'Inbetriebnahme und Einregulierung', 6, 'Std', 9200, 19),
    (angebot_klinik, 1, 'flat_rate', 'Wartungspauschale RLT-Anlage', 4, 'Stk', 68000, 19),
    (angebot_becker, 1, 'service', 'Hydraulischer Abgleich je Wohneinheit', 12, 'Stk', 14500, 19),
    (angebot_becker, 2, 'service', 'Dokumentation und Messprotokoll', 1, 'psch', 18000, 19),
    (angebot_hafen, 1, 'service', 'Fehlersuche und Instandsetzung Verbundanlage', 16, 'Std', 9800, 19),
    (angebot_hafen, 2, 'travel', 'Anfahrt Duisburg', 1, 'psch', 8600, 19);

  insert into public.orders (
    order_number, quotation_id, customer_id, object_id, project_id, status, title, order_date, requested_on, notes, created_by
  ) values (
    'AU-2026-0088', angebot_hafen, hafen, hafen_halle, projekt_hafen, 'in_progress',
    'Instandsetzung Kälteanlage Halle 4', current_date - 10, current_date + 1,
    'Aus Angebot AN-2026-0137 übernommen.', thomas
  ) returning id into auftrag_hafen;

  update public.quotations
  set converted_order_id = auftrag_hafen
  where id = angebot_hafen;

  insert into public.order_positions (
    order_id, source_quotation_item_id, position_number, kind, description, quantity, unit, unit_price_cents, vat_rate
  )
  select auftrag_hafen, id, position_number, kind, description, quantity, unit, unit_price_cents, vat_rate
  from public.quotation_items
  where quotation_id = angebot_hafen;

  insert into public.orders (
    order_number, customer_id, object_id, project_id, invoice_recipient_id, status, title, order_date, notes, created_by
  ) values
    ('AU-2026-0091', mueller, mueller_werk, projekt_mueller, mueller_recipient, 'open', 'Störungsbeseitigung Brenner Werk 2', current_date, 'Brenner geht nach der Vorspülung auf Störung.', thomas),
    ('AU-2026-0094', klinik, klinik_haus, projekt_klinik, null, 'in_progress', 'Quartalswartung RLT Haus B', current_date - 1, 'Filter und Keilriemen prüfen.', thomas),
    ('AU-2026-0070', mueller, mueller_werk, projekt_mueller, mueller_recipient, 'invoiced', 'Reparatur Ausdehnungsgefäß', current_date - 28, 'Bereits ausgeführt, Rechnung liegt in der Prüfung.', thomas);

  select id into auftrag_mueller from public.orders where order_number = 'AU-2026-0091';
  select id into auftrag_klinik from public.orders where order_number = 'AU-2026-0094';
  select id into auftrag_alt from public.orders where order_number = 'AU-2026-0070';

  insert into public.order_positions (
    order_id, position_number, kind, description, quantity, unit, unit_price_cents, vat_rate
  ) values
    (auftrag_mueller, 1, 'service', 'Störungssuche und Brennerinstandsetzung', 2, 'Std', 8600, 19),
    (auftrag_mueller, 2, 'travel', 'Anfahrt Köln', 1, 'psch', 4500, 19),
    (auftrag_klinik, 1, 'flat_rate', 'Quartalswartung RLT', 1, 'psch', 68000, 19),
    (auftrag_klinik, 2, 'product', 'Ersatzfilter Satz', 1, 'Stk', 18600, 19),
    (auftrag_alt, 1, 'product', 'Membran-Ausdehnungsgefäß 80 Liter', 1, 'Stk', 24800, 19),
    (auftrag_alt, 2, 'service', 'Austausch und Druckprobe', 2.5, 'Std', 8600, 19);

  insert into public.tours (tour_number, tour_date, name, region, status, dispatcher_id, notes) values
    ('TR-2026-2401', current_date, 'Köln Nord', 'Köln', 'in_progress', nadine, 'Lena startet im Heizhaus und fährt dann nach Ehrenfeld.'),
    ('TR-2026-2402', current_date, 'Rheinschiene', 'Düsseldorf', 'in_progress', nadine, 'Klinik vor dem Autohaus, damit die Hygienezeiten eingehalten werden.'),
    ('TR-2026-2403', current_date + 1, 'Linkes Rheinufer', 'Duisburg', 'planned', nadine, 'Pia übernimmt Bonn und anschließend Duisburg.');

  select id into tour_lena from public.tours where tour_number = 'TR-2026-2401';
  select id into tour_omar from public.tours where tour_number = 'TR-2026-2402';
  select id into tour_pia from public.tours where tour_number = 'TR-2026-2403';

  insert into public.tour_assignments (tour_id, technician_id, vehicle_label, sort_order) values
    (tour_lena, lena, 'K-RT 2401', 1),
    (tour_omar, omar, 'D-RT 1804', 1),
    (tour_pia, pia, 'K-RT 3112', 1);

  insert into public.technician_unavailability (technician_id, starts_at, ends_at, reason, created_by) values
    (pia, ((current_date + 3) + time '08:00') at time zone 'Europe/Berlin', ((current_date + 3) + time '16:00') at time zone 'Europe/Berlin', 'Schulung Kältemittel', nadine),
    (omar, ((current_date + 10) + time '00:00') at time zone 'Europe/Berlin', ((current_date + 12) + time '23:59') at time zone 'Europe/Berlin', 'Urlaub', nadine);

  insert into public.jobs (
    job_number, customer_id, object_id, project_id, order_id, tour_id, technician_id, title, description,
    status, priority, scheduled_start, scheduled_end, started_at, completed_at, work_notes, created_by
  ) values
    (
      'EB-2026-0311', mueller, mueller_werk, projekt_mueller, auftrag_mueller, tour_lena, lena,
      'Brennerstörung Werk 2', 'Feuerungsautomat verriegelt nach der Vorspülung.',
      'in_progress', 1,
      (current_date + time '08:30') at time zone 'Europe/Berlin',
      (current_date + time '10:00') at time zone 'Europe/Berlin',
      (current_date + time '08:36') at time zone 'Europe/Berlin',
      null, 'Anlage ist gesichert. Fehlerspeicher wird ausgelesen.', nadine
    ),
    (
      'EB-2026-0312', becker, becker_objekt, projekt_becker, null, tour_lena, lena,
      'Heizkörper entlüften Haus 2', 'Drei Wohnungen melden ungleichmäßige Wärme.',
      'scheduled', 3,
      (current_date + time '11:00') at time zone 'Europe/Berlin',
      (current_date + time '12:30') at time zone 'Europe/Berlin',
      null, null, null, nadine
    ),
    (
      'EB-2026-0313', hoffmann, hoffmann_filiale, null, null, tour_lena, lena,
      'Brennerstörung Backstube', 'Ofen fällt während der Produktion aus.',
      'scheduled', 2,
      (current_date + time '14:30') at time zone 'Europe/Berlin',
      (current_date + time '16:00') at time zone 'Europe/Berlin',
      null, null, null, nadine
    ),
    (
      'EB-2026-0314', klinik, klinik_haus, projekt_klinik, auftrag_klinik, tour_omar, omar,
      'Quartalswartung RLT Haus B', 'Filter, Keilriemen und Kondensatwanne prüfen.',
      'in_progress', 2,
      (current_date + time '09:00') at time zone 'Europe/Berlin',
      (current_date + time '12:00') at time zone 'Europe/Berlin',
      (current_date + time '09:05') at time zone 'Europe/Berlin',
      null, null, nadine
    ),
    (
      'EB-2026-0315', kranz, kranz_werkstatt, null, null, tour_omar, omar,
      'Ladeinfrastruktur prüfen', 'Eine Wallbox fällt nach 20 Minuten aus.',
      'scheduled', 3,
      (current_date + time '13:30') at time zone 'Europe/Berlin',
      (current_date + time '15:30') at time zone 'Europe/Berlin',
      null, null, null, nadine
    ),
    (
      'EB-2026-0308', mueller, mueller_werk, projekt_mueller, auftrag_alt, null, lena,
      'Austausch Ausdehnungsgefäß', 'Gefäß war ohne Vordruck.',
      'completed', 3,
      ((current_date - 1) + time '13:00') at time zone 'Europe/Berlin',
      ((current_date - 1) + time '15:00') at time zone 'Europe/Berlin',
      ((current_date - 1) + time '13:08') at time zone 'Europe/Berlin',
      ((current_date - 1) + time '14:46') at time zone 'Europe/Berlin',
      'Neues Gefäß auf 1,5 bar vorgefüllt. Anlage entlüftet.', nadine
    ),
    (
      'EB-2026-0316', stadtwerke, stadt_nord, null, null, tour_pia, pia,
      'Sichtprüfung Eigenbedarf', 'Kontrolle der Eigenbedarfsverteilung vor der geplanten Wartung.',
      'scheduled', 3,
      ((current_date + 1) + time '08:00') at time zone 'Europe/Berlin',
      ((current_date + 1) + time '11:00') at time zone 'Europe/Berlin',
      null, null, null, nadine
    ),
    (
      'EB-2026-0317', hafen, hafen_halle, projekt_hafen, auftrag_hafen, tour_pia, pia,
      'Kälteanlage Halle 4 aufnehmen', 'Leckageverdacht am Verbundsatz dokumentieren.',
      'scheduled', 2,
      ((current_date + 1) + time '12:30') at time zone 'Europe/Berlin',
      ((current_date + 1) + time '15:30') at time zone 'Europe/Berlin',
      null, null, null, nadine
    ),
    (
      'EB-2026-0318', mueller, mueller_werk, projekt_mueller, null, null, null,
      'Nachkontrolle Heizkreis', 'Offener Termin, noch keinem Techniker zugeordnet.',
      'scheduled', 4,
      ((current_date + 3) + time '10:00') at time zone 'Europe/Berlin',
      ((current_date + 3) + time '11:30') at time zone 'Europe/Berlin',
      null, null, null, nadine
    );

  select id into job_klinik from public.jobs where job_number = 'EB-2026-0314';

  insert into public.additional_work (
    job_id, description, quantity, unit, unit_price_cents, vat_rate, billable, created_by
  ) values (
    job_klinik, 'Zusätzlicher Filterwechsel Außenluft', 2, 'Stk', 4200, 19, true, omar_user
  );

  insert into public.invoices (
    invoice_number, customer_id, invoice_recipient_id, order_id, project_id, status,
    issue_date, due_date, dunning_level, payment_clarification, payment_note, notes, created_by
  ) values
    ('RE-2026-0208', mueller, mueller_recipient, auftrag_alt, projekt_mueller, 'review', current_date, current_date + 14, 0, false, null, 'Wartet auf fachliche Freigabe durch Sabine Krämer.', thomas),
    ('RE-2026-0214', klinik, null, auftrag_klinik, projekt_klinik, 'ready', current_date, current_date + 30, 0, false, null, 'Freigegeben, Versand folgt nach Abschluss der Wartung.', thomas),
    ('RE-2026-0188', becker, null, null, projekt_becker, 'overdue', current_date - 30, current_date - 16, 1, false, null, 'Erste Erinnerung ist dokumentiert.', thomas),
    ('RE-2026-0191', hafen, null, auftrag_hafen, projekt_hafen, 'sent', current_date - 12, current_date - 5, 0, true, 'Kunde widerspricht der Anfahrtspauschale.', 'Nicht mahnen, solange die Klärung offen ist.', thomas);

  insert into public.invoice_lines (
    invoice_id, position_number, kind, description, quantity, unit, unit_price_cents, vat_rate
  )
  select i.id, p.position_number, p.kind, p.description, p.quantity, p.unit, p.unit_price_cents, p.vat_rate
  from public.invoices i
  join public.order_positions p on p.order_id = i.order_id
  where i.invoice_number in ('RE-2026-0208', 'RE-2026-0214', 'RE-2026-0191');

  insert into public.invoice_lines (
    invoice_id, position_number, kind, description, quantity, unit, unit_price_cents, vat_rate
  )
  select id, 1, 'service', 'Heizkörperentlüftung Wohnanlage', 6, 'Stk', 4800, 19
  from public.invoices
  where invoice_number = 'RE-2026-0188';
end $$;
