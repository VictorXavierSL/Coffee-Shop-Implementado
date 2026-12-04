# Data Model — 029 (migração `024_chat.sql`)

| Tabela | Campos |
|---|---|
| `chats` | `order_id TEXT PK → orders ON DELETE CASCADE`, `opened_at`, `closed_at NULL`, `delete_after NULL` |
| `chat_messages` | `id TEXT PK`, `order_id → chats`, `sender_id TEXT NULL → users ON DELETE SET NULL`, `sender_role TEXT CHECK (sender_role IN ('customer','courier'))`, `body TEXT CHECK (char_length(body) BETWEEN 1 AND 250)`, `client_message_id UUID`, `created_at`; `UNIQUE (order_id, sender_id, client_message_id)`; índice `(order_id, created_at)` |
| `notifications.type` | aceita `chat_message` |
