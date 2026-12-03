# Contrato 1.3.0 — fatia da 015 (Pix)

Segunda fatia da onda 4, na mesma versão **1.3.0** da 007. Todas as rotas exigem token e a
barreira de termos.

## Schemas novos

```yaml
QrMatrix:
  required: [size, rows]
  size: integer 21..177
  rows: string[]            # size linhas, cada uma com size caracteres 0/1 (1 = módulo escuro)
PixCharge:
  required: [orderId, status, amount, code, qr, expiresAt, secondsLeft, isDemo]
  orderId: Id
  status: enum [awaiting, paid, declined, expired, cancelled]
  amount: Money
  code: string              # BR Code "copia e cola"; qr representa exatamente este texto
  qr: QrMatrix
  expiresAt: date-time
  secondsLeft: integer >= 0 # calculado pelo servidor
  isDemo: boolean           # sempre true nesta fase (etiqueta "Demonstração")
PendingPayment:
  required: [orderId, method, expiresAt]
  method: enum [pix]
```

## Schemas alterados

- `PaymentInfo.status`: + `expired`, `cancelled`.
- `Order`: + `pix: PixCharge|null` (só quando `paymentMethod = pix`; a cobrança mais recente).
- `Cart`: + `pendingPayment: PendingPayment|null` (Pix `awaiting` no prazo, da própria conta).

## Rotas

| Método e caminho | Resposta | Erros |
|---|---|---|
| `POST /orders` com `paymentMethod: pix` | `201 Order` com `status: awaiting_payment`, `payment.status: pending` e `pix` preenchido; não espera o banco | os da 007; `409 pending_payment` (já há Pix valendo para esta conta, com `details.orderId`) |
| `GET /orders/{id}/pix` | `200 PixCharge` (só lê) | 400, 404 `order_not_found` (inclui outra conta), 404 `pix_not_found` (pedido sem Pix) |
| `POST /orders/{id}/pix/renew` | `201 PixCharge` novo (código e prazo novos) | 404; `409 pix_already_paid`; `409 pix_not_renewable` (negado ou cancelado) |
| `POST /orders/{id}/pix/cancel` | `200 PixCharge` (`cancelled`; repetir → mesmo) | 404; `409 pix_already_paid` |
| `POST /demo/orders/{id}/pix/settle` | `200 PixCharge` (resposta do banco antecipada; o resultado continua o sorteado) | 403 `demo_disabled`; 404; `409 pix_not_awaiting` |

## Regras para a bateria (grupo "pix 1.3.0")

Servidor e simulador de teste com `PIX_EXPIRY_SECONDS=2` e `PIX_SETTLE_SECONDS=30`: a liquidação
só acontece pelo atalho `settle`, e a expiração em 2 s.

1. `POST /orders` Pix → `201`, `pix.code` começa com `000201`, termina com `6304` + 4 hex, e o CRC
   confere; `pix.qr.rows.length == pix.qr.size`.
2. Duas chamadas com a mesma `Idempotency-Key` → o mesmo pedido e o mesmo `pix.code`.
3. `GET /orders/{id}/pix` duas vezes → mesmo estado e `secondsLeft` não aumenta (não altera nada).
4. `settle` com carrinho "sempre aprova" → depois de ≤ 2 s, `status: paid`, pedido `placed`,
   carrinho vazio.
5. `settle` com "sempre recusa" → `declined`, pedido `not_paid`, carrinho intacto.
6. `cancel` → `cancelled`; repetir → mesmo; `renew` depois de `cancelled` → `409 pix_not_renewable`.
7. Prazo curto (`PIX_EXPIRY_SECONDS=2` no teste) → `expired`; `renew` → código diferente,
   `awaiting`, `secondsLeft` reiniciado.
8. Outra conta → `404 order_not_found` em todas as rotas.
9. Com Pix valendo, `GET /me/cart` traz `pendingPayment.orderId`; novo `POST /orders` →
   `409 pending_payment`.
