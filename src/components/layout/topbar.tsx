import { LogOut, Menu } from 'lucide-react'
import { Button } from '@/components/ui/button'
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu'
import { LanguageSwitcher } from '@/components/layout/language-switcher'
import type { AppRole } from '@/domain/permissions'
import { formatLongDate } from '@/lib/format/date'
import { roleMessageKey, useI18n } from '@/lib/i18n'

export function Topbar({
  name,
  role,
  onMenu,
  onSignOut,
}: {
  name: string
  role: AppRole
  onMenu: () => void
  onSignOut: () => void
}) {
  const { t } = useI18n()
  const initials = name
    .split(' ')
    .slice(0, 2)
    .map((part) => part[0] ?? '')
    .join('')
    .toUpperCase()

  return (
    <header className="flex items-center justify-between gap-3 border-b bg-card/80 px-4 py-3 backdrop-blur md:px-6">
      <div className="flex items-center gap-3">
        <Button variant="outline" size="icon" className="lg:hidden" onClick={onMenu} aria-label={t('shell.openNav')}>
          <Menu className="h-4 w-4" />
        </Button>
        <div>
          <div className="text-sm font-medium">{formatLongDate()}</div>
          <div className="text-xs text-muted-foreground">Europe/Berlin</div>
        </div>
      </div>
      <div className="flex items-center gap-3">
        <LanguageSwitcher />
        <DropdownMenu>
        <DropdownMenuTrigger asChild>
          <button
            type="button"
            className="flex items-center gap-3 rounded-md px-2 py-1 text-left hover:bg-secondary focus-visible:ring-2 focus-visible:ring-ring"
          >
            <span className="grid h-9 w-9 place-items-center rounded-full bg-[#172033] text-xs font-medium text-white">
              {initials}
            </span>
            <span className="hidden sm:block">
              <span className="block text-sm font-medium">{name}</span>
              <span className="block text-xs text-muted-foreground">{t(roleMessageKey[role])}</span>
            </span>
          </button>
        </DropdownMenuTrigger>
        <DropdownMenuContent>
          <DropdownMenuItem onSelect={() => void onSignOut()}>
            <LogOut className="mr-2 h-4 w-4" />
            {t('shell.signOut')}
          </DropdownMenuItem>
        </DropdownMenuContent>
        </DropdownMenu>
      </div>
    </header>
  )
}
