import { zodResolver } from '@hookform/resolvers/zod'
import { useMemo, useRef, useState } from 'react'
import { useForm } from 'react-hook-form'
import { Navigate } from 'react-router'
import { z } from 'zod'
import { LanguageSwitcher } from '@/components/layout/language-switcher'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import type { AppRole } from '@/domain/permissions'
import { useAuth } from '@/features/auth/auth-context'
import { roleMessageKey, useI18n } from '@/lib/i18n'
import { supabaseEnv } from '@/lib/env'
import { getErrorMessage } from '@/lib/supabase/errors'

const demoAccounts: Array<{ role: AppRole; email: string; name: string }> = [
  { role: 'admin', email: 'admin@fieldops.demo', name: 'Sabine Krämer' },
  { role: 'office', email: 'office@fieldops.demo', name: 'Thomas Weber' },
  { role: 'dispatcher', email: 'dispatcher@fieldops.demo', name: 'Nadine Schulz' },
  { role: 'technician', email: 'lena.vogel@fieldops.demo', name: 'Lena Vogel' },
]

type LoginValues = {
  email: string
  password: string
}

export function LoginPage() {
  const { session, profile, loading, signIn } = useAuth()
  const { locale, t } = useI18n()
  const [formError, setFormError] = useState<unknown>(null)
  const schema = useMemo(
    () =>
      z.object({
        email: z.email(t('login.emailInvalid')),
        password: z.string().min(8, t('login.passwordShort')),
      }),
    [locale, t],
  )
  const schemaRef = useRef(schema)
  schemaRef.current = schema
  const form = useForm<LoginValues>({
    resolver: (values, context, options) => zodResolver(schemaRef.current)(values, context, options),
    defaultValues: { email: '', password: '' },
  })

  if (!loading && session && profile?.role) return <Navigate to="/" replace />

  async function onSubmit(values: LoginValues) {
    setFormError(null)
    try {
      await signIn(values.email, values.password)
    } catch (error) {
      setFormError(error)
    }
  }

  return (
    <div className="grid min-h-screen lg:grid-cols-[1.05fr_0.95fr]">
      <section className="hidden bg-[#142033] px-12 py-14 text-[#f6f1e8] lg:flex lg:flex-col lg:justify-between">
        <div>
          <div className="text-xs tracking-[0.2em] text-[#d7b08a] uppercase">FieldOps</div>
          <h1 className="mt-6 max-w-md text-4xl leading-tight font-semibold">{t('login.heroTitle')}</h1>
          <p className="mt-4 max-w-md text-[#c9d3de]">{t('login.heroBody')}</p>
        </div>
        <dl className="grid max-w-md grid-cols-3 gap-4 text-sm">
          <div>
            <dt className="text-[#93a3b5]">{t('login.cityLabel')}</dt>
            <dd className="mt-1 font-medium">{t('login.city')}</dd>
          </div>
          <div>
            <dt className="text-[#93a3b5]">{t('login.teamLabel')}</dt>
            <dd className="mt-1 font-medium">{t('login.team')}</dd>
          </div>
          <div>
            <dt className="text-[#93a3b5]">{t('login.currencyLabel')}</dt>
            <dd className="mt-1 font-medium">{t('login.currency')}</dd>
          </div>
        </dl>
      </section>
      <section className="flex min-w-0 items-center justify-center px-5 py-10">
        <div className="w-full min-w-0 max-w-md">
          <div className="mb-8 flex items-start justify-between gap-4">
            <div className="lg:hidden">
              <div className="text-xs tracking-[0.18em] text-[#a85822] uppercase">FieldOps</div>
              <h1 className="mt-2 text-2xl font-semibold">{t('login.mobileTitle')}</h1>
            </div>
            <LanguageSwitcher className="ml-auto shrink-0" />
          </div>
          <h2 className="text-2xl font-semibold">{t('login.title')}</h2>
          <p className="mt-2 text-sm text-muted-foreground">{t('login.subtitle')}</p>
          {!supabaseEnv.isConfigured ? (
            <div className="mt-6 rounded-lg border border-[#f0d7b4] bg-[#fff8ee] p-4 text-sm break-words" role="status">
              {t('login.missingEnv')}
            </div>
          ) : null}
          <form className="mt-6 space-y-4" onSubmit={form.handleSubmit(onSubmit)} noValidate>
            <div className="space-y-2">
              <Label htmlFor="email">{t('login.email')}</Label>
              <Input id="email" type="email" autoComplete="username" {...form.register('email')} />
              {form.formState.errors.email ? (
                <p className="text-sm text-destructive">{form.formState.errors.email.message}</p>
              ) : null}
            </div>
            <div className="space-y-2">
              <Label htmlFor="password">{t('login.password')}</Label>
              <Input id="password" type="password" autoComplete="current-password" {...form.register('password')} />
              {form.formState.errors.password ? (
                <p className="text-sm text-destructive">{form.formState.errors.password.message}</p>
              ) : null}
            </div>
            {formError ? (
              <p className="text-sm text-destructive" role="alert">
                {getErrorMessage(formError)}
              </p>
            ) : null}
            <Button type="submit" variant="copper" className="w-full" disabled={form.formState.isSubmitting || !supabaseEnv.isConfigured}>
              {form.formState.isSubmitting ? t('login.submitting') : t('login.submit')}
            </Button>
          </form>
          <div className="mt-8">
            <h3 className="text-sm font-medium">{t('login.demoTitle')}</h3>
            <p className="mt-1 text-xs text-muted-foreground">{t('login.demoPassword')}</p>
            <div className="mt-3 grid gap-2">
              {demoAccounts.map((account) => (
                <button
                  key={account.email}
                  type="button"
                  className="flex w-full flex-col items-start gap-1 rounded-md border bg-card px-3 py-2 text-left text-sm hover:bg-secondary sm:flex-row sm:items-center sm:justify-between"
                  onClick={() => {
                    form.setValue('email', account.email, { shouldValidate: true })
                    form.setValue('password', 'FieldOps#Demo1', { shouldValidate: true })
                  }}
                >
                  <span className="min-w-0">
                    <span className="block font-medium">{account.name}</span>
                    <span className="block text-xs break-all text-muted-foreground">{account.email}</span>
                  </span>
                  <span className="text-xs text-muted-foreground">{t(roleMessageKey[account.role])}</span>
                </button>
              ))}
            </div>
          </div>
        </div>
      </section>
    </div>
  )
}
