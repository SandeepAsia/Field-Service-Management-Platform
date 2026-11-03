import type { PostgrestError } from '@supabase/supabase-js'
import { t } from '@/lib/i18n'
import type { MessageKey } from '@/lib/i18n/messages'

export class AppError extends Error {
  readonly code: string | undefined
  readonly i18nKey: MessageKey | undefined

  constructor(message: string, code?: string, i18nKey?: MessageKey) {
    super(message)
    this.name = 'AppError'
    this.code = code
    this.i18nKey = i18nKey
  }
}

export function toAppError(error: Pick<PostgrestError, 'message' | 'code'> | { message: string; code?: string }): AppError {
  const denied =
    error.code === '42501' ||
    /row-level security/i.test(error.message) ||
    /not authorized/i.test(error.message) ||
    /permission denied/i.test(error.message)

  if (denied) {
    return new AppError(t('errors.permission'), error.code, 'errors.permission')
  }
  if (/invalid login credentials/i.test(error.message)) {
    return new AppError(t('errors.invalidLogin'), error.code, 'errors.invalidLogin')
  }
  return new AppError(error.message, error.code)
}

export function getErrorMessage(error: unknown): string {
  if (error instanceof AppError && error.i18nKey) return t(error.i18nKey)
  if (error instanceof AppError || error instanceof Error) return error.message
  return t('errors.fallback')
}
