import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { Bar, BarChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { toast } from 'sonner'
import { QueryError } from '@/components/feedback/query-state'
import { Badge, type BadgeTone } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog'
import { Label } from '@/components/ui/label'
import { Skeleton } from '@/components/ui/skeleton'
import { canCompleteJob, canStartJob, type JobStatus } from '@/domain/jobs'
import type { AppRole } from '@/domain/permissions'
import { useAuth } from '@/features/auth/auth-context'
import { completeJob, fetchDashboard, startJob, type DashboardSummary } from '@/features/dashboard/api'
import { formatTime } from '@/lib/format/date'
import { jobStatusMessageKey, useI18n } from '@/lib/i18n'
import { getErrorMessage } from '@/lib/supabase/errors'

const statusTone: Record<JobStatus, BadgeTone> = {
  scheduled: 'blue',
  en_route: 'amber',
  in_progress: 'copper',
  completed: 'green',
  cancelled: 'neutral',
}

function actorFor(role: AppRole): 'admin' | 'dispatcher' | 'technician' | 'office' {
  if (role === 'admin' || role === 'dispatcher' || role === 'technician') return role
  return 'office'
}

export function DashboardPage() {
  const { profile } = useAuth()
  const { t } = useI18n()
  const query = useQuery({ queryKey: ['dashboard'], queryFn: fetchDashboard })
  const firstName = profile?.fullName.split(' ')[0] ?? profile?.fullName

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-semibold tracking-tight">
          {firstName ? t('dashboard.greeting', { name: firstName }) : t('dashboard.greetingPlain')}
        </h1>
        <p className="mt-1 text-sm text-muted-foreground">{t('dashboard.intro')}</p>
      </div>
      {query.isLoading ? <DashboardSkeleton /> : null}
      {query.error ? <QueryError error={query.error} onRetry={() => void query.refetch()} /> : null}
      {query.data && profile?.role ? <DashboardBody summary={query.data} role={profile.role} /> : null}
    </div>
  )
}

function DashboardBody({ summary, role }: { summary: DashboardSummary; role: AppRole }) {
  const { t } = useI18n()
  const actor = actorFor(role)
  const cards = [
    { label: t('dashboard.customers'), value: summary.customers, hint: t('dashboard.customersHint') },
    { label: t('dashboard.projects'), value: summary.active_projects, hint: t('dashboard.projectsHint') },
    { label: t('dashboard.orders'), value: summary.open_orders, hint: t('dashboard.ordersHint') },
    { label: t('dashboard.jobs'), value: summary.jobs_today, hint: t('dashboard.jobsHint') },
  ]

  return (
    <>
      <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-5">
        {cards.map((card) => (
          <Card key={card.label}>
            <CardHeader>
              <CardDescription>{card.label}</CardDescription>
              <CardTitle className="font-mono text-3xl">{card.value}</CardTitle>
            </CardHeader>
            <CardContent className="pt-3 text-xs text-muted-foreground">{card.hint}</CardContent>
          </Card>
        ))}
        {summary.invoices_in_review === null ? (
          <Card>
            <CardHeader>
              <CardDescription>{t('dashboard.review')}</CardDescription>
              <CardTitle className="text-lg">{t('dashboard.reviewHidden')}</CardTitle>
            </CardHeader>
            <CardContent className="pt-3 text-xs text-muted-foreground">{t('dashboard.reviewHiddenHint')}</CardContent>
          </Card>
        ) : (
          <Card>
            <CardHeader>
              <CardDescription>{t('dashboard.review')}</CardDescription>
              <CardTitle className="font-mono text-3xl">{summary.invoices_in_review}</CardTitle>
            </CardHeader>
            <CardContent className="pt-3 text-xs text-muted-foreground">{t('dashboard.reviewHint')}</CardContent>
          </Card>
        )}
      </section>
      <section className="grid gap-4 xl:grid-cols-[1.3fr_0.7fr]">
        <TodayList jobs={summary.todays_jobs} actor={actor} />
        <Workload workload={summary.workload} />
      </section>
    </>
  )
}

