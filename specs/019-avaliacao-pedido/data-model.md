# Data Model: Avaliação do Pedido e dos Cafés (019, onda 5)

## Servidor — migração `015_ratings.sql`

```sql
ALTER TABLE product_reviews
  ADD COLUMN order_id  TEXT NULL REFERENCES orders (id) ON DELETE SET NULL,  -- pedido de origem (o mais recente)
  ADD COLUMN status    TEXT NOT NULL DEFAULT 'visible' CHECK (status IN ('visible','hidden'));  -- moderação (026)

CREATE TABLE order_ratings (
  order_id    TEXT PRIMARY KEY REFERENCES orders (id) ON DELETE CASCADE,
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  rating      SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     TEXT NULL CHECK (comment IS NULL OR (char_length(comment) BETWEEN 1 AND 1000 AND btrim(comment) <> '')),
  created_at  TIMESTAMPTZ NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL
);
```

O `CHECK` do banco usa `char_length` (pontos de código), mais folgado que os 250 graphemes do
servidor (um emoji pode ter vários pontos); o limite que vale é o do servidor (research R4). Na
`product_reviews` o `CHECK` atual (250) é trocado pelo mesmo limite folgado (1000) na migração.

Avaliações do seed (006) ficam com `order_id` nulo e continuam na média; o selo "Comprou este
café" só aparece quando há um pedido recebido do autor com aquele café.

## Contrato (1.4.0, fatia 019) — ver [contracts/ratings-1.4.0.md](contracts/ratings-1.4.0.md)

- `Review.verifiedPurchase: boolean`.
- `MyReview { rating, comment, status: visible | hidden, updatedAt }`.
- `ProductDetail.myReview: MyReview|null`, `ProductDetail.canReview: boolean`.
- `OrderRatingState { orderRated, rating: MyReview|null, pendingProductIds: Id[] }` em
  `Order.rating` (null se o pedido não foi recebido).
- `RatingRequest { rating: 1..5, comment: string|null (≤ 250) }`.

## Core

- Modelos acima; `ReviewRepository.saveProductReview(productId, req)`,
  `OrderRepository.saveRating(orderId, req)`.
- `ReviewText.count(text)` (graphemes) e `ReviewText.clip(text)` puros, para o contador "N/250".

## Design System

- `StarRating` existente (006) em modo de entrada (toque e arrastar, acessível).
- `RatingForm` (VM + Factory + Component): estrelas, campo com contador, erro e botão com loading.
