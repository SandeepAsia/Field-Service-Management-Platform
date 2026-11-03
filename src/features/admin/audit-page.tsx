import { useQuery } from '@tanstack/react-query'
import { DataTable, type DataColumn } from '@/components/data/data-table'
import { QueryError } from '@/components/feedback/query-state'
import { Badge, type BadgeTone } from '@/components/ui/badge'
import { fetchAudit, type AuditEntry } from '@/features/admin/api'
import { formatDateTime } from '@/lib/format/date'
import { useI18n } from '@/lib/i18n'
import type { MessageKey } from '@/lib/i18n/messages'

const actionTone: Record<AuditEntry['action'], BadgeTone> = {
  insert: 'green',
  update: 'blue',
  delete: 'red',
}

const actionKey: Record<AuditEntry['action'], MessageKey> = {
  insert: 'audit.insert',
  update: 'audit.update',
  delete: 'audit.delete',
}

const entityKey: Record<string, MessageKey> = {
  customers: 'entity.customers',
  customer_contacts: 'entity.customer_contacts',
  customer_objects: 'entity.customer_objects',
  invoice_recipients: 'entity.invoice_recipients',
  projects: 'entity.projects',
  quotations: 'entity.quotations',
  quotation_items: 'entity.quotation_items',
  orders: 'entity.orders',
  order_positions: 'entity.order_positions',
  jobs: 'entity.jobs',
  invoices: 'entity.invoices',
  invoice_lines: 'entity.invoice_lines',
  user_roles: 'entity.user_roles',
  additional_work: 'entity.additional_work',
}

export function AuditPage() {
  const { t } = useI18n()
  const query = useQuery({ queryKey: ['admin', 'audit'], queryFn: fetchAudit })

  function entityLabel(entityType: string): string {
    const key = entityKey[entityType]
    return key ? t(key) : entityType
  }

  function actorLabel(name: string | null): string {
    if (name === null) return t('audit.system')
    if (name.length === 0) return t('audit.unknown')
    return name
  }

  const columns: DataColumn<AuditEntry>[] = [
    {
      id: 'time',
      header: t('audit.time'),
      searchValue: (row) => formatDateTime(row.createdAt),
      cell: (row) => <span className="font-mono text-xs">{formatDateTime(row.createdAt)}</span>,
    },
    {
      id: 'actor',
      header: t('audit.person'),
      searchValue: (row) => actorLabel(row.actorName),
      cell: (row) => actorLabel(row.actorName),
    },
    {
      id: 'action',
      header: t('audit.action'),
      searchValue: (row) => t(actionKey[row.action]),
      cell: (row) => <Badge tone={actionTone[row.action]}>{t(actionKey[row.action])}</Badge>,
    },
    {
      id: 'entity',
      header: t('audit.object'),
      searchValue: (row) => entityLabel(row.entityType),
      cell: (row) => entityLabel(row.entityType),
    },
    {
      id: 'id',
      header: t('audit.record'),
      searchValue: (row) => row.entityId,
      cell: (row) => <span className="font-mono text-xs">{row.entityId.slice(0, 8)}</span>,
    },
  ]

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-semibold tracking-tight">{t('audit.title')}</h1>
        <p className="mt-1 max-w-2xl text-sm text-muted-foreground">{t('audit.intro')}</p>
      </div>
      {query.error ? <QueryError error={query.error} onRetry={() => void query.refetch()} /> : null}
      <DataTable
        rows={query.data ?? []}
        columns={columns}
        getRowId={(row) => row.id}
        isLoading={query.isLoading}
        searchPlaceholder={t('audit.search')}
        emptyTitle={t('audit.emptyTitle')}
        emptyDescription={t('audit.emptyBody')}
      />
    </div>
  )
}
