'use client'

import Link from 'next/link'
import { useMemo, useState } from 'react'
import { Button } from '@/components/ui/button'
import { OrderStatusBadge } from './order-status-badge'
import { OrderStatus, OrderType } from '@/lib/order'

type OrderRow = {
  id: string
  internal_order_no: string
  customer_name: string
  customer_po_no: string
  customer_project_no: string
  order_type: OrderType
  status: OrderStatus
  order_date: string
  total_amount: number
}

const mockData: OrderRow[] = [
  { id: '1', internal_order_no: 'SO-202605-0001', customer_name: '华南塑胶', customer_po_no: 'PO-001', customer_project_no: 'CP-100', order_type: 'mold', status: 'draft', order_date: '2026-05-01', total_amount: 128000 },
  { id: '2', internal_order_no: 'SO-202605-0002', customer_name: '东联电子', customer_po_no: 'PO-002', customer_project_no: 'CP-200', order_type: 'product', status: 'in_production', order_date: '2026-05-07', total_amount: 86000 },
]

export function OrderListPage() {
  const [search, setSearch] = useState('')
  const [status, setStatus] = useState('')
  const [orderType, setOrderType] = useState('')
  const [customer, setCustomer] = useState('')
  const [dateFrom, setDateFrom] = useState('')
  const [dateTo, setDateTo] = useState('')
  const [page, setPage] = useState(1)

  const filtered = useMemo(() => {
    return mockData.filter((o) => {
      const q = search.toLowerCase()
      const matchSearch = !search || [o.internal_order_no, o.customer_po_no, o.customer_project_no].some((x) => x.toLowerCase().includes(q))
      const matchStatus = !status || o.status === status
      const matchType = !orderType || o.order_type === orderType
      const matchCustomer = !customer || o.customer_name === customer
      const matchFrom = !dateFrom || o.order_date >= dateFrom
      const matchTo = !dateTo || o.order_date <= dateTo
      return matchSearch && matchStatus && matchType && matchCustomer && matchFrom && matchTo
    })
  }, [search, status, orderType, customer, dateFrom, dateTo])

  const pageSize = 10
  const totalPages = Math.max(1, Math.ceil(filtered.length / pageSize))
  const paged = filtered.slice((page - 1) * pageSize, page * pageSize)

  return (
    <div className="mx-auto max-w-7xl space-y-4 p-6">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-semibold">销售订单</h1>
        <Link href="/orders/new"><Button>新建订单</Button></Link>
      </div>
      <div className="grid grid-cols-1 gap-3 rounded-lg bg-white p-4 shadow sm:grid-cols-2 lg:grid-cols-6">
        <input className="rounded border p-2" placeholder="订单号/客户PO/客户项目号" value={search} onChange={(e) => setSearch(e.target.value)} />
        <select className="rounded border p-2" value={customer} onChange={(e) => setCustomer(e.target.value)}><option value="">全部客户</option><option>华南塑胶</option><option>东联电子</option></select>
        <select className="rounded border p-2" value={orderType} onChange={(e) => setOrderType(e.target.value)}><option value="">全部类型</option><option value="mold">模具</option><option value="product">产品</option><option value="part">零件</option></select>
        <select className="rounded border p-2" value={status} onChange={(e) => setStatus(e.target.value)}><option value="">全部状态</option><option value="draft">草稿</option><option value="in_production">生产中</option><option value="completed">已完成</option></select>
        <input type="date" className="rounded border p-2" value={dateFrom} onChange={(e) => setDateFrom(e.target.value)} />
        <input type="date" className="rounded border p-2" value={dateTo} onChange={(e) => setDateTo(e.target.value)} />
      </div>

      <div className="overflow-hidden rounded-lg bg-white shadow">
        <table className="min-w-full text-sm">
          <thead className="bg-slate-100 text-left"><tr><th className="p-3">内部订单号</th><th>客户</th><th>客户PO</th><th>客户项目号</th><th>类型</th><th>状态</th><th>日期</th><th>金额</th></tr></thead>
          <tbody>
            {paged.map((row) => (
              <tr key={row.id} className="border-t hover:bg-slate-50">
                <td className="p-3"><Link className="text-blue-600 hover:underline" href={`/orders/${row.id}`}>{row.internal_order_no}</Link></td>
                <td>{row.customer_name}</td><td>{row.customer_po_no}</td><td>{row.customer_project_no}</td><td>{row.order_type}</td>
                <td><OrderStatusBadge status={row.status} /></td><td>{row.order_date}</td><td>{row.total_amount.toLocaleString()}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <div className="flex items-center justify-end gap-2">
        <Button variant="outline" onClick={() => setPage((p) => Math.max(1, p - 1))}>上一页</Button>
        <span className="text-sm text-slate-600">{page} / {totalPages}</span>
        <Button variant="outline" onClick={() => setPage((p) => Math.min(totalPages, p + 1))}>下一页</Button>
      </div>
    </div>
  )
}
