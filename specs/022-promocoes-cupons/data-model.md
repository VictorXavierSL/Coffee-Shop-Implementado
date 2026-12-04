# Data Model: Promoções e Cupons — parte A (022-A, onda 4)

Migração `server/migrations/010_coupons.sql`. Depende da `007_cart_payment.sql`.

## Tabelas novas

### `coupons`

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `cp_<seq>` |
| `code` | TEXT único | `^[A-Z0-9]{4,20}$` (já normalizado) |
| `kind` | TEXT | `percent` ou `fixed` |
| `value` | NUMERIC(10,2) | percent 1–100; fixed > 0 (R$) |
| `min_products_total` | NUMERIC(10,2) NULL | valor mínimo de produtos |
| `starts_at`, `ends_at` | TIMESTAMPTZ | validade |
| `uses_per_account` | INT | padrão 1 |
| `is_public` | BOOLEAN | `false` = só das contas que o têm na carteira |
| `first_order_only` | BOOLEAN | boas-vindas |
| `rule_text` | TEXT | regra em linguagem simples ("10% nos cafés a partir de R$ 20,00") |

Boas-vindas: um cupom-modelo `BEMVINDO10` (`is_public = false`); a validade de 30 dias é **da
carteira** (`account_coupons.expires_at`), não do modelo.

### `coupon_products`

`(coupon_id, product_id)` PK: cafés participantes; sem linhas = todos. (Tipo e tamanho da 025 →
onda 7.)

### `account_coupons` (carteira)

| Coluna | Tipo | Regra |
|---|---|---|
| `user_id` | TEXT → `users(id)` ON DELETE CASCADE | |
| `coupon_id` | TEXT → `coupons(id)` | |
| `origin` | TEXT | `welcome`, `promotion`, `applied` (público aplicado pela primeira vez) |
| `status` | TEXT | `available`, `reserved`, `used` |
| `uses` | INT | usos aprovados |
| `reserved_order_id` | TEXT NULL → `orders(id)` | research R7 |
| `expires_at` | TIMESTAMPTZ NULL | só boas-vindas (30 dias); senão vale a do cupom |
| `used_order_id`, `used_at` | NULL | |
| `created_at` | TIMESTAMPTZ | |

PK `(user_id, coupon_id)`. "Expirado" é calculado (`now > validade`), não gravado.

### `coupon_attempts`

`(user_id, created_at)`, índice `(user_id, created_at DESC)`; apagadas depois de 24 h.

## Tabelas alteradas

- `promotions`: + `rule_text`, `starts_at`, `ends_at`, `coupon_id` (NOT NULL depois do seed),
  `image_key` (ilustração do DS quando `image_url` é nulo).
- `carts`: + `coupon_id TEXT NULL`.
- `orders`: + `coupon_code TEXT NULL`, `coupon_discount NUMERIC(10,2) NOT NULL DEFAULT 0`.

## Seed (FR-013, documentado no README)

| Código | Regra | Caso |
|---|---|---|
| `CAFE10` | 10% nos produtos, a partir de R$ 20,00 | percentual + mínimo (US1) |
| `MENOS5` | R$ 5,00 de desconto | valor fixo |
| `LEVE2` | 50% nos cafés da promoção "Leve 2, pague 1" (Caffe Mocha e Flat White), também com 1 unidade (confirmado pelo dono, 2026-12-03) | cafés específicos (banner atual) |
| `VENCIDO` | 15%, terminou ontem | expirado |
| `EMBREVE` | 15%, começa daqui a 7 dias | ainda não começou |
| `BEMVINDO10` | 10% no primeiro pedido, 30 dias, só da conta | boas-vindas (Bia, Caio, Davi e toda conta nova) |

Promoções ativas: "Leve 2, pague 1" (`LEVE2`, destaque 1, banner atual) e "10% para o seu café"
(`CAFE10`).

## No app (`packages/core`)

| Modelo | Campos |
|---|---|
| `Promotion` | + `rule`, `startsAt`, `endsAt`, `couponCode`, `hasProducts`, `isSaved` |
| `AccountCoupon` | `code`, `rule`, `expiresAt`, `status`, `origin` |
| `AppliedCoupon` (em `Cart` e `PriceSummary.coupon`) | `code`, `amount`, `label` ("Desconto (CAFE10)") |
| `CouponRepository` | `wallet()`, `save(code)`, `apply(code)`, `remove()` |
| `PromotionRepository` | `active()`, `products(promotionId)` |
