import { locales, type Locale } from '@/lib/i18n/messages'
import { useI18n } from '@/lib/i18n'
import { cn } from '@/lib/utils'

const labels: Record<Locale, 'language.de' | 'language.en'> = {
  de: 'language.de',
  en: 'language.en',
}

export function LanguageSwitcher({ className }: { className?: string }) {
  const { locale, setLocale, t } = useI18n()

  return (
    <div
      className={cn('inline-flex rounded-md border bg-card p-0.5', className)}
      role="group"
      aria-label={t('language.label')}
    >
      {locales.map((code) => {
        const selected = locale === code
        return (
          <button
            key={code}
            type="button"
            aria-pressed={selected}
            onClick={() => setLocale(code)}
            className={cn(
              'rounded px-2.5 py-1 text-xs font-medium',
              selected ? 'bg-[#172033] text-white' : 'text-muted-foreground hover:text-foreground',
            )}
          >
            {t(labels[code])}
          </button>
        )
      })}
    </div>
  )
}
