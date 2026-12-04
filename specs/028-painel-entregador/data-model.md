# Data Model — 028 (migração `023_courier.sql`)

| Mudança | Detalhe |
|---|---|
| `orders.courier_id` | `TEXT NULL → users ON DELETE SET NULL` |
| `orders.picked_at`, `trip_started_at`, `assigned_by` | quando pegou, quando saiu, ADM que designou (ou `NULL`) |
| `delivery_marks` | `mark_id UUID PK`, `order_id`, `courier_id`, `kind`, `marked_at` (hora real), `received_at` (servidor) |
| `courier_positions` | `order_id`, `courier_id`, `lat`, `lng`, `at`; índice `(order_id, at DESC)`; apagados 24 h após a conclusão |
| `delivery_reviews.reason` | passa a aceitar `absent` (no lugar de `not_received` para o entregador) |
| seed | conta `u_entregador` (`entregador`, `entregador@coffee.dev`, `123456`, "Carlos Lima", papel `entregador`) e 2 pedidos em `awaiting_courier` |
