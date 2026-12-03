-- 001_base — tabelas da parte BASE (onda 1). Ver specs/002-servidor-mock-postgres/data-model.md.
-- Dinheiro em NUMERIC(10,2) (o código calcula em centavos); datas em TIMESTAMPTZ.

CREATE TABLE users (
  id             TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  name           TEXT NOT NULL CHECK (char_length(name) BETWEEN 1 AND 80),
  email          TEXT NOT NULL UNIQUE CHECK (char_length(email) <= 254 AND email = lower(email)),
  username       TEXT NOT NULL UNIQUE CHECK (char_length(username) BETWEEN 3 AND 20),
  password_hash  TEXT NOT NULL,
  role           TEXT NOT NULL DEFAULT 'cliente' CHECK (role IN ('cliente', 'adm', 'entregador')),
  avatar_url     TEXT NULL,
  address_title  TEXT NULL CHECK (address_title IS NULL OR char_length(address_title) BETWEEN 1 AND 60),
  address_line   TEXT NULL CHECK (address_line IS NULL OR char_length(address_line) BETWEEN 1 AND 160),
  member_since   TIMESTAMPTZ NOT NULL
);

-- Limite de tentativas pelo e-mail digitado, exista a conta ou não (001 research R11 L2).
CREATE TABLE login_attempts (
  identifier       TEXT PRIMARY KEY CHECK (char_length(identifier) <= 254),
  failed_attempts  INT NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
  locked_until     TIMESTAMPTZ NULL,
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE sessions (
  token_hash  TEXT PRIMARY KEY,
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at  TIMESTAMPTZ NOT NULL,
  revoked_at  TIMESTAMPTZ NULL
);
CREATE INDEX sessions_user_idx ON sessions (user_id);

CREATE TABLE categories (
  id        TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  name      TEXT NOT NULL,
  position  INT NOT NULL
);

CREATE TABLE products (
  id            TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  category_id   TEXT NOT NULL REFERENCES categories (id),
  name          TEXT NOT NULL,
  subtitle      TEXT NOT NULL,
  description   TEXT NOT NULL,
  rating        NUMERIC(2,1) NOT NULL CHECK (rating BETWEEN 0 AND 5),
  review_count  INT NOT NULL CHECK (review_count >= 0),
  image_url     TEXT NULL,
  features      TEXT[] NOT NULL DEFAULT '{}'
                CHECK (features <@ ARRAY['fast_delivery', 'quality_bean', 'extra_milk']::TEXT[]),
  is_available  BOOLEAN NOT NULL,
  position      INT NOT NULL
);

CREATE TABLE product_sizes (
  product_id  TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  code        TEXT NOT NULL CHECK (code IN ('S', 'M', 'L')),
  price       NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  PRIMARY KEY (product_id, code)
);

CREATE TABLE promotions (
  id         TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  tag        TEXT NOT NULL,
  title      TEXT NOT NULL,
  image_url  TEXT NULL,
  position   INT NOT NULL DEFAULT 0
);

CREATE TABLE settings (
  key    TEXT PRIMARY KEY,
  value  TEXT NOT NULL
);

CREATE SEQUENCE order_seq START WITH 1001;

CREATE TABLE orders (
  id                     TEXT PRIMARY KEY,
  user_id                TEXT NOT NULL REFERENCES users (id),
  status                 TEXT NOT NULL CHECK (status IN ('placed', 'preparing', 'on_the_way', 'delivered')),
  delivery_type          TEXT NOT NULL CHECK (delivery_type IN ('deliver', 'pick_up')),
  address_title          TEXT NULL CHECK (address_title IS NULL OR char_length(address_title) BETWEEN 1 AND 60),
  address_line           TEXT NULL CHECK (address_line IS NULL OR char_length(address_line) BETWEEN 1 AND 160),
  payment_method         TEXT NOT NULL CHECK (payment_method IN ('pix', 'credit', 'debit')),
  subtotal               NUMERIC(10,2) NOT NULL CHECK (subtotal >= 0),
  delivery_fee_original  NUMERIC(10,2) NOT NULL CHECK (delivery_fee_original >= 0),
  delivery_fee           NUMERIC(10,2) NOT NULL CHECK (delivery_fee >= 0),
  discount               NUMERIC(10,2) NOT NULL CHECK (discount >= 0),
  discount_label         TEXT NULL,
  total                  NUMERIC(10,2) NOT NULL CHECK (total >= 0),
  estimated_minutes      INT NOT NULL CHECK (estimated_minutes >= 0),
  courier_name           TEXT NULL,
  courier_phone          TEXT NULL,
  created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (delivery_type = 'pick_up' OR (address_title IS NOT NULL AND address_line IS NOT NULL))
);
CREATE INDEX orders_user_idx ON orders (user_id, created_at DESC);

CREATE TABLE order_items (
  order_id    TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  line        INT NOT NULL,
  product_id  TEXT NOT NULL,
  name        TEXT NOT NULL,
  size        TEXT NOT NULL CHECK (size IN ('S', 'M', 'L')),
  quantity    INT NOT NULL CHECK (quantity BETWEEN 1 AND 20),
  unit_price  NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
  PRIMARY KEY (order_id, line)
);

-- Pedido idempotente (001 research R11 L1): gravada na mesma transação do pedido.
CREATE TABLE idempotency_keys (
  user_id       TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  key           TEXT NOT NULL CHECK (key ~ '^[A-Za-z0-9_-]{16,64}$'),
  request_hash  TEXT NOT NULL,
  order_id      TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, key)
);
