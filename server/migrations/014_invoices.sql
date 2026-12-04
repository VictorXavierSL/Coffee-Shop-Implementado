-- 018 (onda 5, contrato 1.4.0): NFC-e simulada (modelo 65), sem SEFAZ.

CREATE SEQUENCE invoice_number_seq START 1;

CREATE TABLE invoices (
  id               TEXT PRIMARY KEY,
  order_id         TEXT NOT NULL UNIQUE REFERENCES orders (id) ON DELETE CASCADE,
  number           INTEGER NULL,
  series           INTEGER NOT NULL DEFAULT 1,
  access_key       TEXT NULL CHECK (access_key ~ '^\d{44}$'),
  protocol         TEXT NULL,
  environment      TEXT NOT NULL DEFAULT 'demo' CHECK (environment = 'demo'),
  status           TEXT NOT NULL CHECK (status IN ('processing', 'issued', 'cancelled')),
  issued_at        TIMESTAMPTZ NULL,
  cancelled_at     TIMESTAMPTZ NULL,
  cancel_reason    TEXT NULL CHECK (cancel_reason IN ('order_cancelled', 'refunded')),
  attempts         INTEGER NOT NULL DEFAULT 0,
  created_at       TIMESTAMPTZ NOT NULL
);
CREATE INDEX invoices_pending_idx ON invoices (created_at) WHERE status = 'processing';
