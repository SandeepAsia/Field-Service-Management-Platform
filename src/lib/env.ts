const url = import.meta.env.VITE_SUPABASE_URL?.trim() ?? ''
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY?.trim() ?? ''

export const supabaseEnv = {
  url,
  anonKey,
  isConfigured: url.length > 0 && anonKey.length > 0,
}
