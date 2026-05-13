BEGIN;

-- Extensions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =========================================================
-- 1) users
-- 用途：系统用户（登录账号、人员基础信息）
-- =========================================================
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username VARCHAR(50) NOT NULL UNIQUE,
  email VARCHAR(120) UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(100) NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  last_login_at TIMESTAMPTZ,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID
);

COMMENT ON TABLE users IS '系统用户表';

-- =========================================================
-- 2) roles
-- 用途：RBAC角色定义
-- =========================================================
CREATE TABLE IF NOT EXISTS roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(50) NOT NULL UNIQUE,
  name VARCHAR(100) NOT NULL,
  description TEXT,
  is_system BOOLEAN NOT NULL DEFAULT FALSE,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID
);

COMMENT ON TABLE roles IS '角色定义表';

-- =========================================================
-- 3) permissions
-- 用途：RBAC权限点
-- =========================================================
CREATE TABLE IF NOT EXISTS permissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(100) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  module VARCHAR(50) NOT NULL,
  action VARCHAR(50) NOT NULL,
  description TEXT
);

COMMENT ON TABLE permissions IS '权限点定义表';

-- =========================================================
-- 4) role_permissions
-- 用途：角色与权限关联
-- =========================================================
CREATE TABLE IF NOT EXISTS role_permissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  role_id UUID NOT NULL,
  permission_id UUID NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by UUID,
  UNIQUE (role_id, permission_id)
);

COMMENT ON TABLE role_permissions IS '角色权限关联表';

-- =========================================================
-- 5) user_roles
-- 用途：用户与角色关联
-- =========================================================
CREATE TABLE IF NOT EXISTS user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  role_id UUID NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by UUID,
  UNIQUE (user_id, role_id)
);

COMMENT ON TABLE user_roles IS '用户角色关联表';

-- =========================================================
-- 6) customers
-- 用途：客户主数据
-- =========================================================
CREATE TABLE IF NOT EXISTS customers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_code VARCHAR(50) NOT NULL UNIQUE,
  name VARCHAR(200) NOT NULL,
  short_name VARCHAR(100),
  country VARCHAR(60),
  address TEXT,
  tax_no VARCHAR(80),
  phone VARCHAR(40),
  email VARCHAR(120),
  status VARCHAR(20) NOT NULL DEFAULT 'active',

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID,

  CONSTRAINT chk_customers_status CHECK (status IN ('active','inactive'))
);

COMMENT ON TABLE customers IS '客户主表';

-- =========================================================
-- 7) customer_contacts
-- 用途：客户联系人
-- =========================================================
CREATE TABLE IF NOT EXISTS customer_contacts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL,
  name VARCHAR(100) NOT NULL,
  title VARCHAR(100),
  phone VARCHAR(40),
  email VARCHAR(120),
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  remarks TEXT,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID
);

COMMENT ON TABLE customer_contacts IS '客户联系人表';

-- =========================================================
-- 10) materials
-- 用途：物料/材质主数据（订单可引用）
-- =========================================================
CREATE TABLE IF NOT EXISTS materials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  material_code VARCHAR(50) NOT NULL UNIQUE,
  material_name VARCHAR(120) NOT NULL,
  category VARCHAR(60),
  spec TEXT,
  status VARCHAR(20) NOT NULL DEFAULT 'active',

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID,

  CONSTRAINT chk_materials_status CHECK (status IN ('active','inactive'))
);

COMMENT ON TABLE materials IS '物料主数据表';

-- =========================================================
-- 11) payment_terms
-- 用途：付款方式主数据
-- =========================================================
CREATE TABLE IF NOT EXISTS payment_terms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(50) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  description TEXT,
  days_due INT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID
);

COMMENT ON TABLE payment_terms IS '付款条件主数据表';

-- =========================================================
-- 12) shipping_methods
-- 用途：出货方式主数据
-- =========================================================
CREATE TABLE IF NOT EXISTS shipping_methods (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(50) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  description TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID
);

COMMENT ON TABLE shipping_methods IS '出货方式主数据表';

