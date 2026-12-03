# Data Model: Carrinho e Pagamento (007, onda 4)

Migração `server/migrations/007_cart_payment.sql`. Valores em R$ (`NUMERIC(10,2)`), datas em
`TIMESTAMPTZ` UTC. Toda consulta é parametrizada (research R9).

## Tabelas novas

### `carts`

| Coluna | Tipo | Regra |
|---|---|---|
| `user_id` | TEXT PK → `users(id)` ON DELETE CASCADE | um carrinho por conta |
| `updated_at` | TIMESTAMPTZ | muda a cada alteração |

### `cart_lines`

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `cl_<seq>` |
| `user_id` | TEXT → `carts(user_id)` ON DELETE CASCADE | dono |
| `product_id` | TEXT → `products(id)` | |
| `size` | TEXT | `S`, `M`, `L` |
| `quantity` | INT | 1–20 |
| `merge_key` | TEXT | `produto|tamanho|personalização canônica` (a 023 preenche a parte da personalização; até lá `produto|tamanho|`) |
| `position` | INT | ordem de inclusão |
| `created_at` | TIMESTAMPTZ | |

Únicos: `(user_id, merge_key)`. Limite: 30 linhas por carrinho (`422 cart_full`).

### `payment_attempts`

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `pay_<seq>` |
| `order_id` | TEXT → `orders(id)` ON DELETE CASCADE | uma tentativa por pedido (cada "Fazer pedido" novo cria pedido e tentativa novos) |
| `method` | TEXT | `pix`, `credit`, `debit` |
| `amount` | NUMERIC(10,2) | total do pedido |
| `status` | TEXT | `pending`, `approved`, `declined`, `refunded` (+ `expired`, `cancelled` da 015) |
| `reason` | TEXT NULL | texto para o cliente, quando não aprovado |
| `card_brand` | TEXT NULL | `visa`, `mastercard`, `elo`, `other` |
| `card_last4` | TEXT NULL | `^[0-9]{4}$` |
| `created_at`, `decided_at` | TIMESTAMPTZ | |

### `refunds`

| Coluna | Tipo | Regra |
|---|---|---|
| `attempt_id` | TEXT PK → `payment_attempts(id)` | um estorno por tentativa |
| `amount` | NUMERIC(10,2) | |
| `reason` | TEXT | `confirmation_failed`, `timeout` (017 acrescenta `cancelled`) |
| `created_at` | TIMESTAMPTZ | |

### `saved_cards` (leitura na 007; cadastro na 011-A)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | TEXT PK | `card_<seq>` |
| `user_id` | TEXT → `users(id)` ON DELETE CASCADE | |
| `brand` | TEXT | `visa`, `mastercard`, `elo`, `other` |
| `last4` | TEXT | `^[0-9]{4}$` |
| `holder_name` | TEXT | 2–26 caracteres |
| `expiry_month` | INT | 1–12 |
| `expiry_year` | INT | 4 dígitos |
| `created_at` | TIMESTAMPTZ | |

Nunca há coluna para número completo nem código de segurança (FR-012, 011 FR-003).

## Tabelas alteradas

- `orders.status`: CHECK passa a aceitar `awaiting_payment` e `not_paid` (research R3).
- `orders`: `payment_attempt_id TEXT NULL`.
- `products`: `payment_scenario TEXT NULL CHECK (payment_scenario IN ('always_approve', 'always_decline', 'refund_after_approval'))`, **interna**.
- `settings`: nada novo (as configurações de pagamento vêm do `.env`).

## Seed

- Cenários (research R4): `p_caffe_mocha` e `p_americano` → `always_approve`; `p_mocha_fusi` →
  `always_decline`; `p_caffe_panna` → `refund_after_approval`; demais → nulo.
- Cartão salvo da usuária de demonstração `u_1`: Visa, `4242`, "ANA SOUZA", 12/2030.
- Carrinhos vazios. Os pedidos antigos do seed continuam `placed`/`delivered`, com tentativa
  `approved` criada pelo upgrade.
- `upgradeIfOutdated`: restaura o seed quando há contas e `p_mocha_fusi` está sem a marca de
  cenário (mesmo padrão da onda 3).

## Regras de negócio

- **Somar linhas**: incluir item com `merge_key` igual soma a quantidade (máximo 20; acima →
  `422 quantity_limit`).
- **Preço do carrinho**: sempre recalculado do banco a cada leitura (preço do tamanho ×
  quantidade, + extras da 023, − cupom da 022-A). `Cart.summary` usa a mesma `PriceSummary` do
  pedido, com a entrega escolhida (`deliveryType`, padrão `deliver`).
- **Produto indisponível no carrinho**: a linha continua, com `isAvailable: false`; `POST /orders`
  recusa com `422 product_unavailable` citando o nome (edge case "produto ficou indisponível").
- **Preço mudou**: vale o recalculado; a tela mostra o total do servidor antes de confirmar.
- **Pagamento aprovado**: na mesma transação, pedido `placed`, tentativa `approved`, carrinho
  esvaziado (e cupom consumido, 022-A).
- **Recusado / estornado**: pedido `not_paid`, carrinho intacto.

## Configuração nova do servidor (`.env.example`)

| Variável | Padrão | Para quê |
|---|---|---|
| `PAYMENT_APPROVAL_RATE` | `0.8` | chance de aprovar os produtos comuns (0 a 1) |
| `PAYMENT_SIMULATION` | `scenarios` | `scenarios` usa as marcas dos produtos; `random` ignora as marcas (como remover, FR-009) |
| `PAYMENT_DELAY_MS` | `1000-3000` | espera simulada do banco |
| `PAYMENT_TIMEOUT_MS` | `15000` | tempo limite; estourou → estorno |

## No app (`packages/core`)

| Modelo | Campos |
|---|---|
| `Cart` | `lines`, `summary` (`PriceSummary`), `deliveryType`, `count`, `notices`, (022) `coupon`, (015) `pendingPayment` |
| `CartLine` | `lineId`, `productId`, `name`, `imageUrl`, `size`, `quantity`, `unitPrice`, `lineTotal`, `isAvailable`, (023) `customization`, `customizationSummary` |
| `CartNotice` | `code`, `message` |
| `SavedCard` | `id`, `brand`, `last4`, `holderName`, `expiryMonth`, `expiryYear`; `label` → "Visa •••• 4242" |
| `PaymentInfo` | `attemptId`, `method`, `status`, `reason`, `cardBrand`, `cardLast4` |
| `Order` | + `payment` |
| `OrderStatus` | + `awaitingPayment`, `notPaid` (desconhecido → `notPaid`, ignorado na lista) |

`CartStore` deixa de calcular: guarda o último `Cart` do servidor (`replace`, `clear` no logout) e
avisa a barra (badge = `count`), o painel e a tela completa.
