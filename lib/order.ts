export type OrderStatus =
  | 'draft'
  | 'confirmed'
  | 'invoice_created'
  | 'deposit_received'
  | 'in_production'
  | 'ready_to_ship'
  | 'finance_hold'
  | 'shipped'
  | 'completed'
  | 'cancelled'

export type OrderType = 'mold' | 'product' | 'part'

export const statusLabelMap: Record<OrderStatus, string> = {
  draft: '草稿',
  confirmed: '已确认',
  invoice_created: '已开票',
  deposit_received: '已收定金',
  in_production: '生产中',
  ready_to_ship: '待出货',
  finance_hold: '财务冻结',
  shipped: '已出货',
  completed: '已完成',
  cancelled: '已取消',
}

export const statusClassMap: Record<OrderStatus, string> = {
  draft: 'bg-slate-100 text-slate-700',
  confirmed: 'bg-blue-100 text-blue-700',
  invoice_created: 'bg-indigo-100 text-indigo-700',
  deposit_received: 'bg-cyan-100 text-cyan-700',
  in_production: 'bg-amber-100 text-amber-700',
  ready_to_ship: 'bg-purple-100 text-purple-700',
  finance_hold: 'bg-red-100 text-red-700',
  shipped: 'bg-emerald-100 text-emerald-700',
  completed: 'bg-green-100 text-green-700',
  cancelled: 'bg-rose-100 text-rose-700',
}
