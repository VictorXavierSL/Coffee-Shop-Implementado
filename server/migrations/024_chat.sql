-- 024 (onda 7, contrato 1.6.0): chat da entrega (029). Ver specs/029-chat-entrega/data-model.md.
-- A janela do chat vem do status do pedido (escrita só em on_the_way e at_door); a guarda de 6
-- meses conta do encerramento do pedido (orders.closed_at).

CREATE SEQUENCE IF NOT EXISTS chat_message_seq START 1000;

CREATE TABLE IF NOT EXISTS chat_messages (
  id                 TEXT PRIMARY KEY,
  seq                BIGINT NOT NULL,
  order_id           TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  sender_id          TEXT NULL REFERENCES users (id) ON DELETE SET NULL,
  sender_role        TEXT NOT NULL CHECK (sender_role IN ('customer', 'courier')),
  sender_name        TEXT NULL,
  body               TEXT NOT NULL CHECK (char_length(body) BETWEEN 1 AND 1000 AND btrim(body) <> ''),
  client_message_id  UUID NOT NULL,
  created_at         TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS chat_messages_order_idx ON chat_messages (order_id, created_at, id);
CREATE UNIQUE INDEX IF NOT EXISTS chat_messages_once_idx ON chat_messages (order_id, sender_role, client_message_id);


