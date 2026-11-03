import { createClient, type SupabaseClient } from '@supabase/supabase-js'
import { supabaseEnv } from '@/lib/env'
import type { Database } from '@/lib/supabase/database.types'

export type FieldOpsClient = SupabaseClient<Database>

export const supabase: FieldOpsClient | null = supabaseEnv.isConfigured
  ? createClient<Database>(supabaseEnv.url, supabaseEnv.anonKey, {
      auth: {
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUrl: false,
      },
    })
  : null

export function requireClient(): FieldOpsClient {
  if (!supabase) {
    throw new Error('Supabase ist nicht konfiguriert. Tragen Sie die Werte aus .env.example in .env.local ein.')
  }
  return supabase
}
