-- 020 (onda 5, contrato 1.4.0): notificações no app, criadas pelo servidor, por conta.

CREATE SEQUENCE notification_seq START 1;

CREATE TABLE notifications (
  id          TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  seq         BIGINT NOT NULL UNIQUE,                 -- ordem de criação (lista e cursor)
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  type        TEXT NOT NULL CHECK (type IN ('order_confirmed', 'ready_for_pickup', 'out_for_delivery',
                'at_door', 'delivered', 'payment_refunded', 'order_cancelled', 'courier_absent_retry',
                'delivery_cancelled', 'refund_available', 'refund_completed', 'pix_expiring',
                'invoice_issued', 'rate_order', 'chat_message')),
  order_id    TEXT NULL REFERENCES orders (id) ON DELETE CASCADE,
  title       TEXT NOT NULL CHECK (char_length(title) <= 120),
  body        TEXT NOT NULL CHECK (char_length(body) <= 240),
  link_screen TEXT NOT NULL CHECK (link_screen IN ('order_detail', 'pix', 'order_rating', 'chat')),
  read_at     TIMESTAMPTZ NULL,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX notifications_list_idx ON notifications (user_id, seq DESC);
CREATE INDEX notifications_unread_idx ON notifications (user_id) WHERE read_at IS NULL;
-- Um aviso por evento de cada pedido (criação idempotente). Ficam de fora o "não encontrou
-- você" (repete a cada tentativa), o aviso do Pix (um por cobrança, `expiring_notified_at`) e a
-- mensagem do chat (029).
CREATE UNIQUE INDEX notifications_once_idx ON notifications (order_id, type)
  WHERE order_id IS NOT NULL AND type NOT IN ('courier_absent_retry', 'pix_expiring', 'chat_message');

ALTER TABLE pix_charges ADD COLUMN expiring_notified_at TIMESTAMPTZ NULL;
