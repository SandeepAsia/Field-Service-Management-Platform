import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { toast } from 'sonner'
import { DataTable, type DataColumn } from '@/components/data/data-table'
import { QueryError } from '@/components/feedback/query-state'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog'
import { appRoles, type AppRole } from '@/domain/permissions'
import { changeRole, fetchDirectory, type DirectoryUser } from '@/features/admin/api'
import { useAuth } from '@/features/auth/auth-context'
import { roleMessageKey, useI18n } from '@/lib/i18n'
import { getErrorMessage } from '@/lib/supabase/errors'

export function UsersPage() {
  const { profile } = useAuth()
  const { t } = useI18n()
  const queryClient = useQueryClient()
  const query = useQuery({ queryKey: ['admin', 'users'], queryFn: fetchDirectory })
  const [pending, setPending] = useState<{ user: DirectoryUser; role: AppRole } | null>(null)
  const mutation = useMutation({
    mutationFn: ({ userId, role }: { userId: string; role: AppRole }) => changeRole(userId, role),
    onSuccess: async () => {
      toast.success(t('users.saved'))
      setPending(null)
      await queryClient.invalidateQueries({ queryKey: ['admin', 'users'] })
    },
    onError: (error) => toast.error(getErrorMessage(error)),
  })

  const columns: DataColumn<DirectoryUser>[] = [
    {
      id: 'name',
      header: t('users.name'),
      searchValue: (row) => row.fullName,
      cell: (row) => <span className="font-medium">{row.fullName}</span>,
    },
    {
      id: 'email',
      header: t('users.email'),
      searchValue: (row) => row.email,
      cell: (row) => row.email,
    },
    {
      id: 'phone',
      header: t('users.phone'),
      searchValue: (row) => row.phone ?? '',
      cell: (row) => row.phone ?? '—',
    },
    {
      id: 'role',
      header: t('users.role'),
      searchValue: (row) => (row.role ? t(roleMessageKey[row.role]) : ''),
      cell: (row) => (
        <label className="flex items-center gap-2">
          <span className="sr-only">{t('users.roleFor', { name: row.fullName })}</span>
          <select
            className="h-9 rounded-md border bg-card px-2 text-sm"
            value={row.role ?? ''}
            disabled={row.id === profile?.id && row.role === 'admin'}
            onChange={(event) => {
              const next = event.target.value
              if (!row.role || !isRole(next) || next === row.role) return
              setPending({ user: row, role: next })
            }}
          >
            {appRoles.map((role) => (
              <option key={role} value={role}>
                {t(roleMessageKey[role])}
              </option>
            ))}
          </select>
          {!row.isActive ? <Badge tone="red">{t('users.inactive')}</Badge> : null}
        </label>
      ),
    },
  ]

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-semibold tracking-tight">{t('users.title')}</h1>
        <p className="mt-1 max-w-2xl text-sm text-muted-foreground">{t('users.intro')}</p>
      </div>
      {query.error ? <QueryError error={query.error} onRetry={() => void query.refetch()} /> : null}
      <DataTable
        rows={query.data ?? []}
        columns={columns}
        getRowId={(row) => row.id}
        isLoading={query.isLoading}
        searchPlaceholder={t('users.search')}
        emptyTitle={t('users.emptyTitle')}
        emptyDescription={t('users.emptyBody')}
      />
      <Dialog open={pending !== null} onOpenChange={(open) => !open && setPending(null)}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>{t('users.changeTitle')}</DialogTitle>
            <DialogDescription>
              {pending
                ? t('users.changeBody', { name: pending.user.fullName, role: t(roleMessageKey[pending.role]) })
                : null}
            </DialogDescription>
          </DialogHeader>
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setPending(null)}>
              {t('users.cancel')}
            </Button>
            <Button
              variant="copper"
              disabled={!pending || mutation.isPending}
              onClick={() => {
                if (!pending) return
                mutation.mutate({ userId: pending.user.id, role: pending.role })
              }}
            >
              {t('users.save')}
            </Button>
          </div>
        </DialogContent>
      </Dialog>
    </div>
  )
}

function isRole(value: string): value is AppRole {
  return (appRoles as readonly string[]).includes(value)
}