-- =========================================================
-- 8) sales_orders
-- 用途：销售订单主表（阶段一核心）
-- =========================================================
CREATE TABLE IF NOT EXISTS sales_orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  internal_order_no VARCHAR(60) NOT NULL UNIQUE,
  project_no VARCHAR(60),
  customer_id UUID NOT NULL,
  customer_po_no VARCHAR(80),
  customer_project_no VARCHAR(80),
  order_type VARCHAR(20) NOT NULL,
  currency CHAR(3) NOT NULL DEFAULT 'CNY',
  total_amount NUMERIC(16,2) NOT NULL DEFAULT 0,
  quantity NUMERIC(16,3) NOT NULL DEFAULT 0,
  material_id UUID,
  shipping_method_id UUID,
  payment_term_id UUID,
  status VARCHAR(30) NOT NULL DEFAULT 'draft',
  order_date DATE NOT NULL DEFAULT CURRENT_DATE,
  sales_owner_id UUID,
  remarks TEXT,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID,

  CONSTRAINT chk_sales_orders_order_type CHECK (order_type IN ('mold','product','part')),
  CONSTRAINT chk_sales_orders_status CHECK (status IN (
    'draft','confirmed','invoice_created','deposit_received','in_production',
    'ready_to_ship','finance_hold','shipped','completed','cancelled'
  )),
  CONSTRAINT chk_sales_orders_amount_non_negative CHECK (total_amount >= 0),
  CONSTRAINT chk_sales_orders_qty_non_negative CHECK (quantity >= 0)
);

COMMENT ON TABLE sales_orders IS '销售订单主表';

-- =========================================================
-- 9) order_items
-- 用途：订单明细行
-- =========================================================
CREATE TABLE IF NOT EXISTS order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL,
  line_no INT NOT NULL,
  product_code VARCHAR(80),
  product_name VARCHAR(200) NOT NULL,
  specification TEXT,
  material_id UUID,
  quantity NUMERIC(16,3) NOT NULL DEFAULT 0,
  unit_price NUMERIC(16,2) NOT NULL DEFAULT 0,
  line_amount NUMERIC(16,2) NOT NULL DEFAULT 0,
  delivery_date DATE,
  remarks TEXT,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID,

  CONSTRAINT uq_order_items_line UNIQUE (order_id, line_no),
  CONSTRAINT chk_order_items_qty_non_negative CHECK (quantity >= 0),
  CONSTRAINT chk_order_items_price_non_negative CHECK (unit_price >= 0),
  CONSTRAINT chk_order_items_amount_non_negative CHECK (line_amount >= 0)
);

COMMENT ON TABLE order_items IS '销售订单明细表';

-- =========================================================
-- 13) attachments
-- 用途：订单附件元数据（文件与订单绑定）
-- =========================================================
CREATE TABLE IF NOT EXISTS attachments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL,
  file_name VARCHAR(255) NOT NULL,
  file_type VARCHAR(50) NOT NULL,
  mime_type VARCHAR(120) NOT NULL,
  file_size BIGINT NOT NULL,
  storage_bucket VARCHAR(100) NOT NULL,
  storage_key VARCHAR(500) NOT NULL,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  uploaded_by UUID NOT NULL,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID,

  CONSTRAINT chk_attachments_file_size CHECK (file_size >= 0)
);

COMMENT ON TABLE attachments IS '订单附件元数据表';

-- =========================================================
-- 14) order_status_logs
-- 用途：订单状态流转日志
-- =========================================================
CREATE TABLE IF NOT EXISTS order_status_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL,
  from_status VARCHAR(30),
  to_status VARCHAR(30) NOT NULL,
  changed_by UUID NOT NULL,
  changed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  reason TEXT,

  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  created_by UUID,
  updated_by UUID,

  CONSTRAINT chk_order_status_logs_to_status CHECK (to_status IN (
    'draft','confirmed','invoice_created','deposit_received','in_production',
    'ready_to_ship','finance_hold','shipped','completed','cancelled'
  ))
);

COMMENT ON TABLE order_status_logs IS '订单状态流转日志';

-- =========================================================
-- 15) audit_logs
-- 用途：重要操作审计日志
-- =========================================================
CREATE TABLE IF NOT EXISTS audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID,
  actor_name VARCHAR(120),
  module VARCHAR(60) NOT NULL,
  action VARCHAR(60) NOT NULL,
  entity_type VARCHAR(80) NOT NULL,
  entity_id UUID,
  request_id VARCHAR(100),
  ip INET,
  user_agent TEXT,
  before_data JSONB,
  after_data JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE audit_logs IS '系统审计日志表';

-- =======================
-- Foreign keys
-- =======================
ALTER TABLE users
  ADD CONSTRAINT fk_users_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_users_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE roles
  ADD CONSTRAINT fk_roles_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_roles_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE role_permissions
  ADD CONSTRAINT fk_role_permissions_role FOREIGN KEY (role_id) REFERENCES roles(id),
  ADD CONSTRAINT fk_role_permissions_permission FOREIGN KEY (permission_id) REFERENCES permissions(id),
  ADD CONSTRAINT fk_role_permissions_created_by FOREIGN KEY (created_by) REFERENCES users(id);

