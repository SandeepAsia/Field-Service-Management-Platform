import { useMemo, useState, type ReactNode } from 'react'
import { EmptyState } from '@/components/feedback/empty-state'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Skeleton } from '@/components/ui/skeleton'
import { useI18n } from '@/lib/i18n'

export type DataColumn<T> = {
  id: string
  header: string
  cell: (row: T) => ReactNode
  searchValue?: (row: T) => string
}

export function DataTable<T>({
  rows,
  columns,
  getRowId,
  searchPlaceholder,
  emptyTitle,
  emptyDescription,
  isLoading = false,
  pageSize = 8,
}: {
  rows: T[]
  columns: DataColumn<T>[]
  getRowId: (row: T) => string
  searchPlaceholder: string
  emptyTitle: string
  emptyDescription: string
  isLoading?: boolean
  pageSize?: number
}) {
  const { locale, t } = useI18n()
  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const searchLocale = locale === 'de' ? 'de-DE' : 'en-GB'
  const query = search.trim().toLocaleLowerCase(searchLocale)

  const filtered = useMemo(() => {
    if (!query) return rows
    return rows.filter((row) =>
      columns.some((column) => column.searchValue?.(row).toLocaleLowerCase(searchLocale).includes(query)),
    )
  }, [columns, query, rows, searchLocale])

  const pageCount = Math.max(1, Math.ceil(filtered.length / pageSize))
  const currentPage = Math.min(page, pageCount)
  const visible = filtered.slice((currentPage - 1) * pageSize, currentPage * pageSize)

  return (
    <div className="space-y-4">
      <Input
        value={search}
        onChange={(event) => {
          setSearch(event.target.value)
          setPage(1)
        }}
        placeholder={searchPlaceholder}
        aria-label={searchPlaceholder}
        className="max-w-sm"
      />
      <div className="overflow-hidden rounded-lg border bg-card">
        <div className="overflow-x-auto">
          <table className="w-full min-w-[720px] border-collapse text-sm">
            <thead className="bg-secondary/70 text-left text-muted-foreground">
              <tr>
                {columns.map((column) => (
                  <th key={column.id} className="px-4 py-3 font-medium">
                    {column.header}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {isLoading
                ? Array.from({ length: 4 }, (_, index) => (
                    <tr key={index} className="border-t">
                      {columns.map((column) => (
                        <td key={column.id} className="px-4 py-3">
                          <Skeleton className="h-4 w-28" />
                        </td>
                      ))}
                    </tr>
                  ))
                : visible.map((row) => (
                    <tr key={getRowId(row)} className="border-t">
                      {columns.map((column) => (
                        <td key={column.id} className="px-4 py-3 align-middle">
                          {column.cell(row)}
                        </td>
                      ))}
                    </tr>
                  ))}
            </tbody>
          </table>
        </div>
        {!isLoading && filtered.length === 0 ? (
          <div className="border-t p-4">
            <EmptyState title={emptyTitle} description={emptyDescription} />
          </div>
        ) : null}
      </div>
      <div className="flex items-center justify-between text-sm text-muted-foreground">
        <span>
          {t(filtered.length === 1 ? 'table.entryOne' : 'table.entryMany', { count: filtered.length })}
        </span>
        <div className="flex items-center gap-2">
          <Button variant="outline" size="sm" disabled={currentPage <= 1} onClick={() => setPage(currentPage - 1)}>
            {t('table.previous')}
          </Button>
          <span>{t('table.page', { current: currentPage, total: pageCount })}</span>
          <Button
            variant="outline"
            size="sm"
            disabled={currentPage >= pageCount}
            onClick={() => setPage(currentPage + 1)}
          >
            {t('table.next')}
          </Button>
        </div>
      </div>
    </div>
  )
}
