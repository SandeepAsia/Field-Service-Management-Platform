export const invoiceStatuses = [
  'draft',
  'review',
  'ready',
  'sent',
  'paid',
  'overdue',
  'dunning',
  'cancelled',
] as const

export type InvoiceStatus = (typeof invoiceStatuses)[number]

const invoiceTransitions: Record<InvoiceStatus, readonly InvoiceStatus[]> = {
  draft: ['review', 'cancelled'],
  review: ['ready', 'draft', 'cancelled'],
  ready: ['sent', 'review', 'cancelled'],
  sent: ['paid', 'overdue', 'dunning'],
  overdue: ['paid', 'dunning'],
  dunning: ['paid'],
  paid: [],
  cancelled: [],
}

export function canTransitionInvoice(from: InvoiceStatus, to: InvoiceStatus): boolean {
  if (from === to) return true
  return invoiceTransitions[from].includes(to)
}

export type DunningInput = {
  status: InvoiceStatus
  dueDate: string
  dunningLevel: number
  paymentClarification: boolean
  today: string
}

export type DunningProposal = {
  propose: boolean
  nextLevel: number
  reason: string
}

const remindable = new Set<InvoiceStatus>(['sent', 'overdue', 'dunning'])
const levelWaits = [0, 14, 28] as const

function utcDay(value: string): number {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value)
  if (!match) throw new Error('Datum muss im Format JJJJ-MM-TT vorliegen.')
  const year = Number(match[1])
  const month = Number(match[2])
  const day = Number(match[3])
  return Date.UTC(year, month - 1, day)
}

export function daysAfterDue(dueDate: string, today: string): number {
  return Math.floor((utcDay(today) - utcDay(dueDate)) / 86_400_000)
}

/**
 * Dunning levels advance only after the due date, then 14 and 28 days later.
 * A payment clarification blocks a proposal until the office clears it.
 */
export function proposeDunning(input: DunningInput): DunningProposal {
  if (!Number.isInteger(input.dunningLevel) || input.dunningLevel < 0 || input.dunningLevel > 3) {
    throw new Error('Mahnstufe muss zwischen 0 und 3 liegen.')
  }
  if (input.paymentClarification) {
    return {
      propose: false,
      nextLevel: input.dunningLevel,
      reason: 'Zahlung ist zur Klärung markiert.',
    }
  }
  if (!remindable.has(input.status)) {
    return {
      propose: false,
      nextLevel: input.dunningLevel,
      reason: 'Rechnung ist nicht mahnfähig.',
    }
  }
  if (input.dunningLevel >= 3) {
    return {
      propose: false,
      nextLevel: 3,
      reason: 'Höchste Mahnstufe ist erreicht.',
    }
  }

  const overdueDays = daysAfterDue(input.dueDate, input.today)
  const wait = levelWaits[input.dunningLevel] ?? 28
  if (overdueDays >= wait) {
    return {
      propose: true,
      nextLevel: input.dunningLevel + 1,
      reason: `Fällig seit ${overdueDays} Tagen.`,
    }
  }
  return {
    propose: false,
    nextLevel: input.dunningLevel,
    reason: 'Mahnfrist ist noch nicht erreicht.',
  }
}

export const invoiceStatusLabels: Record<InvoiceStatus, string> = {
  draft: 'Entwurf',
  review: 'In Prüfung',
  ready: 'Freigegeben',
  sent: 'Versendet',
  paid: 'Bezahlt',
  overdue: 'Überfällig',
  dunning: 'Mahnung',
  cancelled: 'Storniert',
}
