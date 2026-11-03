import { useState } from 'react'
import { Outlet } from 'react-router'
import { Sidebar } from '@/components/layout/sidebar'
import { Topbar } from '@/components/layout/topbar'
import { useAuth } from '@/features/auth/auth-context'
import { useI18n } from '@/lib/i18n'

export function AppShell() {
  const { profile, signOut } = useAuth()
  const { t } = useI18n()
  const [open, setOpen] = useState(false)

  if (!profile?.role) return null
  const role = profile.role

  return (
    <div className="min-h-screen lg:grid lg:grid-cols-[260px_1fr]">
      <div className="hidden lg:block">
        <Sidebar role={role} className="sticky top-0 h-screen" />
      </div>
      {open ? (
        <div className="fixed inset-0 z-40 lg:hidden">
          <button className="absolute inset-0 bg-[#172033]/40" aria-label={t('shell.closeNav')} onClick={() => setOpen(false)} />
          <Sidebar role={role} onNavigate={() => setOpen(false)} className="relative z-10 h-full w-[260px]" />
        </div>
      ) : null}
      <div className="min-w-0">
        <Topbar name={profile.fullName} role={role} onMenu={() => setOpen(true)} onSignOut={() => void signOut()} />
        <main className="px-4 py-6 md:px-6 md:py-8">
          <Outlet />
        </main>
      </div>
    </div>
  )
}
