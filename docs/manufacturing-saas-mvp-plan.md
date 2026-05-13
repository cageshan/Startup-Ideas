# 小型制造业内部 SaaS（阶段一：销售订单管理）开发方案

> 目标公司：10 人规模注塑模具公司  
> 开发策略：先做 Web 版 MVP，模块化架构，后续可平滑扩展财务、项目、技术报告、货运、售后、人事与权限安全。

---

## 1. 推荐项目目录结构

```txt
manufacturing-saas/
├─ apps/
│  └─ web/                                 # Next.js 前端（App Router）
│     ├─ src/
│     │  ├─ app/
│     │  │  ├─ (auth)/login/page.tsx
│     │  │  ├─ (dashboard)/dashboard/page.tsx
│     │  │  ├─ (dashboard)/orders/page.tsx
│     │  │  ├─ (dashboard)/orders/[id]/page.tsx
│     │  │  ├─ (dashboard)/customers/page.tsx
│     │  │  ├─ (dashboard)/users/page.tsx
│     │  │  ├─ (dashboard)/roles/page.tsx
│     │  │  └─ (dashboard)/audit-logs/page.tsx
│     │  ├─ components/                    # 通用 UI 组件（表格、表单、弹窗等）
│     │  ├─ modules/                       # 按业务模块拆分（前端）
│     │  │  ├─ auth/
│     │  │  ├─ users/
│     │  │  ├─ rbac/
│     │  │  ├─ customers/
│     │  │  ├─ orders/
│     │  │  ├─ dashboard/
│     │  │  └─ audit-logs/
│     │  ├─ lib/                           # 请求封装、权限工具、格式化工具
│     │  └─ styles/
│     └─ package.json
│
├─ services/
│  └─ api/                                 # NestJS（或 Express + TS）后端 API
│     ├─ src/
│     │  ├─ main.ts
│     │  ├─ common/
│     │  │  ├─ guards/                     # 鉴权、RBAC Guard
│     │  │  ├─ decorators/                 # @CurrentUser、@RequirePermission
│     │  │  ├─ interceptors/               # 审计日志拦截器
│     │  │  ├─ filters/                    # 全局异常处理
│     │  │  ├─ pipes/                      # 输入校验
│     │  │  └─ utils/
│     │  ├─ config/
│     │  ├─ database/
│     │  │  ├─ prisma/                     # Prisma schema / migrations（推荐）
│     │  │  └─ seeds/
│     │  └─ modules/                       # 按业务模块拆分（后端）
│     │     ├─ auth/
│     │     ├─ users/
│     │     ├─ rbac/
│     │     ├─ customers/
│     │     ├─ orders/
│     │     ├─ attachments/
│     │     ├─ dashboard/
│     │     └─ audit-logs/
│     └─ package.json
│
├─ packages/
│  ├─ shared-types/                        # 前后端共享 DTO、枚举、类型
│  ├─ ui/                                  # 设计系统组件（可选）
│  └─ eslint-config/
│
├─ infra/
│  ├─ docker/
│  │  ├─ docker-compose.yml                # web + api + postgres + minio
│  │  └─ postgres-init/
│  └─ scripts/
│
├─ docs/
│  ├─ architecture.md
│  ├─ api-spec.md
│  └─ rbac-matrix.md
│
└─ README.md
```

**架构建议**
- 前后端分离，API-first。
- 所有业务模块按“controller/service/repository/dto/policy”组织，便于扩展。
- 文件存储建议用 S3 兼容对象存储（本地可用 MinIO），附件元数据入库。

---

## 2. 数据库表结构设计（PostgreSQL）

> 统一约束：核心表必须包含：`created_at`, `updated_at`, `created_by`, `updated_by`, `deleted_at`, `deleted_by`。  
> 核心业务数据不物理删除，使用 soft delete（`deleted_at is null` 代表有效数据）。

### 2.1 用户与权限（RBAC）

#### `users`
- `id` (uuid, pk)
- `username` (varchar, unique)
- `email` (varchar, unique, nullable)
- `password_hash` (varchar)
- `full_name` (varchar)
- `is_active` (boolean, default true)
- `last_login_at` (timestamptz, nullable)
- 审计字段 + soft delete 字段

