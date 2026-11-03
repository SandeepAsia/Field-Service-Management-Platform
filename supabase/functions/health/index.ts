import { corsHeaders, json } from '../_shared/cors.ts'

Deno.serve((request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (request.method !== 'GET') return json({ error: 'method not allowed' }, 405)
  return json({ service: 'fieldops', status: 'ok' })
})
