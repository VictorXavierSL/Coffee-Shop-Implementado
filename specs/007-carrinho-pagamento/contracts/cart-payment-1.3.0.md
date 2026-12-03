# Contrato 1.3.0 — fatia da 007 (carrinho e pagamento)

Primeira fatia da **onda 4** (contrato 1.2.0 → **1.3.0**, MINOR). As fatias da 015, 023, 011-A e
022-A entram na mesma versão. Vira YAML em `packages/api_contract/openapi.yaml`, com `docs/API.md`
e `docs/API_CHANGELOG.md` na mesma entrega (constitution VI). Todas as rotas exigem token (cliente
logado) e a barreira de termos (`403 terms_acceptance_required`).

## Schemas novos

```yaml
CartLine:
  required: [lineId, productId, name, imageUrl, size, quantity, unitPrice, lineTotal, isAvailable]
  lineId: Id                 # cl_...
  productId: Id
  name: string
  imageUrl: string|null
  size: SizeCode
  quantity: integer 1..20
  unitPrice: Money           # preço do tamanho (+ extras da 023)
  lineTotal: Money           # unitPrice × quantity
  isAvailable: boolean
Cart:
  required: [lines, count, deliveryType, summary, notices]
  lines: CartLine[] (máx. 30)
  count: integer             # unidades (badge)
  deliveryType: DeliveryType # a entrega usada no resumo
  summary: PriceSummary
  notices: CartNotice[]      # avisos desta resposta (022/023 usam)
CartNotice: { code: string, message: string }
SavedCard:
  required: [id, brand, last4, holderName, expiryMonth, expiryYear]
  brand: enum [visa, mastercard, elo, other]
  last4: string ^[0-9]{4}$
CardPayment:
  required: [savedCardId, cvv]
  savedCardId: Id
  cvv: string ^[0-9]{3,4}$   # nunca gravado nem devolvido
PaymentInfo:
  required: [attemptId, method, status, reason, cardBrand, cardLast4]
  status: enum [pending, approved, declined, refunded]   # a 015 acrescenta expired, cancelled
  reason: string|null
  cardBrand: string|null
  cardLast4: string|null
```

## Schemas alterados

- `OrderStatus`: + `awaiting_payment`, `not_paid`.
- `Order`: + `payment: PaymentInfo` (obrigatório na 1.3.0).
- `OrderRequest`: `items` **opcional e obsoleto** (some na 2.0.0); sem `items`, usa o carrinho do
  servidor. + `card: CardPayment` (obrigatório para `credit` e `debit`; proibido para `pix`).
  + `expectedTotal: Money` (opcional; o total que o cliente viu). Diferente do total recalculado →
  `409 total_changed` com `details.cart` (o `Cart` novo), sem criar pedido (edge case "preço
  mudou"; a 022-A usa o mesmo erro quando o cupom deixa de valer na hora de pagar).

## Rotas novas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `GET /me/cart?deliveryType=deliver\|pick_up` | — | `200 Cart` (sem carrinho → vazio) | 400, 401, 403 |
| `POST /me/cart/items` | `{productId, size, quantity}` | `200 Cart` (soma se a linha for igual) | 400 `validation_error`; 404 `product_not_found`; 422 `invalid_size`, `product_unavailable`, `quantity_limit`, `cart_full` |
| `PATCH /me/cart/items/{lineId}` | `{quantity}` (1–20) | `200 Cart` | 400; 404 `cart_line_not_found` |
| `DELETE /me/cart/items/{lineId}` | — | `200 Cart` (linha já ausente → mesmo `200`, idempotente) | 400 |
| `GET /me/cards` | — | `200 {items: SavedCard[], limit: 5}` | 401, 403 |

## Rotas alteradas

`POST /orders` (com `Idempotency-Key`, como antes):

1. Corpo sem `items` → usa o carrinho; carrinho vazio → `400 empty_cart`.
2. `credit`/`debit` sem `card` → `422 card_required`; cartão que não é da conta →
   `404 card_not_found` (mesma resposta para "não existe" e "é de outra conta").
3. Produto indisponível → `422 product_unavailable` ("Iced Latte está indisponível no momento.").
4. Entrega sem endereço → `422 address_required` (já existe).
5. Cartão: espera o banco (até 15 s) e responde `201 Order` com `payment.status` `approved`
   (`status: placed`, carrinho esvaziado), `declined` (`status: not_paid`, `reason`, carrinho
   intacto) ou `refunded` (`status: not_paid`, `reason` "Não foi possível concluir o pedido. O
   valor foi estornado.").
6. Repetição com a mesma chave → o mesmo pedido (`Idempotent-Replayed: true`), no estado em que
   estiver (pode ser `pending` se a primeira chamada ainda estiver esperando o banco).
7. `pix` → descrito na fatia da 015.

`GET /orders/{id}`: inclui `payment`; continua sem alterar nada.

## Regras para a bateria (`contract_suite.dart`, grupo "carrinho 1.3.0")

1. `GET /me/cart` de conta nova → `lines: []`, `count: 0`, `summary.total` = taxa de entrega.
2. Incluir o mesmo produto e tamanho duas vezes → uma linha com quantidade somada; tamanho
   diferente → duas linhas.
3. `PATCH` muda a quantidade e o `summary` acompanha; `DELETE` duas vezes → `200` nas duas.
4. Linha de outra conta → `404 cart_line_not_found`.
5. `POST /orders` sem `items` com o carrinho só de "sempre aprova" + cartão do seed → `201`,
   `payment.status: approved`, `GET /me/cart` vazio depois.
6. Com um "sempre recusa" → `payment.status: declined`, `status: not_paid`, carrinho intacto.
7. Com o "sempre estorna" → `payment.status: refunded`.
8. Mesma `Idempotency-Key` repetida 3 vezes → um pedido só (SC-002).
9. `credit` sem `card` → `422 card_required`; `cvv` "12a" → `400 validation_error`.
10. Corpo antigo com `items` (1.2.0) continua aceito.
11. `GET /me/cards` da usuária do seed → um cartão `visa` `4242`, sem número completo nem `cvv`
    em nenhum campo.
12. `expectedTotal` diferente do total do carrinho → `409 total_changed` com o carrinho novo e
    nenhum pedido criado.
