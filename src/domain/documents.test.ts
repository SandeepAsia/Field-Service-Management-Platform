import { describe, expect, it } from 'vitest'
import { buildOrderDraft, canTransitionQuotation, type QuotationStatus } from './documents'

const item = {
  positionNumber: 1,
  kind: 'service' as const,
  description: 'Hydraulischer Abgleich',
  unit: 'Stk',
  quantity: 12,
  unitPriceCents: 14500,
  vatRate: 19 as const,
}

describe('quotation transitions', () => {
  it('allows the commercial path from draft to a converted order', () => {
    expect(canTransitionQuotation('draft', 'sent')).toBe(true)
    expect(canTransitionQuotation('sent', 'accepted')).toBe(true)
    expect(canTransitionQuotation('accepted', 'converted')).toBe(true)
  })

  it('blocks skipping acceptance and reopening a converted quotation', () => {
    expect(canTransitionQuotation('draft', 'accepted')).toBe(false)
    expect(canTransitionQuotation('draft', 'converted')).toBe(false)
    expect(canTransitionQuotation('converted', 'draft')).toBe(false)
    expect(canTransitionQuotation('rejected', 'sent')).toBe(false)
  })

  it('treats an unchanged status as valid', () => {
    const statuses: QuotationStatus[] = ['draft', 'sent', 'accepted', 'rejected', 'expired', 'converted']
    for (const status of statuses) {
      expect(canTransitionQuotation(status, status)).toBe(true)
    }
  })
})

describe('buildOrderDraft', () => {
  it('copies accepted quotation lines and calculates order totals', () => {
    const draft = buildOrderDraft({
      status: 'accepted',
      title: 'Hydraulischer Abgleich 12 WE',
      customerId: 'customer-becker',
      items: [item, { ...item, positionNumber: 2, description: 'Dokumentation', quantity: 1, unit: 'psch', unitPriceCents: 18000 }],
    })

    expect(draft.customerId).toBe('customer-becker')
    expect(draft.items).toHaveLength(2)
    expect(draft.items[0]?.netCents).toBe(174000)
    expect(draft.items[1]?.netCents).toBe(18000)
    expect(draft.totals).toEqual({ netCents: 192000, vatCents: 36480, grossCents: 228480 })
  })

  it('refuses quotations that are not accepted or have no lines', () => {
    expect(() =>
      buildOrderDraft({ status: 'sent', title: 'Angebot', customerId: 'c', items: [item] }),
    ).toThrow(/angenommene Angebote/)
    expect(() =>
      buildOrderDraft({ status: 'accepted', title: 'Angebot', customerId: 'c', items: [] }),
    ).toThrow(/ohne Positionen/)
  })
})
