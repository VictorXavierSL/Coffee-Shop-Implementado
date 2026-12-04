# Contrato 1.3.0 — fatia da 022-A (promoções e cupons)

Quinta e última fatia da onda 4, na versão **1.3.0**.

## Schemas novos

```yaml
AppliedCoupon: { code: string, amount: Money, label: string }   # "Desconto (CAFE10)"
AccountCoupon:
  required: [code, rule, expiresAt, status, origin]
  status: enum [available, reserved]     # usados e expirados só na 022-B
  origin: enum [welcome, promotion, applied]
ApplyCouponRequest: { code: string maxLength 40 }
```

## Schemas alterados

- `Promotion`: + `rule: string`, `startsAt`, `endsAt` (date-time), `couponCode: string`,
  `hasProducts: boolean`, `isSaved: boolean`. `tag` e `title` continuam.
- `PriceSummary`: + `coupon: AppliedCoupon|null`. `total = subtotal + deliveryFee −
  coupon.amount`, nunca abaixo de 1.00. `discount`/`discountLabel` continuam sendo o desconto da
  taxa de entrega.
- `Cart`: + `coupon: AppliedCoupon|null` (o mesmo de `summary.coupon`).
- `CartNotice.code`: + `coupon_removed`.
- `Order`: `summary.coupon` gravado no momento do pedido.

## Rotas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `GET /promotions` (alterada) | — | `200 {items: Promotion[]}` só ativas, em ordem de destaque | 401, 403 |
| `GET /promotions/{id}/products` | — | `200 {items: Product[]}` (participantes; sem lista = todos os disponíveis) | 400, 404 `promotion_not_found` |
| `GET /me/coupons` | — | `200 {items: AccountCoupon[]}` só disponíveis e reservados, que vencem antes primeiro | 401, 403 |
| `PUT /me/coupons/{code}` | — | `200 AccountCoupon` (salvar; repetir → mesmo) | 400; 404 `coupon_not_found`; 422 `coupon_expired` |
| `PUT /me/cart/coupon` | `ApplyCouponRequest` | `200 Cart` com o cupom (troca o atual) | 400; 422 `coupon_not_found`, `coupon_not_started`, `coupon_expired`, `coupon_already_used`, `coupon_no_products`, `coupon_min_not_met`; 429 `too_many_attempts` |
| `DELETE /me/cart/coupon` | — | `200 Cart` sem cupom (idempotente) | 401, 403 |
| `POST /orders` (alterada) | — | grava o cupom e reserva; cupom que deixou de valer → `409 total_changed` com o carrinho sem cupom e o aviso | — |

As mensagens de cada recusa são as da FR-007; `coupon_not_found` vale também para o cupom de outra
conta.

## Regras para a bateria (grupo "cupons 1.3.0")

1. 2 Caffe Mocha M (R$ 29,80) + `CAFE10` → `coupon.amount == 2.98`, total recalculado.
2. `" cafe10 "` → aplicado como `CAFE10`.
3. Baixar o carrinho para menos de R$ 20,00 → resposta sem cupom e `notices` com
   `coupon_removed` e a mensagem da US1 cenário 4.
4. `VENCIDO` → `coupon_expired`; `EMBREVE` → `coupon_not_started` com a data; `NAOEXISTE` →
   `coupon_not_found`; `BEMVINDO10` de outra conta → `coupon_not_found`.
5. `LEVE2` com carrinho só de Americano → `coupon_no_products`; com Caffe Mocha → 50% só sobre a
   linha dele.
6. `MENOS5` com entrega → `total == subtotal + deliveryFee − 5.00` (a taxa nunca é reduzida). O
   piso de R$ 1,00 (produtos de R$ 4,90 com retirada → total 1.00) é coberto pelo teste de unidade
   do `CouponPricing`, porque o seed não tem café tão barato.
7. Aplicar outro cupom troca o atual (um por pedido).
8. Pedido aprovado com `CAFE10` → `GET /me/coupons` sem ele e nova aplicação →
   `coupon_already_used`; pedido recusado → o cupom continua aplicado e disponível.
9. Dois pedidos simultâneos com o mesmo cupom → só um passa da criação (`coupon_already_used` no
   outro).
10. 10 códigos inexistentes → 11º com `429 too_many_attempts`; durante o bloqueio, um cupom da
    carteira ainda aplica.
11. Conta nova (cadastro, Google ou Apple) → `GET /me/coupons` com `BEMVINDO10`, `origin:
    welcome`, vencendo em 30 dias.
12. `GET /promotions` → só ativas, a do banner primeiro, cada uma com `couponCode`; `PUT
    /me/coupons/LEVE2` duas vezes → `200` nas duas e `isSaved: true` na lista.
