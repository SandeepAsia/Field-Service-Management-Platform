import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import type { Session } from '@supabase/supabase-js'
import { useQueryClient } from '@tanstack/react-query'
import { fetchAccess, signIn as signInRequest, signOut as signOutRequest, type AccessProfile } from '@/features/auth/api'
import { supabase } from '@/lib/supabase/client'
import { getErrorMessage } from '@/lib/supabase/errors'

type AuthContextValue = {
  session: Session | null
  profile: AccessProfile | null
  loading: boolean
  error: string | null
  signIn: (email: string, password: string) => Promise<void>
  signOut: () => Promise<void>
  refresh: () => Promise<void>
}

const AuthContext = createContext<AuthContextValue | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient()
  const [session, setSession] = useState<Session | null>(null)
  const [profile, setProfile] = useState<AccessProfile | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  async function loadProfile(userId: string) {
    const access = await fetchAccess(userId)
    setProfile(access)
  }

  async function refresh() {
    if (!session) return
    await loadProfile(session.user.id)
  }

  useEffect(() => {
    if (!supabase) {
      setLoading(false)
      return
    }

    let active = true
    supabase.auth.getSession().then(({ data }) => {
      if (!active) return
      setSession(data.session)
      if (!data.session) {
        setProfile(null)
        setLoading(false)
        return
      }
      loadProfile(data.session.user.id)
        .catch((caught: unknown) => setError(getErrorMessage(caught)))
        .finally(() => {
          if (active) setLoading(false)
        })
    })

    const { data } = supabase.auth.onAuthStateChange((_event, nextSession) => {
      setSession(nextSession)
      if (!nextSession) {
        setProfile(null)
        setLoading(false)
        return
      }
      setLoading(true)
      loadProfile(nextSession.user.id)
        .catch((caught: unknown) => setError(getErrorMessage(caught)))
        .finally(() => setLoading(false))
    })

    return () => {
      active = false
      data.subscription.unsubscribe()
    }
  }, [])

  const value = useMemo<AuthContextValue>(
    () => ({
      session,
      profile,
      loading,
      error,
      signIn: async (email, password) => {
        setError(null)
        await signInRequest(email, password)
      },
      signOut: async () => {
        await signOutRequest()
        queryClient.clear()
        setProfile(null)
      },
      refresh,
    }),
    [error, loading, profile, queryClient, session],
  )

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth(): AuthContextValue {
  const value = useContext(AuthContext)
  if (!value) throw new Error('useAuth muss innerhalb von AuthProvider verwendet werden.')
  return value
}
