import type { ReactNode } from 'react'
import { Navigate, Route, Routes } from 'react-router'
import { AppShell } from '@/components/layout/app-shell'
import { Skeleton } from '@/components/ui/skeleton'
import { can, type Capability } from '@/domain/permissions'
import { AuditPage } from '@/features/admin/audit-page'
import { UsersPage } from '@/features/admin/users-page'
import { useAuth } from '@/features/auth/auth-context'
import { LoginPage } from '@/features/auth/login-page'
import { DashboardPage } from '@/features/dashboard/dashboard-page'
import { ModuleScreen } from '@/features/modules/module-page'
import { useI18n } from '@/lib/i18n'
import { Button } from '@/components/ui/button'

function RequireSession() {
  const { session, profile, loading, error, signOut } = useAuth()
  const { t } = useI18n()
  if (loading) {
    return (
      <div className="grid min-h-screen place-items-center">
        <Skeleton className="h-24 w-64" />
      </div>
    )
  }
  if (!session) return <Navigate to="/login" replace />
  if (error) {
    return (
      <div className="grid min-h-screen place-items-center px-6">
        <div className="max-w-md space-y-3">
          <h1 className="text-xl font-semibold">{t('login.incompleteTitle')}</h1>
          <p className="text-sm text-muted-foreground">{error}</p>
          <Button variant="outline" onClick={() => void signOut()}>
            {t('shell.signOut')}
          </Button>
        </div>
      </div>
    )
  }
  if (!profile?.role || !profile.isActive) {
    return (
      <div className="grid min-h-screen place-items-center px-6">
        <div className="max-w-md space-y-3">
          <h1 className="text-xl font-semibold">{t('login.noAccessTitle')}</h1>
          <p className="text-sm text-muted-foreground">{t('login.noAccessBody')}</p>
          <Button variant="outline" onClick={() => void signOut()}>
            {t('shell.signOut')}
          </Button>
        </div>
      </div>
    )
  }
  return <AppShell />
}

function RequireCapability({ capability, children }: { capability: Capability; children: ReactNode }) {
  const { profile } = useAuth()
  if (!profile?.role || !can(profile.role, capability)) return <Navigate to="/" replace />
  return children
}

export function AppRouter() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route element={<RequireSession />}>
        <Route index element={<DashboardPage />} />
        <Route
          path="customers"
          element={
            <RequireCapability capability="customers.read">
              <ModuleScreen id="customers" />
            </RequireCapability>
          }
        />
        <Route
          path="projects"
          element={
            <RequireCapability capability="projects.read">
              <ModuleScreen id="projects" />
            </RequireCapability>
          }
        />
        <Route
          path="quotations"
          element={
            <RequireCapability capability="quotations.read">
              <ModuleScreen id="quotations" />
            </RequireCapability>
          }
        />
        <Route
          path="orders"
          element={
            <RequireCapability capability="orders.read">
              <ModuleScreen id="orders" />
            </RequireCapability>
          }
        />
        <Route
          path="dispatch"
          element={
            <RequireCapability capability="dispatch.read">
              <ModuleScreen id="dispatch" />
            </RequireCapability>
          }
        />
        <Route
          path="jobs"
          element={
            <RequireCapability capability="jobs.readAssigned">
              <ModuleScreen id="jobs" />
            </RequireCapability>
          }
        />
        <Route
          path="billing"
          element={
            <RequireCapability capability="billing.read">
              <ModuleScreen id="billing" />
            </RequireCapability>
          }
        />
        <Route
          path="admin/users"
          element={
            <RequireCapability capability="users.manage">
              <UsersPage />
            </RequireCapability>
          }
        />
        <Route
          path="admin/audit"
          element={
            <RequireCapability capability="audit.read">
              <AuditPage />
            </RequireCapability>
          }
        />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
