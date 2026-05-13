import * as React from 'react'

type ButtonProps = React.ButtonHTMLAttributes<HTMLButtonElement> & {
  loading?: boolean
  variant?: 'default' | 'outline' | 'secondary' | 'destructive'
}

export function Button({ loading, children, className = '', variant = 'default', ...props }: ButtonProps) {
  const variantClass = {
    default: 'bg-blue-600 text-white hover:bg-blue-700',
    outline: 'border border-slate-300 bg-white hover:bg-slate-100',
    secondary: 'bg-slate-200 text-slate-900 hover:bg-slate-300',
    destructive: 'bg-red-600 text-white hover:bg-red-700',
  }[variant]

  return (
    <button
      className={`inline-flex items-center justify-center rounded-md px-4 py-2 text-sm font-medium transition disabled:cursor-not-allowed disabled:opacity-60 ${variantClass} ${className}`}
      disabled={loading || props.disabled}
      {...props}
    >
      {loading ? '处理中...' : children}
    </button>
  )
}
