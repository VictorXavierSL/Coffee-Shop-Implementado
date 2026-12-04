-- 020_admin_operation — onda 7 (spec 025, contrato 1.6.0): cardápio, cupons, taxas e revisões
-- pelo Painel de ADM. Ver specs/025-adm-operacao/data-model.md.

-- Situação do produto (R1): arquivado some do catálogo e nunca é excluído se já foi vendido.
-- is_available continua existindo, sincronizado (status = 'active').
ALTER TABLE products ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'active'
  CHECK (status IN ('active', 'unavailable', 'archived'));
UPDATE products SET status = CASE WHEN is_available THEN 'active' ELSE 'unavailable' END;

-- Custo (para o lucro da 027): por tamanho e por adicional.
ALTER TABLE product_sizes ADD COLUMN IF NOT EXISTS cost NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (cost >= 0);
ALTER TABLE extras ADD COLUMN IF NOT EXISTS cost NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (cost >= 0);

-- Custos de demonstração: 35 % do preço do tamanho e 30 % do adicional.
UPDATE product_sizes SET cost = round(price * 0.35, 2) WHERE cost = 0;
UPDATE extras SET cost = round(price * 0.30, 2) WHERE cost = 0;

-- Compatibilidade do cupom por tipo e por tamanho (R3), ao lado da coupon_products da 022.
CREATE TABLE IF NOT EXISTS coupon_categories (
  coupon_id    TEXT NOT NULL REFERENCES coupons (id) ON DELETE CASCADE,
  category_id  TEXT NOT NULL REFERENCES categories (id) ON DELETE CASCADE,
  PRIMARY KEY (coupon_id, category_id)
);
CREATE TABLE IF NOT EXISTS coupon_sizes (
  coupon_id  TEXT NOT NULL REFERENCES coupons (id) ON DELETE CASCADE,
  size_code  TEXT NOT NULL CHECK (size_code IN ('S', 'M', 'L')),
  PRIMARY KEY (coupon_id, size_code)
);

-- Custo do momento da compra (R2).
ALTER TABLE order_items ADD COLUMN IF NOT EXISTS unit_cost NUMERIC(10,2) NOT NULL DEFAULT 0;
ALTER TABLE order_items ADD COLUMN IF NOT EXISTS extras_cost NUMERIC(10,2) NOT NULL DEFAULT 0;

-- Decisão do ADM na revisão (R6, R7). As decisões antigas da demonstração continuam aceitas.
ALTER TABLE delivery_reviews DROP CONSTRAINT IF EXISTS delivery_reviews_decision_check;
ALTER TABLE delivery_reviews ADD CONSTRAINT delivery_reviews_decision_check CHECK (decision IN (
  'retry', 'cancel', 'cancel_full_refund', 'close',
  'confirm_delivery', 'not_delivered', 'keep_cancellation', 'refund_all', 'complete_now'));
ALTER TABLE delivery_reviews ADD COLUMN IF NOT EXISTS note TEXT NULL
  CHECK (note IS NULL OR char_length(note) <= 250);
ALTER TABLE delivery_reviews ADD COLUMN IF NOT EXISTS decided_by TEXT NULL REFERENCES users (id) ON DELETE SET NULL;
ALTER TABLE delivery_reviews ADD COLUMN IF NOT EXISTS decided_by_username TEXT NULL;

-- Foto do produto enviada pelo ADM (mesma regra da foto de perfil: JPG ou PNG, até 5 MB).
CREATE TABLE IF NOT EXISTS product_images (
  id            TEXT PRIMARY KEY,
  product_id    TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  content_type  TEXT NOT NULL CHECK (content_type IN ('image/jpeg', 'image/png')),
  data          BYTEA NOT NULL,
  created_at    TIMESTAMPTZ NOT NULL
);

-- Pedido encerrado pela decisão do ADM na revisão (R7).
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_closed_by_check;
ALTER TABLE orders ADD CONSTRAINT orders_closed_by_check CHECK (closed_by IN
  ('both', 'customer_timeout', 'courier_timeout', 'door_timeout', 'cancelled', 'admin'));
