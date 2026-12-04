# Data Model: Detalhamento do Pedido (016, onda 5)

## Servidor — migração `012_order_detail.sql`

```sql
-- Estados novos (research R2): só acrescenta.
ALTER TABLE orders DROP CONSTRAINT orders_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_status_check CHECK (status IN (
  'placed','preparing','awaiting_courier','on_the_way','at_door','delivered','completed',
  'ready_for_pickup','picked_up','cancelled','awaiting_payment','not_paid'));

-- Encerramento (research R3).
ALTER TABLE orders
  ADD COLUMN at_door_at             TIMESTAMPTZ NULL,
  ADD COLUMN door_seen_at           TIMESTAMPTZ NULL,
  ADD COLUMN customer_confirmed_at  TIMESTAMPTZ NULL,
  ADD COLUMN courier_mark           TEXT NULL CHECK (courier_mark IN ('delivered','absent','refused')),
  ADD COLUMN courier_marked_at      TIMESTAMPTZ NULL,
  ADD COLUMN closed_by              TEXT NULL CHECK (closed_by IN
      ('both','customer_timeout','courier_timeout','door_timeout','cancelled')),
  ADD COLUMN closed_at              TIMESTAMPTZ NULL,
  ADD COLUMN cancel_reason          TEXT NULL CHECK (cancel_reason IN ('customer','absent','refused')),
  ADD COLUMN cancellation_fee_percent NUMERIC(5,2) NOT NULL DEFAULT 10;  -- taxa do momento da compra (R6)

-- Reembolso (movido da 013 na análise da onda): a 016 já estorna o "recusado" (R6).
ALTER TABLE refunds
  ADD COLUMN kind             TEXT NOT NULL DEFAULT 'payment_failure'
                              CHECK (kind IN ('payment_failure','cancellation')),
  ADD COLUMN status           TEXT NOT NULL DEFAULT 'refunded'
                              CHECK (status IN ('processing','available','requested','refunded','failed')),
  ADD COLUMN retained_delivery_fee     NUMERIC(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN retained_cancellation_fee NUMERIC(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN idempotency_key  TEXT NULL,
  ADD COLUMN updated_at       TIMESTAMPTZ NULL;
ALTER TABLE refunds DROP CONSTRAINT refunds_reason_check;
ALTER TABLE refunds ADD CONSTRAINT refunds_reason_check
  CHECK (reason IN ('confirmation_failed','timeout','customer','absent','refused'));

-- Fila de análise humana (FR-028); interna, nunca exposta ao cliente.
CREATE TABLE delivery_reviews (
  order_id     TEXT PRIMARY KEY REFERENCES orders (id) ON DELETE CASCADE,
  reason       TEXT NOT NULL CHECK (reason IN ('divergence','not_received','awaiting_confirmation')),
  priority     SMALLINT NOT NULL CHECK (priority BETWEEN 1 AND 3),
  entered_at   TIMESTAMPTZ NOT NULL,
  decided_at   TIMESTAMPTZ NULL,
  decision     TEXT NULL CHECK (decision IN ('retry','cancel','cancel_full_refund','close'))
);
CREATE INDEX delivery_reviews_queue_idx ON delivery_reviews (priority, entered_at) WHERE decided_at IS NULL;

-- Itens do momento da compra (R8).
ALTER TABLE order_items
  ADD COLUMN size_ml    INTEGER NULL,
  ADD COLUMN image_url  TEXT NULL;
```

`settings`: `cancellation_fee_percent` (10, a 025 ajusta) e `delivery_confirm_timeout_min` (60).

## Configuração

| Variável | Padrão | Uso |
|---|---|---|
| `DELIVERY_CONFIRM_TIMEOUT_MIN` | `60` | prazos de 1 h (FR-024); no modo de demonstração aceita de 1 a 60 |
| `DELIVERY_SWEEP_SECONDS` | `30` | intervalo do `DeliverySweeper` |

## Contrato (1.4.0, fatia 016) — ver [contracts/order-detail-1.4.0.md](contracts/order-detail-1.4.0.md)

- `OrderStatus` + `awaiting_courier`, `at_door`, `completed`, `ready_for_pickup`, `picked_up`,
  `cancelled`.
- `OrderItem` + `sizeMl`, `imageUrl`, `customizationSummary` (opcionais).
- `Order` + `delivery: DeliveryProgress` e `cancellation: Cancellation|null`.
- `DeliveryProgress { atDoorAt, doorSeen, customerConfirmed, courierDelivered, notice }` — `notice`
  é `absent_retry` ou `null`; a marcação escondida (FR-025) nunca aparece.
- `Cancellation { reason: customer | absent | refused, cancelledAt, refund }` (o `refund` é
  detalhado na 017).

## Estados e transições (servidor)

```text
entrega:  placed → preparing → awaiting_courier → on_the_way → at_door → delivered → completed
retirada: placed → preparing → ready_for_pickup → picked_up
qualquer (antes de on_the_way): → cancelled (cliente, 017)
at_door/on_the_way: → cancelled (refused; ou absent por decisão do ADM)
at_door + absent (decisão retry): → on_the_way
```

`DeliveryClosing.next` (pura) aplica as regras de research R3; `DeliverySweeper` aplica os prazos.

## Core

- `OrderStatus` com os valores novos (desconhecido → tratado como `placed`, leitura tolerante).
- `DeliveryProgress`, `Cancellation`; `OrderItem.sizeMl`, `imageUrl`, `customizationSummary`.
- `OrderRepository.confirmReceived(id)`, `markDoorSeen(id)`.
- `OrderStages.of(order)` (pura): lista de etapas (5 ou 3) com `full`/`current`/`empty` e o rótulo
  final ("Pedido entregue", "Pedido retirado", "Pagamento recusado", "Pagamento estornado",
  "Cancelado por você", "Pedido recusado", "Não encontramos você no endereço…").

## Design System

- `ProgressSteps` (VM + Factory + Component): 3 ou 5 barras com rótulo, estados e animação curta
  ao encher; barras que pulam etapas enchem em sequência (edge case).
- `OrderItemTile`: foto (`CoffeeArt`), nome, tamanho com ml, quantidade, preço e resumo da
  personalização.
- `delivery_at_door` no registro de animações (desenho + linha do tempo, research R7).
