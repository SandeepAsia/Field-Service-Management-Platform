export const vatRates = [0, 7, 19] as const

export type VatRate = (typeof vatRates)[number]

export type PricedLine = {
  quantity: number
  unitPriceCents: number
  vatRate: VatRate
}

export type LineAmounts = {
  netCents: number
  vatCents: number
  grossCents: number
}

const emptyTotals: LineAmounts = { netCents: 0, vatCents: 0, grossCents: 0 }

export function isVatRate(value: number): value is VatRate {
  return value === 0 || value === 7 || value === 19
}

/**
 * Net line amount is rounded to cents first. VAT is then rounded on that net
 * amount. This matches the database trigger in
 * supabase/migrations/20261103140100_business_rules.sql.
 */
export function lineAmounts(line: PricedLine): LineAmounts {
  if (!Number.isFinite(line.quantity) || line.quantity <= 0) {
    throw new Error('Menge muss größer als 0 sein.')
  }
  if (!Number.isInteger(line.unitPriceCents) || line.unitPriceCents < 0) {
    throw new Error('Einzelpreis muss als nicht negativer Centbetrag angegeben werden.')
  }
  if (!isVatRate(line.vatRate)) {
    throw new Error('Zulässige Steuersätze sind 0, 7 und 19 Prozent.')
  }

  const netCents = Math.round(line.quantity * line.unitPriceCents)
  const vatCents = Math.round((netCents * line.vatRate) / 100)
  return { netCents, vatCents, grossCents: netCents + vatCents }
}

export function sumLines(lines: readonly LineAmounts[]): LineAmounts {
  return lines.reduce(
    (totals, line) => ({
      netCents: totals.netCents + line.netCents,
      vatCents: totals.vatCents + line.vatCents,
      grossCents: totals.grossCents + line.grossCents,
    }),
    emptyTotals,
  )
}

export function formatEuro(cents: number): string {
  return new Intl.NumberFormat('de-DE', {
    style: 'currency',
    currency: 'EUR',
  }).format(cents / 100)
}