#### `roles`
- `id` (uuid, pk)
- `code` (varchar, unique) 例如 `admin`, `sales_manager`, `sales`
- `name` (varchar)
- `description` (text, nullable)
- 审计字段 + soft delete

#### `permissions`
- `id` (uuid, pk)
- `code` (varchar, unique) 例如 `orders.read`, `orders.create`
- `name` (varchar)
- `module` (varchar) 例如 `orders`, `customers`
- `action` (varchar) 例如 `read`, `create`, `update`, `approve`

#### `user_roles`
- `id` (uuid, pk)
- `user_id` (fk -> users)
- `role_id` (fk -> roles)
- `assigned_at` (timestamptz)
- `assigned_by` (uuid)
- unique(`user_id`, `role_id`)

#### `role_permissions`
- `id` (uuid, pk)
- `role_id` (fk -> roles)
- `permission_id` (fk -> permissions)
- unique(`role_id`, `permission_id`)

### 2.2 客户与联系人

#### `customers`
- `id` (uuid, pk)
- `customer_code` (varchar, unique)
- `name` (varchar)
- `short_name` (varchar, nullable)
- `industry` (varchar, nullable)
- `country` (varchar, nullable)
- `address` (text, nullable)
- `tax_no` (varchar, nullable)
- `payment_terms` (varchar, nullable)
- `credit_limit` (numeric(14,2), nullable)
- `status` (varchar, default `active`)
- 审计字段 + soft delete

#### `customer_contacts`
- `id` (uuid, pk)
- `customer_id` (fk -> customers)
- `name` (varchar)
- `title` (varchar, nullable)
- `phone` (varchar, nullable)
- `email` (varchar, nullable)
- `is_primary` (boolean, default false)
- `remark` (text, nullable)
- 审计字段 + soft delete

### 2.3 销售订单

#### `sales_orders`
- `id` (uuid, pk)
- `order_no` (varchar, unique) 例如 `SO-202605-0001`
- `customer_id` (fk -> customers)
- `contact_id` (fk -> customer_contacts, nullable)
- `order_date` (date)
- `currency` (varchar(3), default `CNY`)
- `total_amount` (numeric(14,2))
- `tax_amount` (numeric(14,2), default 0)
- `status` (varchar)  
  枚举：`draft`, `submitted`, `approved`, `in_production`, `shipped`, `completed`, `cancelled`
- `source` (varchar, nullable) e.g. email/phone/wechat
- `sales_owner_id` (fk -> users)
- `remark` (text, nullable)
- 审计字段 + soft delete

#### `sales_order_items`
- `id` (uuid, pk)
- `order_id` (fk -> sales_orders)
- `line_no` (int)
- `product_name` (varchar)
- `product_code` (varchar, nullable)
- `specification` (text, nullable)
- `quantity` (numeric(14,3))
- `unit_price` (numeric(14,2))
- `line_total` (numeric(14,2))
- `delivery_date` (date, nullable)
- 审计字段 + soft delete

#### `sales_order_status_histories`
- `id` (uuid, pk)
- `order_id` (fk -> sales_orders)
- `from_status` (varchar)
- `to_status` (varchar)
- `changed_by` (uuid)
- `changed_at` (timestamptz)
- `reason` (text, nullable)

### 2.4 附件与审计

#### `order_attachments`
- `id` (uuid, pk)
- `order_id` (fk -> sales_orders)
- `file_name` (varchar)
- `file_type` (varchar) 例如 `quotation`, `drawing`, `contract`, `other`
- `mime_type` (varchar)
- `file_size` (bigint)
- `storage_bucket` (varchar)
- `storage_key` (varchar)
- `uploaded_by` (uuid)
- `uploaded_at` (timestamptz)
- 审计字段 + soft delete

#### `audit_logs`
- `id` (uuid, pk)
- `actor_id` (uuid, nullable)
- `actor_name` (varchar, nullable)
- `module` (varchar) e.g. `orders`
- `action` (varchar) e.g. `create`, `update`, `change_status`, `upload_attachment`
- `entity_type` (varchar) e.g. `sales_order`
- `entity_id` (uuid, nullable)
- `request_id` (varchar, nullable)
- `ip` (inet, nullable)
- `user_agent` (text, nullable)
- `before_data` (jsonb, nullable)
- `after_data` (jsonb, nullable)
- `created_at` (timestamptz)

