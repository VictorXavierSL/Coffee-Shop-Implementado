-- 010_coupons — onda 4 (spec 022-A): promoções ligadas a cupons, carteira de cupons da conta,
-- cupom no carrinho e no pedido. Ver specs/022-promocoes-cupons/data-model.md.

CREATE TABLE coupons (
  id                  TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  code                TEXT NOT NULL UNIQUE CHECK (code ~ '^[A-Z0-9]{4,20}$'),
  kind                TEXT NOT NULL CHECK (kind IN ('percent', 'fixed')),
  value               NUMERIC(10,2) NOT NULL CHECK (value > 0),
  min_products_total  NUMERIC(10,2) NULL CHECK (min_products_total IS NULL OR min_products_total > 0),
  starts_at           TIMESTAMPTZ NOT NULL,
  ends_at             TIMESTAMPTZ NOT NULL,
  uses_per_account    INT NOT NULL DEFAULT 1 CHECK (uses_per_account >= 1),
  is_public           BOOLEAN NOT NULL DEFAULT true,
  first_order_only    BOOLEAN NOT NULL DEFAULT false,
  rule_text           TEXT NOT NULL,
  CHECK (kind <> 'percent' OR value <= 100),
  CHECK (ends_at > starts_at)
);

-- Cafés participantes; sem linhas = todos.
CREATE TABLE coupon_products (
  coupon_id   TEXT NOT NULL REFERENCES coupons (id) ON DELETE CASCADE,
  product_id  TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  PRIMARY KEY (coupon_id, product_id)
);

-- Carteira: reserva na criação do pedido (research R7), uso só na aprovação (R6).
CREATE TABLE account_coupons (
  user_id            TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  coupon_id          TEXT NOT NULL REFERENCES coupons (id) ON DELETE CASCADE,
  origin             TEXT NOT NULL CHECK (origin IN ('welcome', 'promotion', 'applied')),
  status             TEXT NOT NULL CHECK (status IN ('available', 'reserved', 'used')),
  uses               INT NOT NULL DEFAULT 0,
  reserved_order_id  TEXT NULL REFERENCES orders (id) ON DELETE SET NULL,
  expires_at         TIMESTAMPTZ NULL,
  used_order_id      TEXT NULL,
  used_at            TIMESTAMPTZ NULL,
  created_at         TIMESTAMPTZ NOT NULL,
  PRIMARY KEY (user_id, coupon_id)
);

-- Códigos inválidos (research R5); apagadas depois de 24 h.
CREATE TABLE coupon_attempts (
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX coupon_attempts_user_idx ON coupon_attempts (user_id, created_at DESC);

ALTER TABLE promotions ADD COLUMN rule_text TEXT NULL;
ALTER TABLE promotions ADD COLUMN starts_at TIMESTAMPTZ NULL;
ALTER TABLE promotions ADD COLUMN ends_at TIMESTAMPTZ NULL;
ALTER TABLE promotions ADD COLUMN coupon_id TEXT NULL REFERENCES coupons (id);
ALTER TABLE promotions ADD COLUMN image_key TEXT NULL;

ALTER TABLE carts ADD COLUMN coupon_id TEXT NULL REFERENCES coupons (id) ON DELETE SET NULL;

ALTER TABLE orders ADD COLUMN coupon_code TEXT NULL;
ALTER TABLE orders ADD COLUMN coupon_discount NUMERIC(10,2) NOT NULL DEFAULT 0;
