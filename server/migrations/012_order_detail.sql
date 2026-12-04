-- 016 (onda 5, contrato 1.4.0): detalhamento do pedido, encerramento e reembolso do recusado.

-- Estados novos (research R2): só acrescenta.
ALTER TABLE orders DROP CONSTRAINT orders_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_status_check CHECK (status IN (
  'placed', 'preparing', 'awaiting_courier', 'on_the_way', 'at_door', 'delivered', 'completed',
  'ready_for_pickup', 'picked_up', 'cancelled', 'awaiting_payment', 'not_paid'));

-- Encerramento (research R3).
ALTER TABLE orders
  ADD COLUMN at_door_at               TIMESTAMPTZ NULL,
  ADD COLUMN door_seen_at             TIMESTAMPTZ NULL,
  ADD COLUMN customer_confirmed_at    TIMESTAMPTZ NULL,
  ADD COLUMN courier_mark             TEXT NULL CHECK (courier_mark IN ('delivered', 'absent', 'refused')),
  ADD COLUMN courier_marked_at        TIMESTAMPTZ NULL,
  ADD COLUMN closed_by                TEXT NULL CHECK (closed_by IN
      ('both', 'customer_timeout', 'courier_timeout', 'door_timeout', 'cancelled')),
  ADD COLUMN closed_at                TIMESTAMPTZ NULL,
  ADD COLUMN cancel_reason            TEXT NULL CHECK (cancel_reason IN ('customer', 'absent', 'refused')),
  ADD COLUMN cancelled_at             TIMESTAMPTZ NULL,
  ADD COLUMN cancellation_fee_percent NUMERIC(5,2) NOT NULL DEFAULT 10;

-- Reembolso (a 016 já grava o do recusado; a 017 estorna).
ALTER TABLE refunds
  ADD COLUMN kind                      TEXT NOT NULL DEFAULT 'payment_failure'
                                       CHECK (kind IN ('payment_failure', 'cancellation')),
  ADD COLUMN status                    TEXT NOT NULL DEFAULT 'refunded'
                                       CHECK (status IN ('processing', 'available', 'requested', 'refunded', 'failed')),
  ADD COLUMN retained_delivery_fee     NUMERIC(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN retained_cancellation_fee NUMERIC(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN idempotency_key           TEXT NULL,
  ADD COLUMN updated_at                TIMESTAMPTZ NULL;
ALTER TABLE refunds DROP CONSTRAINT refunds_reason_check;
ALTER TABLE refunds ADD CONSTRAINT refunds_reason_check
  CHECK (reason IN ('confirmation_failed', 'timeout', 'customer', 'absent', 'refused'));

-- Fila de análise humana (FR-028); interna, nunca exposta ao cliente.
CREATE TABLE delivery_reviews (
  order_id    TEXT PRIMARY KEY REFERENCES orders (id) ON DELETE CASCADE,
  reason      TEXT NOT NULL CHECK (reason IN ('divergence', 'not_received', 'awaiting_confirmation', 'refused')),
  priority    SMALLINT NOT NULL CHECK (priority BETWEEN 1 AND 3),
  entered_at  TIMESTAMPTZ NOT NULL,
  decided_at  TIMESTAMPTZ NULL,
  decision    TEXT NULL CHECK (decision IN ('retry', 'cancel', 'cancel_full_refund', 'close'))
);
CREATE INDEX delivery_reviews_queue_idx ON delivery_reviews (priority, entered_at) WHERE decided_at IS NULL;

-- Itens do momento da compra (R8).
ALTER TABLE order_items
  ADD COLUMN size_ml   INTEGER NULL,
  ADD COLUMN image_url TEXT NULL;

-- Pedidos antigos: "delivered" era o fim; na 1.4.0 o fim é "completed". ml pelo tamanho.
UPDATE orders SET status = 'completed' WHERE status = 'delivered';
UPDATE order_items SET size_ml = CASE size WHEN 'S' THEN 150 WHEN 'M' THEN 250 ELSE 350 END WHERE size_ml IS NULL;
