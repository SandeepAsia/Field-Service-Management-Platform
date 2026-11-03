export const appRoles = ['admin', 'office', 'dispatcher', 'technician'] as const

export type AppRole = (typeof appRoles)[number]

export const capabilities = [
  'dashboard.view',
  'customers.read',
  'customers.write',
  'projects.read',
  'projects.write',
  'quotations.read',
  'quotations.write',
  'orders.read',
  'orders.write',
  'dispatch.read',
  'dispatch.write',
  'jobs.readAssigned',
  'jobs.execute',
  'billing.read',
  'billing.write',
  'users.manage',
  'audit.read',
] as const

export type Capability = (typeof capabilities)[number]

/**
 * UI capability matrix. Row visibility and writes are enforced again by
 * Supabase RLS in supabase/migrations/20261103140200_rls.sql.
 * Technician read access is limited there to assigned jobs and the customer,
 * object, and project rows those jobs require.
 */
const grants: Record<AppRole, readonly Capability[]> = {
  admin: capabilities,
  office: [
    'dashboard.view',
    'customers.read',
    'customers.write',
    'projects.read',
    'projects.write',
    'quotations.read',
    'quotations.write',
    'orders.read',
    'orders.write',
    'dispatch.read',
    'billing.read',
    'billing.write',
    'audit.read',
  ],
  dispatcher: [
    'dashboard.view',
    'customers.read',
    'projects.read',
    'orders.read',
    'dispatch.read',
    'dispatch.write',
  ],
  technician: ['dashboard.view', 'jobs.readAssigned', 'jobs.execute'],
}

const grantIndex: Record<AppRole, ReadonlySet<Capability>> = {
  admin: new Set(grants.admin),
  office: new Set(grants.office),
  dispatcher: new Set(grants.dispatcher),
  technician: new Set(grants.technician),
}

export function isAppRole(value: string): value is AppRole {
  return (appRoles as readonly string[]).includes(value)
}

export function can(role: AppRole | null, capability: Capability): boolean {
  if (!role) return false
  return grantIndex[role].has(capability)
}

export const roleLabels: Record<AppRole, string> = {
  admin: 'Administration',
  office: 'Innendienst',
  dispatcher: 'Disposition',
  technician: 'Techniker',
}
