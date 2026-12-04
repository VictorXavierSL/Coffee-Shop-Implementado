# Contrato 1.6.0 — fatia da 025 (Painel de ADM, operação)

Todas exigem papel ADM (024). `★` = pede `X-Admin-Password` (a cada ação).

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET/POST /admin/products`, `GET/PUT/DELETE /admin/products/{id}` | `AdminProduct` (tamanhos com preço e custo, adicionais, status) | 400, 404, `409 product_sold` (excluir vendido) |
| `PUT /admin/products/{id}/image` (bytes) | `200 { imageUrl }` | 400, 413, 415 |
| `GET/POST /admin/categories`, `PUT /admin/categories/{id}` | `Category` | 400, 409 |
| `GET/POST /admin/extras`, `PUT /admin/extras/{id}` | `AdminExtra` (preço, custo, limite, disponível) | 400 |
| `GET/POST /admin/promotions`, `PUT /admin/promotions/{id}` | `AdminPromotion` | 400 |
| `GET/POST /admin/coupons`, `GET/PUT /admin/coupons/{id}` | `AdminCoupon` (+ `uses`, `discountTotal`, `compatibility {categories, sizes, products}`) | 400, `409 coupon_code_taken`, `409 coupon_locked` |
| `GET /admin/fees`, `PUT /admin/fees` ★ | `Fees { deliveryBase, deliveryBaseKm, deliveryPerKm, deliveryMax, cancellationPercent, updatedBy, updatedAt }` | 400, `403 reauth_required`, 429 |
| `GET /admin/reviews` | `{ items: ReviewQueueItem[] }` na ordem de prioridade | — |
| `GET /admin/reviews/{orderId}` | `ReviewDetail` (itens, valores, endereço, etapas, marcações) | 404 |
| `POST /admin/reviews/{orderId}/decision` | `{ decision, note }` → `200 ReviewDetail` | 400, 404, `409 review_already_decided` |

## Regras da bateria

1. Produto novo aparece no `GET /products` do cliente; `unavailable` → "café indisponível" e
   `409` ao adicionar ao carrinho; `archived` some do catálogo.
2. Excluir produto vendido → `409 product_sold`; arquivar → `200`, pedido antigo intacto.
3. Mudar o preço não muda `GET /orders/{id}` de pedido pago.
4. Cupom `GRANDE15` (categoria Gelados **e** tamanho L): gelado L aceito; gelado M recusado com a
   mensagem da 022.
5. Cupom usado: mudar o desconto → `409 coupon_locked`; encurtar `endsAt` → `200`.
6. `PUT /admin/fees` sem senha ou com senha errada → `403 reauth_required`; com senha → `200`, a
   cotação nova usa os valores e o pedido antigo mantém os dele; base > teto → `400`.
7. Fila na ordem divergência → não recebido → aguardando, mais antigo primeiro.
8. Decisão `not_delivered` numa divergência → pedido cancelado com estorno integral (inclusive a
   taxa de entrega); segunda decisão → `409 review_already_decided`.
9. Toda escrita aparece no `GET /admin/audit` com antes e depois.
10. Cliente em qualquer rota desta fatia → `403`.
