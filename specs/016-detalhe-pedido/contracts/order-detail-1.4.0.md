# Contrato 1.4.0 — fatia da 016 (detalhamento do pedido e encerramento)

Terceira fatia da **onda 5** (versão 1.4.0 aberta pela 008). Rotas com token e barreira de
termos. As operações `/demo/*` só existem com o modo de demonstração ligado.

## Schemas alterados

```yaml
OrderStatus:   # + awaiting_courier, at_door, completed, ready_for_pickup, picked_up, cancelled
OrderItem:
  sizeMl: integer|null               # opcional; do momento da compra
  imageUrl: string|null              # opcional
  customizationSummary: string|null  # opcional (023): "Leite de aveia · Sem açúcar · +1 shot"
Order:
  delivery: DeliveryProgress         # obrigatório na 1.4.0
  cancellation: Cancellation|null    # obrigatório na 1.4.0 (null se não cancelado)
```

## Schemas novos

```yaml
DeliveryProgress:
  required: [atDoorAt, doorSeen, customerConfirmed, courierDelivered, notice]
  atDoorAt: date-time|null
  doorSeen: boolean                  # a animação da porta já tocou (FR-011)
  customerConfirmed: boolean
  courierDelivered: boolean          # só "Cliente recebeu" (a marcação escondida nunca aparece)
  notice: enum [absent_retry]|null   # "O entregador não encontrou você… vai tentar de novo"
Cancellation:
  required: [reason, cancelledAt, refund]
  reason: enum [customer, absent, refused]
  cancelledAt: date-time
  refund: Refund|null
Refund:                              # nasce aqui (o recusado já estorna); a 017 usa o mesmo
  required: [status, amount, retainedDeliveryFee, retainedCancellationFee, method, cardLast4]
  status: enum [processing, available, requested, refunded, failed]
  amount: Money
  retainedDeliveryFee: Money
  retainedCancellationFee: Money
  method: PaymentMethod
  cardLast4: string|null
```

## Rotas novas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `POST /orders/{id}/received` | — | `200 Order` (idempotente) | 401, 403, `404 order_not_found`, `409 invalid_order_state` (fora de `at_door`/`delivered`) |
| `POST /orders/{id}/door-seen` | — | `204` (idempotente) | 401, 403, `404 order_not_found` |
| `POST /demo/orders/{id}/courier` | `{ mark: delivered \| absent \| refused }` | `200 Order` | 403 `demo_disabled`, 404, `409 invalid_order_state` |
| `POST /demo/orders/{id}/review` | `{ decision: retry \| cancel \| cancel_full_refund \| close }` | `200 Order` | 403 `demo_disabled`, 404, `409 invalid_order_state` (sem item na fila) |
| `POST /demo/deliveries/sweep` | `{ now?: date-time }` | `200 { closed: integer }` | 403 `demo_disabled` |

`POST /demo/orders/{id}/advance` (existente) segue as cadeias novas (research R2) e para em
`at_door` (entrega) ou `picked_up` (retirada). Erro novo: `409 invalid_order_state`.

## Regras para a bateria

1. Entrega: `advance` 4 vezes leva `placed → preparing → awaiting_courier → on_the_way → at_door`;
   o 5º não muda nada.
2. Retirada: `placed → preparing → ready_for_pickup → picked_up`.
3. `received` em `at_door` → `delivered`, `customerConfirmed = true`; repetir não muda nada.
4. `courier delivered` depois de `received` → `completed`.
5. `courier absent` sem `received` → continua `at_door`, `notice = absent_retry`; `review retry` →
   `on_the_way`, `notice = null`.
6. `received` e depois `courier absent` → para o cliente continua `delivered`, `courierDelivered =
   false`, `notice = null` (SC-008).
7. `courier refused` → `cancelled`, `reason = refused`, `refund.status = processing` (o
   `CancellationSettler` e o "Solicitar reembolso" da 017 levam até `refunded`).
8. `sweep` com `now` 61 min depois de `at_door` sem confirmações → `delivered`; depois de outros 61
   min → `completed`.
9. `received` fora de `at_door`/`delivered` → `409 invalid_order_state`.
10. Pedido de outra conta → `404 order_not_found` em `GET`, `received` e `door-seen`.
11. `OrderItem` de um pedido novo traz `sizeMl` e, com personalização, `customizationSummary`;
    com cupom, `summary.coupon.code`.
