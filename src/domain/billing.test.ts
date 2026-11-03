import { describe, expect, it } from 'vitest'
import { canTransitionInvoice, daysAfterDue, proposeDunning } from './billing'

describe('invoice transitions', () => {
  it('moves a bill from review to ready and then to sent', () => {
    expect(canTransitionInvoice('review', 'ready')).toBe(true)
    expect(canTransitionInvoice('ready', 'sent')).toBe(true)
    expect(canTransitionInvoice('sent', 'paid')).toBe(true)
  })

  it('does not skip review or reopen a paid invoice', () => {
    expect(canTransitionInvoice('draft', 'sent')).toBe(false)
    expect(canTransitionInvoice('paid', 'sent')).toBe(false)
    expect(canTransitionInvoice('cancelled', 'draft')).toBe(false)
  })
})

describe('proposeDunning', () => {
  it('proposes the first reminder on the due date', () => {
    expect(
      proposeDunning({
        status: 'sent',
        dueDate: '2026-11-03',
        dunningLevel: 0,
        paymentClarification: false,
        today: '2026-11-03',
      }),
    ).toEqual({ propose: true, nextLevel: 1, reason: 'Fällig seit 0 Tagen.' })
  })

  it('waits 14 days before the second level and 28 days before the third', () => {
    expect(
      proposeDunning({
        status: 'overdue',
        dueDate: '2026-10-21',
        dunningLevel: 1,
        paymentClarification: false,
        today: '2026-11-03',
      }).propose,
    ).toBe(false)

    expect(
      proposeDunning({
        status: 'overdue',
        dueDate: '2026-10-20',
        dunningLevel: 1,
        paymentClarification: false,
        today: '2026-11-03',
      }),
    ).toMatchObject({ propose: true, nextLevel: 2 })

    expect(
      proposeDunning({
        status: 'dunning',
        dueDate: '2026-10-06',
        dunningLevel: 2,
        paymentClarification: false,
        today: '2026-11-03',
      }),
    ).toMatchObject({ propose: true, nextLevel: 3 })
  })

  it('stops at level three and while a payment is under clarification', () => {
    expect(
      proposeDunning({
        status: 'dunning',
        dueDate: '2026-01-01',
        dunningLevel: 3,
        paymentClarification: false,
        today: '2026-11-03',
      }),
    ).toMatchObject({ propose: false, nextLevel: 3 })

    expect(
      proposeDunning({
        status: 'sent',
        dueDate: '2026-10-01',
        dunningLevel: 0,
        paymentClarification: true,
        today: '2026-11-03',
      }).reason,
    ).toMatch(/Klärung/)
  })

  it('ignores drafts, reviews, and paid invoices', () => {
    for (const status of ['draft', 'review', 'ready', 'paid', 'cancelled'] as const) {
      expect(
        proposeDunning({
          status,
          dueDate: '2026-01-01',
          dunningLevel: 0,
          paymentClarification: false,
          today: '2026-11-03',
        }).propose,
      ).toBe(false)
    }
  })

  it('counts whole calendar days after the due date', () => {
    expect(daysAfterDue('2026-11-01', '2026-11-03')).toBe(2)
    expect(daysAfterDue('2026-11-05', '2026-11-03')).toBe(-2)
  })
})
