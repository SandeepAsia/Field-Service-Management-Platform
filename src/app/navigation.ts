import {
  Building2,
  CalendarClock,
  ClipboardList,
  FileSpreadsheet,
  FolderKanban,
  LayoutDashboard,
  Receipt,
  ScrollText,
  Shield,
  Wrench,
  type LucideIcon,
} from 'lucide-react'
import type { Capability } from '@/domain/permissions'
import type { MessageKey } from '@/lib/i18n/messages'

export type NavItem = {
  to: string
  labelKey: MessageKey
  icon: LucideIcon
  capability: Capability
  end?: boolean
}

export const navigation: NavItem[] = [
  { to: '/', labelKey: 'nav.overview', icon: LayoutDashboard, capability: 'dashboard.view', end: true },
  { to: '/customers', labelKey: 'nav.customers', icon: Building2, capability: 'customers.read' },
  { to: '/projects', labelKey: 'nav.projects', icon: FolderKanban, capability: 'projects.read' },
  { to: '/quotations', labelKey: 'nav.quotations', icon: FileSpreadsheet, capability: 'quotations.read' },
  { to: '/orders', labelKey: 'nav.orders', icon: ClipboardList, capability: 'orders.read' },
  { to: '/dispatch', labelKey: 'nav.dispatch', icon: CalendarClock, capability: 'dispatch.read' },
  { to: '/jobs', labelKey: 'nav.jobs', icon: Wrench, capability: 'jobs.readAssigned' },
  { to: '/billing', labelKey: 'nav.billing', icon: Receipt, capability: 'billing.read' },
  { to: '/admin/users', labelKey: 'nav.users', icon: Shield, capability: 'users.manage' },
  { to: '/admin/audit', labelKey: 'nav.audit', icon: ScrollText, capability: 'audit.read' },
]
