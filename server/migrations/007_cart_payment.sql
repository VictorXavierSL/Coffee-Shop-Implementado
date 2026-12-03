-- 007_cart_payment — onda 4 (spec 007): carrinho no servidor, cartão salvo, tentativas de pagamento
-- e estornos. Ver specs/007-carrinho-pagamento/data-model.md.

CREATE TABLE carts (
  user_id     TEXT PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
  updated_at  TIMESTAMPTZ NOT NULL
);

CREATE SEQUENCE cart_line_seq;

-- merge_key = produto|tamanho|personalização canônica (a 023 preenche a última parte).
CREATE TABLE cart_lines (
  id          TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  user_id     TEXT NOT NULL REFERENCES carts (user_id) ON DELETE CASCADE,
  product_id  TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  size        TEXT NOT NULL CHECK (size IN ('S', 'M', 'L')),
  quantity    INT NOT NULL CHECK (quantity BETWEEN 1 AND 20),
  merge_key   TEXT NOT NULL,
  position    BIGINT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL,
  UNIQUE (user_id, merge_key)
);
CREATE INDEX cart_lines_user_idx ON cart_lines (user_id, position);

CREATE SEQUENCE saved_card_seq;

-- Nunca há coluna para o número completo nem para o código de segurança (007 FR-012, 011 FR-003).
CREATE TABLE saved_cards (
  id            TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  user_id       TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  brand         TEXT NOT NULL CHECK (brand IN ('visa', 'mastercard', 'elo', 'other')),
  last4         TEXT NOT NULL CHECK (last4 ~ '^[0-9]{4}$'),
  holder_name   TEXT NOT NULL CHECK (char_length(holder_name) BETWEEN 2 AND 26),
  expiry_month  INT NOT NULL CHECK (expiry_month BETWEEN 1 AND 12),
  expiry_year   INT NOT NULL CHECK (expiry_year BETWEEN 2000 AND 2099),
  created_at    TIMESTAMPTZ NOT NULL
);
CREATE INDEX saved_cards_user_idx ON saved_cards (user_id, created_at);

CREATE SEQUENCE payment_attempt_seq;

CREATE TABLE payment_attempts (
  id          TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  order_id    TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  method      TEXT NOT NULL CHECK (method IN ('pix', 'credit', 'debit')),
  amount      NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
  status      TEXT NOT NULL CHECK (status IN ('pending', 'approved', 'declined', 'refunded')),
  reason      TEXT NULL,
  card_brand  TEXT NULL CHECK (card_brand IS NULL OR card_brand IN ('visa', 'mastercard', 'elo', 'other')),
  card_last4  TEXT NULL CHECK (card_last4 IS NULL OR card_last4 ~ '^[0-9]{4}$'),
  created_at  TIMESTAMPTZ NOT NULL,
  decided_at  TIMESTAMPTZ NULL
);
CREATE INDEX payment_attempts_order_idx ON payment_attempts (order_id);

CREATE TABLE refunds (
  attempt_id  TEXT PRIMARY KEY REFERENCES payment_attempts (id) ON DELETE CASCADE,
  amount      NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
  reason      TEXT NOT NULL CHECK (reason IN ('confirmation_failed', 'timeout')),
  created_at  TIMESTAMPTZ NOT NULL
);

ALTER TABLE orders DROP CONSTRAINT orders_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_status_check
  CHECK (status IN ('placed', 'preparing', 'on_the_way', 'delivered', 'awaiting_payment', 'not_paid'));
ALTER TABLE orders ADD COLUMN payment_attempt_id TEXT NULL;

-- Cenário de demonstração do pagamento (research R4); interno, nunca sai pela API.
ALTER TABLE products ADD COLUMN payment_scenario TEXT NULL
  CHECK (payment_scenario IN ('always_approve', 'always_decline', 'refund_after_approval'));
