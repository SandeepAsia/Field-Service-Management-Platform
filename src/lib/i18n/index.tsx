import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'
import { createContext, useContext } from 'react'
import type { JobStatus } from '@/domain/jobs'
import type { AppRole } from '@/domain/permissions'
import { messages, type Locale, type MessageKey } from '@/lib/i18n/messages'

const storageKey = 'fieldops.locale'

let activeLocale: Locale = 'de'

export function getActiveLocale(): Locale {
  return activeLocale
}

function detectLocale(): Locale {
  if (typeof localStorage === 'undefined') return 'de'
  const stored = localStorage.getItem(storageKey)
  if (stored === 'de' || stored === 'en') return stored
  if (typeof navigator !== 'undefined' && navigator.language.toLowerCase().startsWith('de')) return 'de'
  return 'en'
}

export function translate(locale: Locale, key: MessageKey, vars?: Record<string, string | number>): string {
  const template = messages[locale][key]
  if (!vars) return template
  return template.replace(/\{(\w+)\}/g, (_, name: string) => String(vars[name] ?? ''))
}

export function t(key: MessageKey, vars?: Record<string, string | number>): string {
  return translate(activeLocale, key, vars)
}

export const roleMessageKey: Record<AppRole, MessageKey> = {
  admin: 'roles.admin',
  office: 'roles.office',
  dispatcher: 'roles.dispatcher',
  technician: 'roles.technician',
}

export const jobStatusMessageKey: Record<JobStatus, MessageKey> = {
  scheduled: 'jobStatus.scheduled',
  en_route: 'jobStatus.en_route',
  in_progress: 'jobStatus.in_progress',
  completed: 'jobStatus.completed',
  cancelled: 'jobStatus.cancelled',
}

type I18nValue = {
  locale: Locale
  setLocale: (locale: Locale) => void
  t: (key: MessageKey, vars?: Record<string, string | number>) => string
}

const I18nContext = createContext<I18nValue | null>(null)

function applyDocumentLocale(locale: Locale) {
  document.documentElement.lang = locale
  const description = document.querySelector('meta[name="description"]')
  if (description) description.setAttribute('content', translate(locale, 'meta.description'))
}

export function I18nProvider({ children }: { children: ReactNode }) {
  const [locale, setLocaleState] = useState<Locale>(() => {
    const initial = detectLocale()
    activeLocale = initial
    return initial
  })

  const setLocale = useCallback((next: Locale) => {
    activeLocale = next
    localStorage.setItem(storageKey, next)
    setLocaleState(next)
  }, [])

  useEffect(() => {
    applyDocumentLocale(locale)
  }, [locale])

  const value = useMemo<I18nValue>(
    () => ({
      locale,
      setLocale,
      t: (key, vars) => translate(locale, key, vars),
    }),
    [locale, setLocale],
  )

  return <I18nContext.Provider value={value}>{children}</I18nContext.Provider>
}

export function useI18n(): I18nValue {
  const value = useContext(I18nContext)
  if (!value) throw new Error('useI18n must be used within I18nProvider.')
  return value
}