**索引建议**
- 订单：`order_no`, `customer_id`, `status`, `order_date`, `sales_owner_id`, `deleted_at`
- 日志：`module`, `action`, `entity_type`, `entity_id`, `created_at`
- 联系人：`customer_id`, `is_primary`

---

## 3. 各模块开发顺序（阶段一）

1. **基础设施与脚手架**
   - Next.js + API 服务 + PostgreSQL + ORM + 认证框架 + 日志框架
2. **认证与授权基线**
   - 登录、JWT/Session、RBAC 权限中间件、全局权限校验装饰器
3. **用户与角色权限管理**
   - 用户管理、角色管理、权限分配
4. **客户与联系人管理**
   - 客户档案与联系人维护
5. **销售订单主流程**
   - 订单 CRUD、明细行、状态流转
6. **订单附件上传**
   - 文件上传、下载、绑定订单、附件元数据
7. **订单搜索筛选与列表体验优化**
   - 多条件筛选、分页排序、导出（可放 1.1）
8. **仪表盘统计**
   - 基础指标与趋势图
9. **审计日志模块**
   - 关键操作记录、查询与追溯
10. **集成测试、UAT、上线准备**

---

## 4. 每个模块主要页面

### 4.1 登录
- `/login` 登录页

### 4.2 用户管理
- `/users` 用户列表（搜索、启停用）
- `/users/new` 新建用户
- `/users/:id` 用户详情（基础信息、角色绑定）

### 4.3 角色权限管理
- `/roles` 角色列表
- `/roles/new` 新建角色
- `/roles/:id` 角色详情（权限勾选矩阵）

### 4.4 客户管理
- `/customers` 客户列表
- `/customers/new` 新建客户
- `/customers/:id` 客户详情（含联系人 Tab）

### 4.5 联系人管理（嵌入客户）
- 客户详情页内：联系人列表、新增/编辑弹窗

### 4.6 销售订单管理
- `/orders` 订单列表（筛选 + 分页 + 状态标签）
- `/orders/new` 新建订单
- `/orders/:id` 订单详情（基本信息、明细、附件、状态流转记录）
- `/orders/:id/edit` 编辑订单（按状态限制）

### 4.7 仪表盘
- `/dashboard` 
  - 当月订单金额
  - 订单数量
  - 各状态分布
  - Top 客户

### 4.8 审计日志
- `/audit-logs` 日志列表（模块、操作人、时间范围筛选）
- `/audit-logs/:id` 日志详情（前后变更对比）

---

## 5. 每个模块 API 接口清单（MVP）

> 前缀：`/api/v1`，所有接口默认要求登录；除登录外全部做权限校验与服务端校验。

### 5.1 认证
- `POST /auth/login`
- `POST /auth/logout`
- `GET /auth/me`
- `POST /auth/refresh`（若用 JWT 刷新）

### 5.2 用户
- `GET /users`
- `POST /users`
- `GET /users/:id`
- `PATCH /users/:id`
- `PATCH /users/:id/status`
- `POST /users/:id/roles`（覆盖式或增量式）

### 5.3 角色与权限
- `GET /roles`
- `POST /roles`
- `GET /roles/:id`
- `PATCH /roles/:id`
- `POST /roles/:id/permissions`
- `GET /permissions`

### 5.4 客户
- `GET /customers`
- `POST /customers`
- `GET /customers/:id`
- `PATCH /customers/:id`
- `DELETE /customers/:id`（soft delete）

### 5.5 客户联系人
- `GET /customers/:customerId/contacts`
- `POST /customers/:customerId/contacts`
- `GET /customers/:customerId/contacts/:id`
- `PATCH /customers/:customerId/contacts/:id`
- `DELETE /customers/:customerId/contacts/:id`（soft delete）

### 5.6 销售订单
- `GET /orders`
- `POST /orders`
- `GET /orders/:id`
- `PATCH /orders/:id`
- `DELETE /orders/:id`（soft delete）
- `POST /orders/:id/submit`
- `POST /orders/:id/approve`
- `POST /orders/:id/start-production`
- `POST /orders/:id/ship`
- `POST /orders/:id/complete`
- `POST /orders/:id/cancel`

