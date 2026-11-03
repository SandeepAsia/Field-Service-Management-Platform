import { NavLink } from 'react-router'
import { navigation } from '@/app/navigation'
import { can, type AppRole } from '@/domain/permissions'
import { useI18n } from '@/lib/i18n'
import { cn } from '@/lib/utils'

export function Sidebar({
  role,
  onNavigate,
  className,
}: {
  role: AppRole
  onNavigate?: () => void
  className?: string
}) {
  const { t } = useI18n()
  const items = navigation.filter((item) => can(role, item.capability))

  return (
    <aside className={cn('flex h-full flex-col bg-[#142033] text-[#f4efe6]', className)}>
      <div className="px-5 pt-6 pb-4">
        <div className="text-xs tracking-[0.18em] text-[#d7b08a] uppercase">FieldOps</div>
        <div className="mt-1 text-lg font-semibold">Rheinland Technikdienst</div>
        <p className="mt-2 text-sm text-[#c5d0dc]">{t('shell.tagline')}</p>
      </div>
      <nav className="flex-1 space-y-1 px-3" aria-label={t('nav.aria')}>
        {items.map((item) => {
          const Icon = item.icon
          return (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.end}
              onClick={onNavigate}
              className={({ isActive }) =>
                cn(
                  'flex items-center gap-3 rounded-md px-3 py-2 text-sm text-[#d5dee8] hover:bg-white/10',
                  isActive && 'bg-white/10 text-white shadow-[inset_3px_0_0_#c46b2c]',
                )
              }
            >
              <Icon className="h-4 w-4 shrink-0" aria-hidden="true" />
              {t(item.labelKey)}
            </NavLink>
          )
        })}
      </nav>
      <div className="px-5 py-4 text-xs text-[#93a3b5]">{t('shell.footer')}</div>
    </aside>
  )
}
