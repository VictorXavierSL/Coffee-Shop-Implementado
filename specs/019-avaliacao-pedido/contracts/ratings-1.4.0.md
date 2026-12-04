# Contrato 1.4.0 — fatia da 019 (avaliações do pedido e dos cafés)

Sexta fatia da **onda 5**. Rotas com token e barreira de termos.

## Schemas novos e alterados

```yaml
RatingRequest:
  required: [rating]
  rating: integer 1..5
  comment: string|null   # até 250 caracteres como o cliente vê; controle e invisíveis removidos
MyReview:
  required: [rating, comment, status, updatedAt]
  rating: integer 1..5
  comment: string|null
  status: enum [visible, hidden]     # hidden = "Oculta pela moderação" (026)
  updatedAt: date-time
Review.verifiedPurchase: boolean     # obrigatório na 1.4.0 (selo "Comprou este café")
ProductDetail.myReview: MyReview|null
ProductDetail.canReview: boolean     # comprou e recebeu
OrderRatingState:
  required: [orderRated, rating, pendingProductIds]
  orderRated: boolean
  rating: MyReview|null
  pendingProductIds: Id[]            # cafés do pedido ainda sem avaliação
Order.rating: OrderRatingState|null  # null se o pedido não foi recebido
```

## Rotas novas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `PUT /me/reviews/products/{productId}` | `RatingRequest` | `200 MyReview` (cria ou edita; idempotente) | 401, 403, `404 product_not_found`, `403 review_not_allowed` (não comprou), `400 validation_error` |
| `PUT /orders/{id}/rating` | `RatingRequest` | `200 MyReview` (idempotente) | 401, 403, `404 order_not_found`, `409 order_not_received`, `400 validation_error` |

## Regras para a bateria

1. Café nunca recebido → `canReview = false`; `PUT` → `403 review_not_allowed`.
2. Pedido recebido com o café → `canReview = true`; `PUT` cria; repetir com outra nota edita (uma
   só avaliação, `reviewCount` não muda).
3. A avaliação aparece em `/products/{id}/reviews` com `verifiedPurchase = true`, e a média muda.
4. `PUT /orders/{id}/rating` num pedido `on_the_way` → `409 order_not_received`; num recebido cria
   e `Order.rating.orderRated = true`.
5. A avaliação do pedido não aparece em nenhuma rota de produto.
6. Comentário com 251 caracteres → `400 validation_error`; com 250 emojis → aceito; só espaços → salvo com
   `comment = null`.
7. Comentário `<script>alert(1)</script>` → salvo e devolvido **igual**, como texto (a proteção é
   na exibição); `' OR '1'='1` → salvo como texto, sem efeito no banco.
8. Caracteres invisíveis (U+200B, U+202E) → removidos na resposta.
9. Pedido de outra conta → `404 order_not_found`.
