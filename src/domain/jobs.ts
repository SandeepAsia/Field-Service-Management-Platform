export const jobStatuses = ['scheduled', 'en_route', 'in_progress', 'completed', 'cancelled'] as const

export type JobStatus = (typeof jobStatuses)[number]

export type JobActor = 'admin' | 'dispatcher' | 'technician' | 'office'

const plannerTransitions: Record<JobStatus, readonly JobStatus[]> = {
  scheduled: ['en_route', 'in_progress', 'cancelled'],
  en_route: ['in_progress', 'cancelled'],
  in_progress: ['completed', 'cancelled'],
  completed: [],
  cancelled: [],
}

const technicianTransitions: Record<JobStatus, readonly JobStatus[]> = {
  scheduled: ['en_route', 'in_progress'],
  en_route: ['in_progress'],
  in_progress: ['completed'],
  completed: [],
  cancelled: [],
}

/**
 * Mirrors public.job_transition_allowed in the business-rules migration.
 * Office staff do not change job execution. Administrators follow the
 * dispatcher transitions.
 */
export function canTransitionJob(actor: JobActor, from: JobStatus, to: JobStatus): boolean {
  if (from === to) return true
  if (actor === 'office') return false
  const allowed = actor === 'technician' ? technicianTransitions : plannerTransitions
  return allowed[from].includes(to)
}

export function canStartJob(actor: JobActor, status: JobStatus): boolean {
  return canTransitionJob(actor, status, 'in_progress')
}

export function canCompleteJob(actor: JobActor, status: JobStatus): boolean {
  return canTransitionJob(actor, status, 'completed')
}

export const jobStatusLabels: Record<JobStatus, string> = {
  scheduled: 'Geplant',
  en_route: 'Anfahrt',
  in_progress: 'In Arbeit',
  completed: 'Abgeschlossen',
  cancelled: 'Storniert',
}