ALTER TABLE user_roles
  ADD CONSTRAINT fk_user_roles_user FOREIGN KEY (user_id) REFERENCES users(id),
  ADD CONSTRAINT fk_user_roles_role FOREIGN KEY (role_id) REFERENCES roles(id),
  ADD CONSTRAINT fk_user_roles_created_by FOREIGN KEY (created_by) REFERENCES users(id);

ALTER TABLE customers
  ADD CONSTRAINT fk_customers_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_customers_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE customer_contacts
  ADD CONSTRAINT fk_customer_contacts_customer FOREIGN KEY (customer_id) REFERENCES customers(id),
  ADD CONSTRAINT fk_customer_contacts_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_customer_contacts_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE materials
  ADD CONSTRAINT fk_materials_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_materials_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE payment_terms
  ADD CONSTRAINT fk_payment_terms_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_payment_terms_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE shipping_methods
  ADD CONSTRAINT fk_shipping_methods_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_shipping_methods_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE sales_orders
  ADD CONSTRAINT fk_sales_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(id),
  ADD CONSTRAINT fk_sales_orders_material FOREIGN KEY (material_id) REFERENCES materials(id),
  ADD CONSTRAINT fk_sales_orders_shipping_method FOREIGN KEY (shipping_method_id) REFERENCES shipping_methods(id),
  ADD CONSTRAINT fk_sales_orders_payment_term FOREIGN KEY (payment_term_id) REFERENCES payment_terms(id),
  ADD CONSTRAINT fk_sales_orders_sales_owner FOREIGN KEY (sales_owner_id) REFERENCES users(id),
  ADD CONSTRAINT fk_sales_orders_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_sales_orders_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE order_items
  ADD CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES sales_orders(id),
  ADD CONSTRAINT fk_order_items_material FOREIGN KEY (material_id) REFERENCES materials(id),
  ADD CONSTRAINT fk_order_items_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_order_items_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE attachments
  ADD CONSTRAINT fk_attachments_order FOREIGN KEY (order_id) REFERENCES sales_orders(id),
  ADD CONSTRAINT fk_attachments_uploaded_by FOREIGN KEY (uploaded_by) REFERENCES users(id),
  ADD CONSTRAINT fk_attachments_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_attachments_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE order_status_logs
  ADD CONSTRAINT fk_order_status_logs_order FOREIGN KEY (order_id) REFERENCES sales_orders(id),
  ADD CONSTRAINT fk_order_status_logs_changed_by FOREIGN KEY (changed_by) REFERENCES users(id),
  ADD CONSTRAINT fk_order_status_logs_created_by FOREIGN KEY (created_by) REFERENCES users(id),
  ADD CONSTRAINT fk_order_status_logs_updated_by FOREIGN KEY (updated_by) REFERENCES users(id);

ALTER TABLE audit_logs
  ADD CONSTRAINT fk_audit_logs_actor FOREIGN KEY (actor_id) REFERENCES users(id);

-- =======================
-- Indexes
-- =======================
CREATE INDEX IF NOT EXISTS idx_users_deleted_at ON users(deleted_at);
CREATE INDEX IF NOT EXISTS idx_roles_deleted_at ON roles(deleted_at);
CREATE INDEX IF NOT EXISTS idx_customers_deleted_at ON customers(deleted_at);
CREATE INDEX IF NOT EXISTS idx_customer_contacts_customer_deleted ON customer_contacts(customer_id, deleted_at);
CREATE INDEX IF NOT EXISTS idx_materials_deleted_at ON materials(deleted_at);
CREATE INDEX IF NOT EXISTS idx_payment_terms_deleted_at ON payment_terms(deleted_at);
CREATE INDEX IF NOT EXISTS idx_shipping_methods_deleted_at ON shipping_methods(deleted_at);

CREATE INDEX IF NOT EXISTS idx_sales_orders_customer ON sales_orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_sales_orders_status ON sales_orders(status);
CREATE INDEX IF NOT EXISTS idx_sales_orders_order_type ON sales_orders(order_type);
CREATE INDEX IF NOT EXISTS idx_sales_orders_order_date ON sales_orders(order_date);
CREATE INDEX IF NOT EXISTS idx_sales_orders_project_no ON sales_orders(project_no);
CREATE INDEX IF NOT EXISTS idx_sales_orders_deleted_at ON sales_orders(deleted_at);

CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_material_id ON order_items(material_id);
CREATE INDEX IF NOT EXISTS idx_order_items_deleted_at ON order_items(deleted_at);

