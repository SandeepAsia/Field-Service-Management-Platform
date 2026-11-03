import { lineAmounts, sumLines, type LineAmounts, type PricedLine, type VatRate } from './money'

export const quotationStatuses = [
  'draft',
  'sent',
  'accepted',
  'rejected',
  'expired',
  'converted',
] as const

export type QuotationStatus = (typeof quotationStatuses)[number]

export const lineItemKinds = ['service', 'product', 'travel', 'flat_rate'] as const

export type LineItemKind = (typeof lineItemKinds)[number]

const quotationTransitions: Record<QuotationStatus, readonly QuotationStatus[]> = {
  draft: ['sent', 'rejected'],
  sent: ['accepted', 'rejected', 'expired'],
  accepted: ['converted'],
  rejected: [],
  expired: [],
  converted: [],
}

export function canTransitionQuotation(from: QuotationStatus, to: QuotationStatus): boolean {
  if (from === to) return true
  return quotationTransitions[from].includes(to)
}

export type QuotationItemDraft = PricedLine & {
  positionNumber: number
  kind: LineItemKind
  description: string
  unit: string
  sku?: string
}

export type PricedQuotationItem = QuotationItemDraft & LineAmounts

export type OrderDraft = {
  title: string
  customerId: string
  items: PricedQuotationItem[]
  totals: LineAmounts
}

export function buildOrderDraft(quotation: {
  status: QuotationStatus
  title: string
  customerId: string
  items: readonly QuotationItemDraft[]
}): OrderDraft {
  if (quotation.status !== 'accepted') {
    throw new Error('Nur angenommene Angebote können in Aufträge übernommen werden.')
  }
  if (quotation.items.length === 0) {
    throw new Error('Ein Angebot ohne Positionen kann nicht übernommen werden.')
  }

  const items = quotation.items.map((item) => ({
    ...item,
    ...lineAmounts(item),
  }))

  return {
    title: quotation.title,
    customerId: quotation.customerId,
    items,
    totals: sumLines(items),
  }
}

export const quotationStatusLabels: Record<QuotationStatus, string> = {
  draft: 'Entwurf',
  sent: 'Versendet',
  accepted: 'Angenommen',
  rejected: 'Abgelehnt',
  expired: 'Abgelaufen',
  converted: 'Übernommen',
}

export type { VatRate }