### 5.7 订单附件
- `POST /orders/:id/attachments`（multipart/form-data）
- `GET /orders/:id/attachments`
- `GET /orders/:id/attachments/:attachmentId/download`
- `DELETE /orders/:id/attachments/:attachmentId`（soft delete）

### 5.8 仪表盘
- `GET /dashboard/summary`
- `GET /dashboard/order-trends`
- `GET /dashboard/order-status-distribution`
- `GET /dashboard/top-customers`

### 5.9 审计日志
- `GET /audit-logs`
- `GET /audit-logs/:id`

---

## 6. 权限设计（RBAC）

### 6.1 建议角色
- `super_admin`：系统超管
- `sales_manager`：销售经理
- `sales`：销售
- `finance_viewer`（预留）：财务查看
- `ops_viewer`（预留）：运营/管理层只读

### 6.2 权限编码规范
- `{module}.{action}`，例如：
  - `users.read`, `users.create`, `users.update`, `users.assign_roles`
  - `roles.read`, `roles.create`, `roles.update`, `roles.assign_permissions`
  - `customers.read`, `customers.create`, `customers.update`, `customers.delete`
  - `orders.read`, `orders.create`, `orders.update`, `orders.delete`
  - `orders.submit`, `orders.approve`, `orders.ship`, `orders.complete`, `orders.cancel`
  - `attachments.upload`, `attachments.read`, `attachments.delete`
  - `dashboard.read`
  - `audit_logs.read`

### 6.3 角色权限矩阵（MVP）
- `super_admin`：全权限
- `sales_manager`：
  - 用户只读
  - 角色只读
  - 客户/联系人增删改查
  - 订单增删改查 + 状态审批与流转
  - 附件上传/查看/删除
  - 仪表盘查看
  - 审计日志查看
- `sales`：
  - 客户/联系人增查改（可限制删除）
  - 订单增查改（仅本人负责订单）
  - 可提交订单，不可审批
  - 附件上传与查看（仅相关订单）
  - 仪表盘查看（个人/团队受限）

### 6.4 数据权限（建议）
- MVP 可先实现“全公司级 + 订单负责人级”两层：
  - 销售经理看全部订单
  - 销售仅看自己负责订单
- 后续扩展组织架构后再细化部门/区域数据权限。

---

## 7. 测试计划

### 7.1 测试分层
1. **单元测试（后端）**
   - Service 层业务规则（状态机、金额计算、soft delete）
   - 权限判断函数
2. **集成测试（后端 API）**
   - 鉴权流程、RBAC 校验
   - DTO 校验、异常码
   - 数据库事务一致性
3. **前端组件与页面测试**
   - 关键表单校验
   - 列表筛选、分页交互
4. **E2E 测试（Playwright/Cypress）**
   - 登录 -> 新建客户 -> 新建订单 -> 上传附件 -> 提交审批 -> 查看日志

### 7.2 核心测试用例（示例）
- 未登录访问 `/orders` 返回 401
- 无 `orders.approve` 权限调用审批接口返回 403
- 订单从 `draft` 可提交到 `submitted`，不可直接到 `shipped`
- 删除订单后数据库仍保留记录，`deleted_at` 不为空
- 上传附件时必须带 `file_type`，并自动记录 `uploaded_by/uploaded_at`
- 修改订单金额写入 `audit_logs.before_data/after_data`

### 7.3 非功能测试
- 性能：订单列表 1 万条数据分页查询 < 500ms（有索引前提）
- 安全：
  - SQL 注入/常见 XSS 基础防护
  - 密码哈希（Argon2/Bcrypt）
  - 登录失败次数限制（可选）
- 备份恢复：PostgreSQL 每日备份，附件对象存储生命周期策略

### 7.4 上线验收（UAT）
- 销售、销售经理、管理员三类角色各走一遍完整流程
- 用真实历史 Excel 数据抽样导入校验
- 审计日志可完整追溯关键动作

---

## 补充建议（落地要点）
- **Excel 迁移策略**：先定义导入模板（客户、订单），做一次性清洗脚本。
- **状态机显式化**：将订单状态流转写成配置（可测试、可扩展）。
- **审计日志标准化**：统一记录模块、动作、实体、前后变更、操作者。
- **MVP 周期建议**：4~6 周（1~2 名前后端 + 1 测试/兼职产品）。

