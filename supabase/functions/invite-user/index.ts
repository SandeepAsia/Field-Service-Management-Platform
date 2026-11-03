import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { corsHeaders, json } from '../_shared/cors.ts'

const roles = ['admin', 'office', 'dispatcher', 'technician'] as const
type Role = (typeof roles)[number]

function isRole(value: unknown): value is Role {
  return typeof value === 'string' && (roles as readonly string[]).includes(value)
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (request.method !== 'POST') return json({ error: 'method not allowed' }, 405)

  const authorization = request.headers.get('Authorization')
  if (!authorization) return json({ error: 'missing authorization' }, 401)

  const body = await request.json().catch(() => null) as {
    email?: unknown
    fullName?: unknown
    role?: unknown
  } | null
  if (typeof body?.email !== 'string' || !body.email.includes('@')) {
    return json({ error: 'email is required' }, 400)
  }
  if (typeof body.fullName !== 'string' || body.fullName.trim().length < 2) {
    return json({ error: 'fullName is required' }, 400)
  }
  if (!isRole(body.role)) return json({ error: 'role is invalid' }, 400)

  const url = Deno.env.get('SUPABASE_URL')
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
  if (!url || !anonKey || !serviceKey) return json({ error: 'function is not configured' }, 500)

  const caller = createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const { data: userData, error: userError } = await caller.auth.getUser()
  if (userError || !userData.user) return json({ error: 'missing authorization' }, 401)

  const { data: roleRow, error: roleError } = await caller
    .from('user_roles')
    .select('role')
    .eq('user_id', userData.user.id)
    .maybeSingle()
  if (roleError) return json({ error: roleError.message }, 403)
  if (roleRow?.role !== 'admin') return json({ error: 'not authorized' }, 403)

  const admin = createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const invited = await admin.auth.admin.inviteUserByEmail(body.email.trim(), {
    data: { full_name: body.fullName.trim() },
  })
  if (invited.error || !invited.data.user) {
    return json({ error: invited.error?.message ?? 'invite failed' }, 400)
  }

  const assignment = await admin.from('user_roles').insert({
    user_id: invited.data.user.id,
    role: body.role,
  })
  if (assignment.error) return json({ error: assignment.error.message }, 400)

  return json({ userId: invited.data.user.id })
})
