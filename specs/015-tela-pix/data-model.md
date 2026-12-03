# Data Model: Tela do Pix (015, onda 4)

Migração `server/migrations/008_pix.sql`. Depende da `007_cart_payment.sql`.

## Tabela nova `pix_charges`

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `pix_<seq>` |
| `order_id` | TEXT → `orders(id)` ON DELETE CASCADE | |
| `attempt_id` | TEXT → `payment_attempts(id)` | tentativa da 007 (`method = pix`) |
| `txid` | TEXT | `^[A-Za-z0-9]{25}$`, único |
| `code` | TEXT | BR Code completo (research R2) |
| `amount` | NUMERIC(10,2) | total do pedido no momento da cobrança |
| `status` | TEXT | `awaiting`, `paid`, `declined`, `expired`, `cancelled` |
| `outcome` | TEXT | `paid` ou `declined`, sorteado na criação (nunca exposto) |
| `settles_at` | TIMESTAMPTZ | quando o banco simulado responde |
| `expires_at` | TIMESTAMPTZ | criação + `PIX_EXPIRY_SECONDS` |
| `created_at`, `finished_at` | TIMESTAMPTZ | |

Índices: único parcial `(order_id) WHERE status = 'awaiting'` (FR-011); `(status, settles_at)` e
`(status, expires_at)` para o `PixSettler`.

## Tabelas alteradas

- `payment_attempts.status`: + `expired`, `cancelled`.

## Transições

```text
awaiting --settles_at, outcome=paid--> paid       (pedido placed, carrinho vazio, cupom consumido)
awaiting --settles_at, outcome=declined--> declined (pedido not_paid)
awaiting --expires_at--> expired                  (pedido not_paid; nada cobrado)
awaiting --cancel--> cancelled                    (pedido not_paid)
expired|awaiting --renew--> cancelled + nova awaiting (pedido volta a awaiting_payment)
```

O primeiro que travar a linha decide (`FOR UPDATE`); estados finais nunca mudam.

## Configuração nova (`.env.example`)

| Variável | Padrão | Para quê |
|---|---|---|
| `PIX_EXPIRY_SECONDS` | `600` | prazo do Pix (10 min) |
| `PIX_SETTLE_SECONDS` | `5-15` | quando o banco simulado confirma ou nega |

## No app (`packages/core`)

| Modelo | Campos |
|---|---|
| `PixCharge` | `orderId`, `status` (`awaiting`, `paid`, `declined`, `expired`, `cancelled`), `amount`, `code`, `qr` (`QrMatrix`), `expiresAt`, `secondsLeft` |
| `QrMatrix` | `size`, `rows` (lista de `String` de `0`/`1`); `isDark(x, y)` |
| `PendingPayment` | `orderId`, `method`, `expiresAt` (dentro de `Cart`) |
| `PaymentInfo.status` | + `expired`, `cancelled` |
