'use client'

import { useState } from 'react'
import { Button } from '@/components/ui/button'

type Errors = Partial<Record<'customer' | 'orderType' | 'currency' | 'amount' | 'quantity', string>>

export function OrderFormPage() {
  const [loadingAction, setLoadingAction] = useState<'draft' | 'confirm' | null>(null)
  const [errors, setErrors] = useState<Errors>({})
  const [form, setForm] = useState({ customer: '', orderType: '', projectNo: '', customerPoNo: '', customerProjectNo: '', currency: 'CNY', amount: '', quantity: '', material: '', shippingMethod: '', paymentTerm: '', remarks: '' })
  const [fileName, setFileName] = useState('')
  const [friendlyError, setFriendlyError] = useState('')

  const validate = () => {
    const next: Errors = {}
    if (!form.customer) next.customer = '请选择客户'
    if (!form.orderType) next.orderType = '请选择订单类型'
    if (!form.currency) next.currency = '请输入币种'
    if (!form.amount || Number.isNaN(Number(form.amount))) next.amount = '金额必须为数字'
    if (!form.quantity || Number.isNaN(Number(form.quantity))) next.quantity = '数量必须为数字'
    setErrors(next)
    return Object.keys(next).length === 0
  }

  const submit = async (mode: 'draft' | 'confirm') => {
    setFriendlyError('')
    if (!validate()) return
    try {
      setLoadingAction(mode)
      await new Promise((r) => setTimeout(r, 800))
      alert(mode === 'draft' ? '已保存草稿' : '订单已确认')
    } catch {
      setFriendlyError('提交失败，请稍后重试或联系管理员。')
    } finally {
      setLoadingAction(null)
    }
  }

  return (
    <div className="mx-auto max-w-5xl space-y-4 p-6">
      <h1 className="text-2xl font-semibold">新建销售订单</h1>
      <div className="grid gap-4 rounded-lg bg-white p-6 shadow md:grid-cols-2">
        <Field label="客户 *" error={errors.customer}><select className="w-full rounded border p-2" value={form.customer} onChange={(e) => setForm({ ...form, customer: e.target.value })}><option value="">请选择</option><option>华南塑胶</option></select></Field>
        <Field label="订单类型 *" error={errors.orderType}><select className="w-full rounded border p-2" value={form.orderType} onChange={(e) => setForm({ ...form, orderType: e.target.value })}><option value="">请选择</option><option value="mold">模具</option><option value="product">产品</option><option value="part">零件</option></select></Field>
        <Field label="项目编号"><input className="w-full rounded border p-2" value={form.projectNo} onChange={(e) => setForm({ ...form, projectNo: e.target.value })} /></Field>
        <Field label="客户订单编号"><input className="w-full rounded border p-2" value={form.customerPoNo} onChange={(e) => setForm({ ...form, customerPoNo: e.target.value })} /></Field>
        <Field label="客户项目编号"><input className="w-full rounded border p-2" value={form.customerProjectNo} onChange={(e) => setForm({ ...form, customerProjectNo: e.target.value })} /></Field>
        <Field label="币种 *" error={errors.currency}><input className="w-full rounded border p-2" value={form.currency} onChange={(e) => setForm({ ...form, currency: e.target.value.toUpperCase() })} /></Field>
        <Field label="金额 *" error={errors.amount}><input className="w-full rounded border p-2" value={form.amount} onChange={(e) => setForm({ ...form, amount: e.target.value })} /></Field>
        <Field label="数量 *" error={errors.quantity}><input className="w-full rounded border p-2" value={form.quantity} onChange={(e) => setForm({ ...form, quantity: e.target.value })} /></Field>
        <Field label="胶料"><select className="w-full rounded border p-2" value={form.material} onChange={(e) => setForm({ ...form, material: e.target.value })}><option value="">请选择</option><option>ABS</option></select></Field>
        <Field label="出货方式"><select className="w-full rounded border p-2" value={form.shippingMethod} onChange={(e) => setForm({ ...form, shippingMethod: e.target.value })}><option value="">请选择</option><option>EXW</option></select></Field>
        <Field label="付款方式"><select className="w-full rounded border p-2" value={form.paymentTerm} onChange={(e) => setForm({ ...form, paymentTerm: e.target.value })}><option value="">请选择</option><option>30%预付</option></select></Field>
        <Field label="上传附件"><input type="file" className="w-full rounded border p-2" onChange={(e) => setFileName(e.target.files?.[0]?.name || '')} />{fileName && <p className="mt-1 text-xs text-slate-500">已选择：{fileName}</p>}</Field>
      </div>
      <div className="rounded-lg bg-white p-4 shadow"><label className="mb-1 block text-sm font-medium">备注</label><textarea className="min-h-24 w-full rounded border p-2" value={form.remarks} onChange={(e) => setForm({ ...form, remarks: e.target.value })} /></div>
      {friendlyError && <div className="rounded border border-red-200 bg-red-50 p-3 text-sm text-red-700">{friendlyError}</div>}
      <div className="flex justify-end gap-2"><Button variant="outline" loading={loadingAction === 'draft'} onClick={() => submit('draft')}>保存草稿</Button><Button loading={loadingAction === 'confirm'} onClick={() => submit('confirm')}>确认订单</Button></div>
    </div>
  )
}

function Field({ label, error, children }: { label: string; error?: string; children: React.ReactNode }) {
  return <div><label className="mb-1 block text-sm font-medium">{label}</label>{children}{error && <p className="mt-1 text-xs text-red-600">{error}</p>}</div>
}
