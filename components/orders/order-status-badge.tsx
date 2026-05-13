import { Badge } from '@/components/ui/badge'
import { OrderStatus, statusClassMap, statusLabelMap } from '@/lib/order'

export function OrderStatusBadge({ status }: { status: OrderStatus }) {
  return <Badge className={statusClassMap[status]}>{statusLabelMap[status]}</Badge>
}
