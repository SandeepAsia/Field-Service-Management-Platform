import { z } from 'zod'
import { jobStatuses } from '@/domain/jobs'
import { requireClient } from '@/lib/supabase/client'
import { AppError, toAppError } from '@/lib/supabase/errors'
import { t } from '@/lib/i18n'

const summarySchema = z.object({
  customers: z.coerce.number(),
  active_projects: z.coerce.number(),
  open_orders: z.coerce.number(),
  jobs_today: z.coerce.number(),
  invoices_in_review: z.union([z.null(), z.coerce.number()]),
  workload: z.array(
    z.object({
      technician_id: z.string(),
      display_name: z.string(),
      job_count: z.coerce.number(),
      completed_count: z.coerce.number(),
    }),
  ),
  todays_jobs: z.array(
    z.object({
      id: z.string(),
      job_number: z.string(),
      title: z.string(),
      status: z.enum(jobStatuses),
      scheduled_start: z.string(),
      scheduled_end: z.string(),
      customer_name: z.string(),
      object_name: z.string(),
      object_city: z.string(),
      technician_name: z.string().nullable(),
    }),
  ),
})

export type DashboardSummary = z.infer<typeof summarySchema>

export async function fetchDashboard(): Promise<DashboardSummary> {
  const { data, error } = await requireClient().rpc('dashboard_summary')
  if (error) throw toAppError(error)
  const parsed = summarySchema.safeParse(data)
  if (!parsed.success) {
    throw new AppError(t('errors.dashboardShape'), undefined, 'errors.dashboardShape')
  }
  return parsed.data
}

export async function startJob(jobId: string): Promise<void> {
  const { error } = await requireClient().rpc('start_job', { target_job: jobId })
  if (error) throw toAppError(error)
}

export async function completeJob(jobId: string, notes: string): Promise<void> {
  const { error } = await requireClient().rpc('complete_job', {
    target_job: jobId,
    completion_notes: notes.trim() ? notes.trim() : null,
  })
  if (error) throw toAppError(error)
}
