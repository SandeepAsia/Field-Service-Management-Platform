# FieldOps

FieldOps is the field-service and back-office platform for the fictional company Rheinland Technikdienst GmbH in Cologne. It covers customers, projects, quotations, orders, dispatch, technician work and billing for a team of about 30 people.

Phase 1 is in place: authentication, the full Postgres schema, row level security, audit logging, a role-scoped dashboard, and administration of user roles. Later workspaces are routed and backed by the same database. The plan is in [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md). The data model and security model are in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Stack

- React, TypeScript and Vite
- Tailwind CSS and shadcn-style components
- Supabase Auth, Postgres, Row Level Security, Storage and Edge Functions
- TanStack Query
- React Hook Form and Zod
- Vitest for business rules, pgTAP for database policies

## Local setup

```bash
npm install
cp .env.example .env.local
npx supabase start
npx supabase db reset
```

Copy the local API URL and anon key from `supabase start` into `.env.local`. Use the anon key in the browser. The service role key stays on the Edge Function host and must not be added to `VITE_` variables.

```bash
npm run dev
```

The app runs at <http://127.0.0.1:5173>.

## Demo accounts

Every local account uses the password `FieldOps#Demo1`.

| Person | Email | Role |
| --- | --- | --- |
| Sabine Krämer | admin@fieldops.demo | Administration |
| Thomas Weber | office@fieldops.demo | Innendienst |
| Nadine Schulz | dispatcher@fieldops.demo | Disposition |
| Lena Vogel | lena.vogel@fieldops.demo | Techniker |
| Omar Hassan | omar.hassan@fieldops.demo | Techniker |
| Pia Berg | pia.berg@fieldops.demo | Techniker |

Sign in as Lena and as Thomas to see how the same dashboard changes. Lena can start and complete her own jobs. She cannot read invoices. Thomas can read the audit log and the invoice review count.

## Scripts

```bash
npm run dev
npm test
npm run build
npx supabase db reset
npx supabase test db
npx supabase functions serve
```

`npm test` covers VAT rounding, quotation conversion, job transitions, dunning and the role matrix. `supabase test db` checks that a technician cannot read invoices or another person's jobs, and that office staff can convert the accepted quotation AN-2026-0151. The test rolls back.

## Database

Migrations live in `supabase/migrations` and are applied in filename order:

1. `20261103140000_schema.sql` creates tables, keys, checks and indexes.
2. `20261103140100_business_rules.sql` adds totals, status rules, audit and privileged functions.
3. `20261103140200_rls.sql` enables and forces row level security.
4. `20261103140300_storage.sql` creates the private `job-photos` bucket.

Do not edit a migration after it has been shared. Add a new file. Seed data in `supabase/seed.sql` is for local resets only.

Money is stored in euro cents. The database recalculates line and document totals. A client-supplied total is ignored.

## Security notes

- Frontend navigation is not the authorization boundary.
- Technicians only receive rows tied to their assigned jobs, and they cannot change assignment, schedule or financial fields.
- Quotation, order and invoice totals, numbers and conversion state are protected by triggers.
- `audit_logs` has no client insert policy. A security-definer trigger writes it.
- `invite-user` reads the caller's own role before it uses the service role to send an invite.

## What is next

Phase 2 builds the customer, project, quotation and order workspaces on the tables that are already migrated. Phase 3 adds the weekly dispatch board and the mobile technician workspace, including photo upload. Phase 4 adds invoice review, dunning proposals and payment clarification. Phase 5 is the security pass, generated database types and deployment.