function TodayList({
  jobs,
  actor,
}: {
  jobs: DashboardSummary['todays_jobs']
  actor: 'admin' | 'dispatcher' | 'technician' | 'office'
}) {
  const { t } = useI18n()
  const queryClient = useQueryClient()
  const [completeId, setCompleteId] = useState<string | null>(null)
  const [notes, setNotes] = useState('')
  const start = useMutation({
    mutationFn: startJob,
    onSuccess: async () => {
      toast.success(t('dashboard.started'))
      await queryClient.invalidateQueries({ queryKey: ['dashboard'] })
    },
    onError: (error) => toast.error(getErrorMessage(error)),
  })
  const complete = useMutation({
    mutationFn: ({ jobId, completionNotes }: { jobId: string; completionNotes: string }) =>
      completeJob(jobId, completionNotes),
    onSuccess: async () => {
      toast.success(t('dashboard.completed'))
      setCompleteId(null)
      setNotes('')
      await queryClient.invalidateQueries({ queryKey: ['dashboard'] })
    },
    onError: (error) => toast.error(getErrorMessage(error)),
  })

  return (
    <Card>
      <CardHeader>
        <CardTitle>{t('dashboard.today')}</CardTitle>
        <CardDescription>{t('dashboard.todayHint')}</CardDescription>
      </CardHeader>
      <CardContent>
        {jobs.length === 0 ? (
          <p className="text-sm text-muted-foreground">{t('dashboard.todayEmpty')}</p>
        ) : (
          <ul className="divide-y">
            {jobs.map((job) => (
              <li key={job.id} className="flex flex-col gap-3 py-4 first:pt-0 last:pb-0 sm:flex-row sm:items-center">
                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="font-mono text-xs text-muted-foreground">{job.job_number}</span>
                    <Badge tone={statusTone[job.status]}>{t(jobStatusMessageKey[job.status])}</Badge>
                  </div>
                  <div className="mt-1 font-medium">{job.title}</div>
                  <div className="text-sm text-muted-foreground">
                    {formatTime(job.scheduled_start)}–{formatTime(job.scheduled_end)} · {job.customer_name}, {job.object_name}{' '}
                    ({job.object_city})
                    {job.technician_name ? ` · ${job.technician_name}` : ` · ${t('dashboard.unassigned')}`}
                  </div>
                </div>
                <div className="flex gap-2">
                  {canStartJob(actor, job.status) ? (
                    <Button size="sm" variant="outline" disabled={start.isPending} onClick={() => start.mutate(job.id)}>
                      {t('dashboard.start')}
                    </Button>
                  ) : null}
                  {canCompleteJob(actor, job.status) ? (
                    <Button size="sm" variant="copper" onClick={() => setCompleteId(job.id)}>
                      {t('dashboard.complete')}
                    </Button>
                  ) : null}
                </div>
              </li>
            ))}
          </ul>
        )}
      </CardContent>
      <Dialog
        open={completeId !== null}
        onOpenChange={(open) => {
          if (!open) {
            setCompleteId(null)
            setNotes('')
          }
        }}
      >
        <DialogContent>
          <DialogHeader>
            <DialogTitle>{t('dashboard.completeTitle')}</DialogTitle>
            <DialogDescription>{t('dashboard.completeBody')}</DialogDescription>
          </DialogHeader>
          <form
            className="space-y-4"
            onSubmit={(event) => {
              event.preventDefault()
              if (!completeId) return
              complete.mutate({ jobId: completeId, completionNotes: notes })
            }}
          >
            <div className="space-y-2">
              <Label htmlFor="completion-notes">{t('dashboard.notes')}</Label>
              <textarea
                id="completion-notes"
                value={notes}
                maxLength={4000}
                onChange={(event) => setNotes(event.target.value)}
                className="min-h-28 w-full rounded-md border bg-card px-3 py-2 text-sm outline-none focus-visible:ring-2 focus-visible:ring-ring"
              />
            </div>
            <div className="flex justify-end gap-2">
              <Button variant="outline" onClick={() => setCompleteId(null)}>
                {t('dashboard.cancel')}
              </Button>
              <Button type="submit" variant="copper" disabled={complete.isPending || !completeId}>
                {t('dashboard.complete')}
              </Button>
            </div>
          </form>
        </DialogContent>
      </Dialog>
    </Card>
  )
}

function Workload({ workload }: { workload: DashboardSummary['workload'] }) {
  const { t } = useI18n()
  return (
    <Card>
      <CardHeader>
        <CardTitle>{t('dashboard.workload')}</CardTitle>
        <CardDescription>{t('dashboard.workloadHint')}</CardDescription>
      </CardHeader>
      <CardContent className="h-80">
        {workload.length === 0 ? (
          <p className="text-sm text-muted-foreground">{t('dashboard.workloadEmpty')}</p>
        ) : (
          <ResponsiveContainer width="100%" height="100%">
            <BarChart data={workload} layout="vertical" margin={{ left: 8, right: 8 }}>
              <CartesianGrid horizontal={false} stroke="#e3dcd0" />
              <XAxis type="number" allowDecimals={false} stroke="#5d6b7a" />
              <YAxis type="category" dataKey="display_name" width={110} stroke="#5d6b7a" tick={{ fontSize: 12 }} />
              <Tooltip />
              <Bar dataKey="job_count" name={t('dashboard.jobsSeries')} fill="#1f4e79" radius={[0, 4, 4, 0]} />
              <Bar dataKey="completed_count" name={t('dashboard.completedSeries')} fill="#c46b2c" radius={[0, 4, 4, 0]} />
            </BarChart>
          </ResponsiveContainer>
        )}
      </CardContent>
    </Card>
  )
}

function DashboardSkeleton() {
  return (
    <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-5">
      {Array.from({ length: 5 }, (_, index) => (
        <Skeleton key={index} className="h-32" />
      ))}
    </div>
  )
}
