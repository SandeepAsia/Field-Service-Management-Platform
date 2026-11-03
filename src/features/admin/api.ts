import { isAppRole, type AppRole } from '@/domain/permissions'
import { requireClient } from '@/lib/supabase/client'
import { t } from '@/lib/i18n'
import { AppError, toAppError } from '@/lib/supabase/errors'

export type DirectoryUser = {
  id: string
  email: string
  fullName: string
  phone: string | null
  isActive: boolean
  role: AppRole | null
}

export type AuditEntry = {
  id: string
  action: 'insert' | 'update' | 'delete'
  entityType: string
  entityId: string
  createdAt: string
  actorName: string | null
}

export async function fetchDirectory(): Promise<DirectoryUser[]> {
  const client = requireClient()
  const [profiles, roles] = await Promise.all([
    client.from('user_profiles').select('id, email, full_name, phone, is_active').order('full_name'),
    client.from('user_roles').select('user_id, role'),
  ])
  if (profiles.error) throw toAppError(profiles.error)
  if (roles.error) throw toAppError(roles.error)

  const roleByUser = new Map(roles.data.map((row) => [row.user_id, row.role]))
  return profiles.data.map((profile) => {
    const role = roleByUser.get(profile.id)
    return {
      id: profile.id,
      email: profile.email,
      fullName: profile.full_name,
      phone: profile.phone,
      isActive: profile.is_active,
      role: role && isAppRole(role) ? role : null,
    }
  })
}

export async function changeRole(userId: string, role: AppRole): Promise<void> {
  const { error } = await requireClient().rpc('set_user_role', { target_user: userId, new_role: role })
  if (error) throw toAppError(error)
}

export async function fetchAudit(): Promise<AuditEntry[]> {
  const client = requireClient()
  const [logs, profiles] = await Promise.all([
    client
      .from('audit_logs')
      .select('id, actor_id, action, entity_type, entity_id, created_at')
      .order('created_at', { ascending: false })
      .limit(200),
    client.from('user_profiles').select('id, full_name'),
  ])
  if (logs.error) throw toAppError(logs.error)
  if (profiles.error) throw toAppError(profiles.error)

  const names = new Map(profiles.data.map((profile) => [profile.id, profile.full_name]))
  return logs.data.map((entry) => ({
    id: entry.id,
    action: entry.action,
    entityType: entry.entity_type,
    entityId: entry.entity_id,
    createdAt: entry.created_at,
    actorName: entry.actor_id ? (names.get(entry.actor_id) ?? '') : null,
  }))
}

export function assertRole(value: string): AppRole {
  if (!isAppRole(value)) throw new AppError(t('errors.unknownRole'), undefined, 'errors.unknownRole')
  return value
}
