import { describe, expect, it } from 'vitest'
import { canCompleteJob, canStartJob, canTransitionJob } from './jobs'

describe('job transitions', () => {
  it('lets a technician start and complete an assigned job without cancelling it', () => {
    expect(canStartJob('technician', 'scheduled')).toBe(true)
    expect(canStartJob('technician', 'en_route')).toBe(true)
    expect(canCompleteJob('technician', 'in_progress')).toBe(true)
    expect(canTransitionJob('technician', 'scheduled', 'cancelled')).toBe(false)
    expect(canTransitionJob('technician', 'completed', 'scheduled')).toBe(false)
    expect(canCompleteJob('technician', 'scheduled')).toBe(false)
  })

  it('lets dispatch cancel or complete work and keeps office staff out of execution', () => {
    expect(canTransitionJob('dispatcher', 'scheduled', 'cancelled')).toBe(true)
    expect(canTransitionJob('admin', 'in_progress', 'completed')).toBe(true)
    expect(canStartJob('office', 'scheduled')).toBe(false)
    expect(canCompleteJob('office', 'in_progress')).toBe(false)
    expect(canTransitionJob('dispatcher', 'completed', 'cancelled')).toBe(false)
  })

  it('allows saving notes without a status change', () => {
    expect(canTransitionJob('technician', 'in_progress', 'in_progress')).toBe(true)
  })
})
