import { describe, expect, it } from 'vitest'
import { can, capabilities, type AppRole } from './permissions'

const roles: AppRole[] = ['admin', 'office', 'dispatcher', 'technician']

describe('role capabilities', () => {
  it('gives administration every capability', () => {
    for (const capability of capabilities) {
      expect(can('admin', capability)).toBe(true)
    }
  })

  it('lets office staff manage customers, commercial documents, and billing', () => {
    expect(can('office', 'customers.write')).toBe(true)
    expect(can('office', 'quotations.write')).toBe(true)
    expect(can('office', 'orders.write')).toBe(true)
    expect(can('office', 'billing.write')).toBe(true)
    expect(can('office', 'audit.read')).toBe(true)
  })

  it('keeps financial and user administration away from dispatch and technicians', () => {
    expect(can('dispatcher', 'billing.read')).toBe(false)
    expect(can('dispatcher', 'billing.write')).toBe(false)
    expect(can('dispatcher', 'quotations.write')).toBe(false)
    expect(can('dispatcher', 'orders.write')).toBe(false)
    expect(can('dispatcher', 'users.manage')).toBe(false)
    expect(can('technician', 'billing.read')).toBe(false)
    expect(can('technician', 'orders.write')).toBe(false)
    expect(can('technician', 'customers.write')).toBe(false)
    expect(can('technician', 'users.manage')).toBe(false)
    expect(can('office', 'users.manage')).toBe(false)
    expect(can('office', 'dispatch.write')).toBe(false)
  })

  it('lets dispatch plan work and technicians execute only their own jobs', () => {
    expect(can('dispatcher', 'dispatch.write')).toBe(true)
    expect(can('dispatcher', 'customers.read')).toBe(true)
    expect(can('technician', 'jobs.execute')).toBe(true)
    expect(can('technician', 'jobs.readAssigned')).toBe(true)
    expect(can('technician', 'dispatch.write')).toBe(false)
    expect(can('office', 'jobs.execute')).toBe(false)
  })

  it('denies every capability without a role', () => {
    for (const capability of capabilities) {
      expect(can(null, capability)).toBe(false)
    }
  })

  it('gives every signed-in role the dashboard', () => {
    for (const role of roles) {
      expect(can(role, 'dashboard.view')).toBe(true)
    }
  })
})
