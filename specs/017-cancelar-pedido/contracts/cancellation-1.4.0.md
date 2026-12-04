# Contrato 1.4.0 — fatia da 017 (cancelamento pelo cliente e reembolso)

Quarta fatia da **onda 5**. Rotas com token e barreira de termos.

## Schemas novos e alterados

```yaml
CancellationQuote:
  required: [allowed, reason, refundAmount, retainedDeliveryFee, retainedCancellationFee, feePercent]
  allowed: boolean
  reason: enum [already_out, not_paid, already_cancelled]|null   # por que não pode
  refundAmount: Money
  retainedDeliveryFee: Money
  retainedCancellationFee: Money
  feePercent: number 0..50
Cancellation.refund: Refund|null       # schemas Cancellation e Refund da fatia 016
Cart.cancellationFeePercent: number    # obrigatório na 1.4.0 (aviso do pedido, FR-010)
LegalType: + cancellation
```

## Rotas novas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `GET /orders/{id}/cancellation` | — | `200 CancellationQuote` | 401, 403, `404 order_not_found` |
| `POST /orders/{id}/cancel` | — | `200 Order` (`status = cancelled`, `cancellation.reason = customer`, `refund.status = processing`); repetir devolve o mesmo | 401, 403, 404, `409 cancel_not_allowed` |
| `POST /orders/{id}/refund` | — (cabeçalho `Idempotency-Key`) | `200 Order` (`refund.status = requested` ou `refunded`) | 400 (chave ausente), 401, 403, 404, `409 refund_not_available` |
| `POST /demo/orders/{id}/cancellation/settle` | — | `200 Order` (`processing → available` na hora) | 403 `demo_disabled`, 404 |

`GET /legal/cancellation` (rota existente da 021-A) devolve as políticas com a taxa configurada.

## Regras para a bateria

1. Entrega em `placed`: prévia com `refundAmount` = produtos pagos, `retainedDeliveryFee` = taxa,
   `retainedCancellationFee` = 0.
2. Entrega em `preparing`/`awaiting_courier`: `refundAmount` = 90% dos produtos pagos.
3. Retirada em `preparing`: 90%, sem taxa de entrega retida.
4. `on_the_way`, `at_door`, entregue ou `ready_for_pickup` → prévia `allowed = false`,
   `reason = already_out`; `cancel` → `409 cancel_not_allowed`.
5. `cancel` duas vezes → o mesmo pedido, um só registro de reembolso.
6. `settle` → `available`; `refund` com a mesma chave duas vezes → um estorno; status final
   `refunded`.
7. `refund` antes de `available` → `409 refund_not_available`.
8. `GET /me/cart` traz `cancellationFeePercent = 10` (padrão).
9. `GET /legal/cancellation` responde com o tipo `cancellation` e o texto com "10%".
10. Pedido de outra conta → `404 order_not_found` nas três rotas.
