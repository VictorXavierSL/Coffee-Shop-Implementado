-- 008_pix — onda 4 (spec 015): cobrança Pix com código copia e cola e prazo.
-- Ver specs/015-tela-pix/data-model.md.

CREATE SEQUENCE pix_charge_seq;

CREATE TABLE pix_charges (
  id             TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  order_id       TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  attempt_id     TEXT NOT NULL REFERENCES payment_attempts (id) ON DELETE CASCADE,
  txid           TEXT NOT NULL UNIQUE CHECK (txid ~ '^[A-Za-z0-9]{25}$'),
  code           TEXT NOT NULL,
  amount         NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
  status         TEXT NOT NULL CHECK (status IN ('awaiting', 'paid', 'declined', 'expired', 'cancelled')),
  -- Sorteado na criação e nunca exposto: paid, declined ou refunded (o "sempre estorna" da 007).
  outcome        TEXT NOT NULL CHECK (outcome IN ('paid', 'declined', 'refunded')),
  -- Linhas do carrinho que viraram o pedido: saem do carrinho só quando o Pix é pago.
  cart_line_ids  TEXT[] NOT NULL DEFAULT '{}',
  settles_at     TIMESTAMPTZ NOT NULL,
  expires_at     TIMESTAMPTZ NOT NULL,
  created_at     TIMESTAMPTZ NOT NULL,
  finished_at    TIMESTAMPTZ NULL
);

-- Um pedido nunca tem dois Pix valendo ao mesmo tempo (FR-011).
CREATE UNIQUE INDEX pix_charges_one_awaiting ON pix_charges (order_id) WHERE status = 'awaiting';
CREATE INDEX pix_charges_settle_idx ON pix_charges (status, settles_at);
CREATE INDEX pix_charges_expiry_idx ON pix_charges (status, expires_at);
CREATE INDEX pix_charges_order_idx ON pix_charges (order_id, created_at);

ALTER TABLE payment_attempts DROP CONSTRAINT payment_attempts_status_check;
ALTER TABLE payment_attempts ADD CONSTRAINT payment_attempts_status_check
  CHECK (status IN ('pending', 'approved', 'declined', 'refunded', 'expired', 'cancelled'));
