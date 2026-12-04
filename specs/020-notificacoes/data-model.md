# Data Model: Notificações no App (020, onda 5)

## Servidor — migração `016_notifications.sql`

```sql
CREATE TABLE notifications (
  id          TEXT PRIMARY KEY,                       -- 'ntf_' + aleatório
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  type        TEXT NOT NULL CHECK (type IN ('order_confirmed','ready_for_pickup','out_for_delivery',
                'at_door','delivered','payment_refunded','order_cancelled','courier_absent_retry',
                'delivery_cancelled','refund_available','refund_completed','pix_expiring',
                'invoice_issued','rate_order','chat_message')),
  order_id    TEXT NULL REFERENCES orders (id) ON DELETE CASCADE,
  title       TEXT NOT NULL CHECK (char_length(title) <= 120),
  body        TEXT NOT NULL CHECK (char_length(body) <= 240),
  link_screen TEXT NOT NULL CHECK (link_screen IN ('order_detail','pix','order_rating','chat')),
  read_at     TIMESTAMPTZ NULL,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX notifications_list_idx ON notifications (user_id, created_at DESC, id);
CREATE INDEX notifications_unread_idx ON notifications (user_id) WHERE read_at IS NULL;

ALTER TABLE pix_charges ADD COLUMN expiring_notified_at TIMESTAMPTZ NULL;
```

## Contrato (1.4.0, fatia 020) — ver [contracts/notifications-1.4.0.md](contracts/notifications-1.4.0.md)

- `Notification { id, type, title, body, link: { screen, orderId }, read, createdAt }`.
- `NotificationPage { items, nextCursor }`; `UnreadCount { count }`.

## Core

- `AppNotification`, `NotificationLink`, `NotificationRepository` (`page`, `unreadCount`,
  `since(id)`, `markRead(id)`, `markAllRead()`).

## App

- `NotificationPoller` (`ValueListenable<int>` do contador e um fluxo das novas), no
  `AppDependencies`; para no "Sair" e na sessão expirada.
- Cena `notifications` (lista) com os cinco papéis.

## Design System

- `NotificationTile` (ícone do tipo, título, texto, "há 5 min", não lida destacada).
- `NotificationBanner` (aviso curto no topo, 4 s, "+N").
- `BadgeCount` (contador até "9+") — reaproveita o contador da Sacola se servir.
