import { isAppRole, type AppRole } from '@/domain/permissions'
import { requireClient } from '@/lib/supabase/client'
import { toAppError } from '@/lib/supabase/errors'

export type AccessProfile = {
  id: string
  email: string
  fullName: string
  phone: string | null
  isActive: boolean
  role: AppRole | null
  technicianId: string | null
}

export async function signIn(email: string, password: string): Promise<void> {
  const { error } = await requireClient().auth.signInWithPassword({ email, password })
  if (error) throw toAppError(error)
}

export async function signOut(): Promise<void> {
  const { error } = await requireClient().auth.signOut()
  if (error) throw toAppError(error)
}

export async function fetchAccess(userId: string): Promise<AccessProfile | null> {
  const client = requireClient()
  const [profileResult, roleResult, technicianResult] = await Promise.all([
    client.from('user_profiles').select('id, email, full_name, phone, is_active').eq('id', userId).maybeSingle(),
    client.from('user_roles').select('role').eq('user_id', userId).maybeSingle(),
    client.from('technicians').select('id').eq('user_id', userId).maybeSingle(),
  ])

  if (profileResult.error) throw toAppError(profileResult.error)
  if (roleResult.error) throw toAppError(roleResult.error)
  if (technicianResult.error) throw toAppError(technicianResult.error)
  if (!profileResult.data) return null

  const role = roleResult.data && isAppRole(roleResult.data.role) ? roleResult.data.role : null

  return {
    id: profileResult.data.id,
    email: profileResult.data.email,
    fullName: profileResult.data.full_name,
    phone: profileResult.data.phone,
    isActive: profileResult.data.is_active,
    role,
    technicianId: technicianResult.data?.id ?? null,
  }
}
