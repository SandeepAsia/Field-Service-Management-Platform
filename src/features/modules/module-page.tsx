import { Badge } from '@/components/ui/badge'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { useI18n } from '@/lib/i18n'
import type { MessageKey } from '@/lib/i18n/messages'

const moduleCopy = {
  customers: {
    phase: 'modules.customers.phase',
    title: 'modules.customers.title',
    summary: 'modules.customers.summary',
    points: ['modules.customers.p1', 'modules.customers.p2', 'modules.customers.p3'],
  },
  projects: {
    phase: 'modules.projects.phase',
    title: 'modules.projects.title',
    summary: 'modules.projects.summary',
    points: ['modules.projects.p1', 'modules.projects.p2', 'modules.projects.p3'],
  },
  quotations: {
    phase: 'modules.quotations.phase',
    title: 'modules.quotations.title',
    summary: 'modules.quotations.summary',
    points: ['modules.quotations.p1', 'modules.quotations.p2', 'modules.quotations.p3'],
  },
  orders: {
    phase: 'modules.orders.phase',
    title: 'modules.orders.title',
    summary: 'modules.orders.summary',
    points: ['modules.orders.p1', 'modules.orders.p2', 'modules.orders.p3'],
  },
  dispatch: {
    phase: 'modules.dispatch.phase',
    title: 'modules.dispatch.title',
    summary: 'modules.dispatch.summary',
    points: ['modules.dispatch.p1', 'modules.dispatch.p2', 'modules.dispatch.p3'],
  },
  jobs: {
    phase: 'modules.jobs.phase',
    title: 'modules.jobs.title',
    summary: 'modules.jobs.summary',
    points: ['modules.jobs.p1', 'modules.jobs.p2', 'modules.jobs.p3'],
  },
  billing: {
    phase: 'modules.billing.phase',
    title: 'modules.billing.title',
    summary: 'modules.billing.summary',
    points: ['modules.billing.p1', 'modules.billing.p2', 'modules.billing.p3'],
  },
} as const satisfies Record<
  string,
  { phase: MessageKey; title: MessageKey; summary: MessageKey; points: readonly MessageKey[] }
>

export type ModuleId = keyof typeof moduleCopy

export function ModuleScreen({ id }: { id: ModuleId }) {
  const { t } = useI18n()
  const copy = moduleCopy[id]

  return (
    <ModulePage
      phase={t(copy.phase)}
      title={t(copy.title)}
      summary={t(copy.summary)}
      points={copy.points.map((point) => t(point))}
    />
  )
}

export function ModulePage({
  phase,
  title,
  summary,
  points,
}: {
  phase: string
  title: string
  summary: string
  points: string[]
}) {
  const { t } = useI18n()

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center gap-3">
        <h1 className="text-2xl font-semibold tracking-tight">{title}</h1>
        <Badge tone="copper">{phase}</Badge>
      </div>
      <p className="max-w-2xl text-sm text-muted-foreground">{summary}</p>
      <Card>
        <CardHeader>
          <CardTitle>{t('modules.connectedTitle')}</CardTitle>
          <CardDescription>{t('modules.connectedBody')}</CardDescription>
        </CardHeader>
        <CardContent>
          <ul className="list-disc space-y-2 pl-5 text-sm">
            {points.map((point) => (
              <li key={point}>{point}</li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </div>
  )
}
