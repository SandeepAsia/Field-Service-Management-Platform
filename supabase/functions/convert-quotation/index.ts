import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { corsHeaders, isUuid, json } from '../_shared/cors.ts'

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (request.method !== 'POST') return json({ error: 'method not allowed' }, 405)

  const authorization = request.headers.get('Authorization')
  if (!authorization) return json({ error: 'missing authorization' }, 401)

  const body = await request.json().catch(() => null) as { quotationId?: unknown } | null
  const quotationId = body?.quotationId
  if (!isUuid(quotationId)) return json({ error: 'quotationId must be a uuid' }, 400)

  const url = Deno.env.get('SUPABASE_URL')
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY')
  if (!url || !anonKey) return json({ error: 'function is not configured' }, 500)

  const supabase = createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  })

  const { data, error } = await supabase.rpc('convert_quotation_to_order', {
    target_quotation: quotationId,
  })

  if (error) return json({ error: error.message }, error.code === '42501' ? 403 : 400)
  return json({ orderId: data })
})
