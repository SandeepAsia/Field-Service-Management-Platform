import { Button } from '@/components/ui/button'
import { useI18n } from '@/lib/i18n'
import { getErrorMessage } from '@/lib/supabase/errors'

export function QueryError({ error, onRetry }: { error: unknown; onRetry?: () => void }) {
  const { t } = useI18n()

  return (
    <div className="rounded-lg border border-[#f0c9c9] bg-[#fff6f6] px-5 py-4" role="alert">
      <h2 className="font-semibold text-[#8d2424]">{t('query.failed')}</h2>
      <p className="mt-1 text-sm text-[#8d2424]">{getErrorMessage(error)}</p>
      {onRetry ? (
        <Button className="mt-3" variant="outline" size="sm" onClick={onRetry}>
          {t('query.retry')}
        </Button>
      ) : null}
    </div>
  )
}
