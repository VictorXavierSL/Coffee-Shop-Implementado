-- 023 (onda 7, contrato 1.6.0): Painel do entregador (028).
-- Ver specs/028-painel-entregador/data-model.md.

-- Quem pegou a entrega, quando pegou e saiu, e o ADM que designou (ou nulo).
ALTER TABLE orders ADD COLUMN IF NOT EXISTS courier_id TEXT NULL REFERENCES users (id) ON DELETE SET NULL;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS picked_at TIMESTAMPTZ NULL;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS trip_started_at TIMESTAMPTZ NULL;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS assigned_by TEXT NULL REFERENCES users (id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS orders_courier_idx ON orders (courier_id) WHERE courier_id IS NOT NULL;

-- Marcações do entregador (R5): o id vem do aparelho, cada um vale uma vez (fila sem internet).
CREATE TABLE IF NOT EXISTS delivery_marks (
  mark_id      UUID PRIMARY KEY,
  order_id     TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  courier_id   TEXT NULL REFERENCES users (id) ON DELETE SET NULL,
  kind         TEXT NOT NULL CHECK (kind IN ('arrived', 'received', 'absent', 'refused', 'retry')),
  marked_at    TIMESTAMPTZ NOT NULL,
  received_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS delivery_marks_order_idx ON delivery_marks (order_id, received_at);

-- Posição do GPS (R3): apagada 24 h depois da conclusão da entrega.
CREATE TABLE IF NOT EXISTS courier_positions (
  id          BIGSERIAL PRIMARY KEY,
  order_id    TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  courier_id  TEXT NULL REFERENCES users (id) ON DELETE SET NULL,
  lat         DOUBLE PRECISION NOT NULL,
  lng         DOUBLE PRECISION NOT NULL,
  at          TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS courier_positions_order_idx ON courier_positions (order_id, at DESC);

-- "Cliente ausente" pelo entregador (R6) e as decisões do ADM para ele (T016).
ALTER TABLE delivery_reviews DROP CONSTRAINT IF EXISTS delivery_reviews_reason_check;
ALTER TABLE delivery_reviews ADD CONSTRAINT delivery_reviews_reason_check
  CHECK (reason IN ('divergence', 'not_received', 'awaiting_confirmation', 'refused', 'absent'));
ALTER TABLE delivery_reviews DROP CONSTRAINT IF EXISTS delivery_reviews_decision_check;
ALTER TABLE delivery_reviews ADD CONSTRAINT delivery_reviews_decision_check CHECK (decision IN (
  'retry', 'cancel', 'cancel_full_refund', 'close',
  'confirm_delivery', 'not_delivered', 'keep_cancellation', 'refund_all', 'complete_now',
  'wait_retry', 'cancel_refund'));
