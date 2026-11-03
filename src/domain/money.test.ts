import { describe, expect, it } from 'vitest'
import { formatEuro, lineAmounts, sumLines } from './money'

describe('lineAmounts', () => {
  it('calculates 19 percent VAT after rounding the net amount', () => {
    expect(lineAmounts({ quantity: 2, unitPriceCents: 8600, vatRate: 19 })).toEqual({
      netCents: 17200,
      vatCents: 3268,
      grossCents: 20468,
    })
  })

  it('rounds fractional quantities to the nearest cent before VAT', () => {
    expect(lineAmounts({ quantity: 1.5, unitPriceCents: 1000, vatRate: 19 })).toEqual({
      netCents: 1500,
      vatCents: 285,
      grossCents: 1785,
    })
  })

  it('rounds 7 percent VAT half away from zero for positive amounts', () => {
    expect(lineAmounts({ quantity: 3, unitPriceCents: 333, vatRate: 7 })).toEqual({
      netCents: 999,
      vatCents: 70,
      grossCents: 1069,
    })
  })

  it('keeps a zero tax rate at zero VAT', () => {
    expect(lineAmounts({ quantity: 4, unitPriceCents: 2500, vatRate: 0 })).toEqual({
      netCents: 10000,
      vatCents: 0,
      grossCents: 10000,
    })
  })

  it('rejects a non-positive quantity, a fractional cent price, and an unknown tax rate', () => {
    expect(() => lineAmounts({ quantity: 0, unitPriceCents: 100, vatRate: 19 })).toThrow(/Menge/)
    expect(() => lineAmounts({ quantity: 1, unitPriceCents: 10.5, vatRate: 19 })).toThrow(/Cent/)
    expect(() =>
      lineAmounts({ quantity: 1, unitPriceCents: 100, vatRate: 16 as 19 }),
    ).toThrow(/Steuersätze/)
  })
})

describe('sumLines', () => {
  it('adds document totals from already rounded lines', () => {
    const totals = sumLines([
      lineAmounts({ quantity: 2, unitPriceCents: 8600, vatRate: 19 }),
      lineAmounts({ quantity: 1, unitPriceCents: 4500, vatRate: 19 }),
    ])

    expect(totals).toEqual({ netCents: 21700, vatCents: 4123, grossCents: 25823 })
  })

  it('returns zero totals for an empty document', () => {
    expect(sumLines([])).toEqual({ netCents: 0, vatCents: 0, grossCents: 0 })
  })
})

describe('formatEuro', () => {
  it('formats cents with German currency notation', () => {
    const formatted = formatEuro(20468)
    expect(formatted).toContain('204,68')
    expect(formatted).toContain('€')
  })
})
