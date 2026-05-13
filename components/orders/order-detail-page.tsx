'use client'

import { useState } from 'react'
import { Button } from '@/components/ui/button'
import { OrderStatusBadge } from './order-status-badge'

export function OrderDetailPage({ id }: { id: string }) {
  const [uploading, setUploading] = useState(false)
  const [changing, setChanging] = useState(false)
  const [error, setError] = useState('')

  const transition = async () => {
    try {
      setChanging(true)
      await new Promise((r) => setTimeout(r, 800))
    } catch {
      setError('状态流转失败，请稍后重试。')
    } finally {
      setChanging(false)
    }
  }

  return (
    <div className="mx-auto max-w-6xl space-y-4 p-6">
      <div className="flex items-center justify-between"><h1 className="text-2xl font-semibold">订单详情 #{id}</h1><div className="flex gap-2"><Button variant="outline">编辑订单</Button><Button loading={changing} onClick={transition}>流转到下一状态</Button></div></div>
      <div className="grid gap-4 md:grid-cols-3">
        <div className="rounded-lg bg-white p-4 shadow md:col-span-2">
          <h2 className="mb-3 font-semibold">基础信息</h2>
          <div className="grid grid-cols-2 gap-2 text-sm">
            <p>内部订单号：SO-202605-0001</p><p>客户：华南塑胶</p><p>项目号：PJ-001</p><p>类型：模具</p><p>金额：128000 CNY</p><p>数量：1</p>
          </div>
        </div>
        <div className="rounded-lg bg-white p-4 shadow"><h2 className="mb-2 font-semibold">订单状态</h2><OrderStatusBadge status="in_production" /></div>
      </div>

      <div className="rounded-lg bg-white p-4 shadow">
        <div className="mb-3 flex items-center justify-between"><h2 className="font-semibold">订单附件</h2><Button variant="outline" loading={uploading} onClick={async () => { setUploading(true); await new Promise((r) => setTimeout(r, 600)); setUploading(false) }}>上传附件</Button></div>
        <ul className="list-disc pl-5 text-sm"><li>报价单.pdf</li><li>图纸_v2.dwg</li></ul>
      </div>

      <div className="rounded-lg bg-white p-4 shadow">
        <h2 className="mb-3 font-semibold">操作日志</h2>
        <ul className="space-y-2 text-sm"><li>2026-05-10 09:20 销售A 创建订单</li><li>2026-05-11 15:08 销售经理B 状态变更：confirmed → in_production</li></ul>
      </div>
      {error && <div className="rounded border border-red-200 bg-red-50 p-3 text-sm text-red-700">{error}</div>}
    </div>
  )
}
