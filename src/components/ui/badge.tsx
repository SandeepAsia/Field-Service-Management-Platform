import type { HTMLAttributes } from 'react'
import { cn } from '@/lib/utils'

const tones = {
  neutral: 'bg-secondary text-secondary-foreground',
  copper: 'bg-[#f3e4d4] text-[#7a3e12]',
  green: 'bg-[#e5f2e9] text-[#1d6b3a]',
  blue: 'bg-[#e7eef6] text-[#1d4e89]',
  red: 'bg-[#fdecec] text-[#8d2424]',
  amber: 'bg-[#fbf3df] text-[#8a5a10]',
} as const

export type BadgeTone = keyof typeof tones

export function Badge({
  className,
  tone = 'neutral',
  ...props
}: HTMLAttributes<HTMLSpanElement> & { tone?: BadgeTone }) {
  return (
    <span
      className={cn('inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium', tones[tone], className)}
      {...props}
    />
  )
}