CREATE INDEX IF NOT EXISTS idx_attachments_order_id ON attachments(order_id);
CREATE INDEX IF NOT EXISTS idx_attachments_uploaded_at ON attachments(uploaded_at);
CREATE INDEX IF NOT EXISTS idx_attachments_deleted_at ON attachments(deleted_at);

CREATE INDEX IF NOT EXISTS idx_order_status_logs_order_id ON order_status_logs(order_id);
CREATE INDEX IF NOT EXISTS idx_order_status_logs_changed_at ON order_status_logs(changed_at);

CREATE INDEX IF NOT EXISTS idx_audit_logs_module_action ON audit_logs(module, action);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs(created_at);

-- =======================
-- Seed data
-- =======================
INSERT INTO roles (code, name, description, is_system)
VALUES
  ('super_admin', '系统管理员', '拥有全部权限', TRUE),
  ('sales_manager', '销售经理', '销售订单管理与审批', TRUE),
  ('sales', '销售', '订单录入与跟进', TRUE)
ON CONFLICT (code) DO NOTHING;

INSERT INTO permissions (code, name, module, action, description)
VALUES
  ('users.read', '查看用户', 'users', 'read', '查看用户列表与详情'),
  ('users.create', '创建用户', 'users', 'create', '创建新用户'),
  ('users.update', '编辑用户', 'users', 'update', '编辑用户信息'),
  ('users.assign_roles', '分配用户角色', 'users', 'assign_roles', '给用户分配角色'),

  ('roles.read', '查看角色', 'roles', 'read', '查看角色与权限'),
  ('roles.manage', '管理角色权限', 'roles', 'manage', '维护角色权限映射'),

  ('customers.read', '查看客户', 'customers', 'read', '查看客户与联系人'),
  ('customers.create', '创建客户', 'customers', 'create', '新增客户'),
  ('customers.update', '编辑客户', 'customers', 'update', '编辑客户信息'),
  ('customers.delete', '删除客户', 'customers', 'delete', '软删除客户'),

  ('orders.read', '查看订单', 'orders', 'read', '查看订单列表与详情'),
  ('orders.create', '创建订单', 'orders', 'create', '创建销售订单'),
  ('orders.update', '编辑订单', 'orders', 'update', '编辑销售订单'),
  ('orders.delete', '删除订单', 'orders', 'delete', '软删除销售订单'),
  ('orders.confirm', '确认订单', 'orders', 'confirm', '订单状态改为confirmed'),
  ('orders.approve_finance', '财务状态流转', 'orders', 'approve_finance', 'invoice/deposit/finance_hold相关状态流转'),
  ('orders.production', '生产状态流转', 'orders', 'production', 'in_production/ready_to_ship'),
  ('orders.ship', '发货', 'orders', 'ship', '状态改为shipped'),
  ('orders.complete', '完成订单', 'orders', 'complete', '状态改为completed'),
  ('orders.cancel', '取消订单', 'orders', 'cancel', '状态改为cancelled'),

  ('attachments.upload', '上传附件', 'attachments', 'upload', '上传订单附件'),
  ('attachments.read', '查看附件', 'attachments', 'read', '查看与下载附件'),
  ('attachments.delete', '删除附件', 'attachments', 'delete', '软删除附件'),

  ('audit_logs.read', '查看审计日志', 'audit_logs', 'read', '查看操作日志')
ON CONFLICT (code) DO NOTHING;

INSERT INTO payment_terms (code, name, description, days_due)
VALUES
  ('TT_30_70', '30%预付款，70%出货前付清', '适用于新客户或模具项目', 0),
  ('TT_100_PREPAID', '100%预付', '小额订单/试单', 0),
  ('NET_30', '月结30天', '长期稳定客户', 30)
ON CONFLICT (code) DO NOTHING;

INSERT INTO shipping_methods (code, name, description)
VALUES
  ('EXW', '工厂交货(EXW)', '客户自提或自安排物流'),
  ('FOB', '船上交货(FOB)', '出口常用条款'),
  ('DHL', 'DHL国际快递', '小件样品/紧急订单'),
  ('LOCAL_EXPRESS', '国内快递', '国内小件配送')
ON CONFLICT (code) DO NOTHING;

INSERT INTO materials (material_code, material_name, category)
VALUES
  ('MAT-P20', 'P20 模具钢', 'mold_steel'),
  ('MAT-NAK80', 'NAK80 模具钢', 'mold_steel'),
  ('MAT-ABS', 'ABS 塑料', 'plastic'),
  ('MAT-PC', 'PC 塑料', 'plastic')
ON CONFLICT (material_code) DO NOTHING;

COMMIT;
