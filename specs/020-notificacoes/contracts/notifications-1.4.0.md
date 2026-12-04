# Contrato 1.4.0 — fatia da 020 (notificações no app)

Última fatia da **onda 5**. Rotas com token e barreira de termos; só as da própria conta.

## Schemas novos

```yaml
NotificationType: enum [order_confirmed, ready_for_pickup, out_for_delivery, at_door, delivered,
  payment_refunded, order_cancelled, courier_absent_retry, delivery_cancelled, refund_available,
  refund_completed, pix_expiring, invoice_issued, rate_order, chat_message]   # chat_message: 029
NotificationLink:
  required: [screen, orderId]
  screen: enum [order_detail, pix, order_rating, chat]
  orderId: Id|null
Notification:
  required: [id, type, title, body, link, read, createdAt]
  title: string ≤ 120       # texto puro
  body: string ≤ 240        # texto puro
NotificationPage: { items: Notification[], nextCursor: string|null }
UnreadCount: { count: integer ≥ 0 }
```

## Rotas novas

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET /me/notifications?cursor&limit(1..20)` | `200 NotificationPage` (mais nova primeiro, últimos 30 dias) | 401, 403, `400 validation_error` |
| `GET /me/notifications/unread-count` | `200 UnreadCount` | 401, 403 |
| `POST /me/notifications/{id}/read` | `204` (idempotente) | 401, 403, `404 notification_not_found` |
| `POST /me/notifications/read-all` | `204` | 401, 403 |
| `POST /demo/pix/{orderId}/expiring` | `200` (emite o aviso de Pix na hora, para testar) | 403 `demo_disabled`, 404 |

## Regras para a bateria

1. Pedido aprovado → `order_confirmed` com `link.screen = order_detail`; `unread-count` sobe 1.
2. `advance` até `on_the_way` e `at_door` → `out_for_delivery` e `at_door`, na ordem.
3. `received` (016) → `delivered` e depois `rate_order` (`link.screen = order_rating`).
4. `courier absent` depois de `received` (divergência) → **nenhuma** notificação nova.
5. `courier absent` sem `received` → `courier_absent_retry`.
6. Cancelamento (017) → `order_cancelled`; `settle` → `refund_available`; `refund` → `refund_completed`.
7. Nota emitida (018) → `invoice_issued`.
8. Pix pendente perto de expirar (`/demo/pix/{id}/expiring`) → `pix_expiring` com `link.screen = pix`;
   Pix já pago → nenhuma.
9. `read` → `read = true`; repetir → `204`; `read-all` → `unread-count = 0`.
10. Notificação de outra conta → `404 notification_not_found`; nunca aparece na lista.
11. Paginação: 25 notificações → 20 + 5, sem repetir.
