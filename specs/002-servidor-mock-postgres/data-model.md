# Data Model — 002 Servidor (parte BASE, onda 1)

Tabelas do Postgres da base. Os formatos de saída seguem o contrato 1.0.0
([../001-contrato-api/data-model.md](../001-contrato-api/data-model.md)). Dinheiro: `NUMERIC(10,2)`
no banco, centavos (`int`) no código. Datas: `TIMESTAMPTZ` (saída em UTC com `Z`). Ids de texto
seguem `^[a-z0-9_]{1,40}$`.

Migração `server/migrations/001_base.sql`:

## users

| Coluna | Tipo | Regras |
|---|---|---|
| `id` | `TEXT PK` | `u_1`… |
| `name` | `TEXT NOT NULL` | 1–80 |
| `email` | `TEXT NOT NULL UNIQUE` | minúsculo, até 254 |
| `username` | `TEXT NOT NULL UNIQUE` | 3–20 (login por usuário na 005) |
| `password_hash` | `TEXT NOT NULL` | bcrypt; nunca sai em resposta nem log |
| `role` | `TEXT NOT NULL DEFAULT 'cliente'` | `CHECK (role IN ('cliente','adm','entregador'))` |
| `avatar_url` | `TEXT NULL` | |
| `address_title` | `TEXT NULL` | 1–60 |
| `address_line` | `TEXT NULL` | 1–160 |
| `member_since` | `TIMESTAMPTZ NOT NULL` | |

## login_attempts

Limite de tentativas contado pelo **e-mail digitado**, exista a conta ou não (001 research R11 L2).
~~Colunas `users.failed_attempts` e `users.locked_until`~~ → esta tabela (2026-12-02, decisão do
dono: a conta não pode revelar se existe).

| Coluna | Tipo | Regras |
|---|---|---|
| `identifier` | `TEXT PK` | e-mail normalizado (minúsculo, sem espaços), até 254 |
| `failed_attempts` | `INT NOT NULL DEFAULT 0` | senhas erradas seguidas; zera no login certo e no fim do bloqueio |
| `locked_until` | `TIMESTAMPTZ NULL` | fim do bloqueio de 15 min |
| `updated_at` | `TIMESTAMPTZ NOT NULL DEFAULT now()` | linhas sem bloqueio e sem uso há 24 h são apagadas na subida e no reset |

Atualização: `INSERT … ON CONFLICT (identifier) DO UPDATE SET failed_attempts = … + 1 …
RETURNING` (atômico, não perde contagem em requisições simultâneas).

## sessions

| Coluna | Tipo | Regras |
|---|---|---|
| `token_hash` | `TEXT PK` | SHA-256 do token |
| `user_id` | `TEXT NOT NULL REFERENCES users ON DELETE CASCADE` | |
| `created_at` | `TIMESTAMPTZ NOT NULL DEFAULT now()` | |
| `expires_at` | `TIMESTAMPTZ NOT NULL` | `created_at + SESSION_TTL_HOURS` |
| `revoked_at` | `TIMESTAMPTZ NULL` | preenchido no logout |

Sessão válida: `revoked_at IS NULL AND expires_at > now()`.

## categories

`id TEXT PK`, `name TEXT NOT NULL`, `position INT NOT NULL` (ordem das abas).

## products

| Coluna | Tipo | Regras |
|---|---|---|
| `id` | `TEXT PK` | |
| `category_id` | `TEXT NOT NULL REFERENCES categories` | |
| `name`, `subtitle`, `description` | `TEXT NOT NULL` | português |
| `rating` | `NUMERIC(2,1) NOT NULL` | 0–5 |
| `review_count` | `INT NOT NULL` | ≥ 0 |
| `image_url` | `TEXT NULL` | |
| `features` | `TEXT[] NOT NULL` | `fast_delivery`, `quality_bean`, `extra_milk` |
| `is_available` | `BOOLEAN NOT NULL` | |
| `position` | `INT NOT NULL` | ordem na grade |

## product_sizes

`product_id TEXT REFERENCES products ON DELETE CASCADE`, `code TEXT CHECK (code IN ('S','M','L'))`,
`price NUMERIC(10,2) NOT NULL CHECK (price >= 0)`, `PRIMARY KEY (product_id, code)`.
(ml por tamanho chega na 006.)

## promotions

`id TEXT PK`, `tag TEXT NOT NULL`, `title TEXT NOT NULL`, `image_url TEXT NULL`, `position INT`.

## settings

`key TEXT PK`, `value TEXT NOT NULL`. Base: `delivery_fee_original = 7.00`,
`delivery_fee = 5.00`, `delivery_discount_label = 1 desconto aplicado`, `store_name = Coffee
Shop — Praça dos Girassóis`, `courier_name = Carlos Lima`, `courier_phone = (63) 90000-0000`.
(A 025 transforma as taxas em configuração do ADM.)

## orders

| Coluna | Tipo | Regras |
|---|---|---|
| `id` | `TEXT PK` | `ord_` + sequência `order_seq` (começa em 1001) |
| `user_id` | `TEXT NOT NULL REFERENCES users` | |
| `status` | `TEXT NOT NULL` | `CHECK (status IN ('placed','preparing','on_the_way','delivered'))` |
| `delivery_type` | `TEXT NOT NULL` | `deliver` \| `pick_up` |
| `address_title`, `address_line` | `TEXT NULL` | obrigatórios quando `deliver` (`CHECK`) |
| `payment_method` | `TEXT NOT NULL` | `pix` \| `credit` \| `debit` |
| `subtotal`, `delivery_fee_original`, `delivery_fee`, `discount`, `total` | `NUMERIC(10,2) NOT NULL` | do momento da compra |
| `discount_label` | `TEXT NULL` | |
| `estimated_minutes` | `INT NOT NULL` | ≥ 0 |
| `courier_name`, `courier_phone` | `TEXT NULL` | `NULL` na retirada |
| `created_at` | `TIMESTAMPTZ NOT NULL DEFAULT now()` | |

## order_items

`order_id TEXT REFERENCES orders ON DELETE CASCADE`, `line INT`, `product_id TEXT`,
`name TEXT`, `size TEXT`, `quantity INT CHECK (quantity BETWEEN 1 AND 20)`,
`unit_price NUMERIC(10,2)`, `PRIMARY KEY (order_id, line)`. Nome e preço copiados no momento da
compra.

## idempotency_keys

Pedido idempotente (001 research R11 L1; 001 data-model: IdempotencyRecord).

| Coluna | Tipo | Regras |
|---|---|---|
| `user_id` | `TEXT NOT NULL REFERENCES users ON DELETE CASCADE` | |
| `key` | `TEXT NOT NULL` | `^[A-Za-z0-9_-]{16,64}$` |
| `request_hash` | `TEXT NOT NULL` | SHA-256 do corpo normalizado |
| `order_id` | `TEXT NOT NULL REFERENCES orders ON DELETE CASCADE` | |
| `created_at` | `TIMESTAMPTZ NOT NULL DEFAULT now()` | válida por 24 h |

`PRIMARY KEY (user_id, key)`. Gravada **na mesma transação** do pedido; uma segunda requisição
simultânea com a mesma chave espera a primeira (trava do índice único) e devolve o mesmo pedido.

## schema_migrations

`version TEXT PK`, `applied_at TIMESTAMPTZ NOT NULL DEFAULT now()`.

## Regras de negócio da base (no servidor)

- **Preço**: `unit_price` = preço do tamanho; `subtotal = Σ unit_price × quantity`; entrega:
  `delivery_fee_original`/`delivery_fee` das `settings`, `discount = original − cobrada`,
  `discount_label` só quando há desconto; retirada: taxas `0` e rótulo `null`;
  `total = subtotal + delivery_fee`. Tudo em centavos.
- **Pedido**: produto inexistente ou quantidade inválida → `422 invalid_item`; tamanho que o
  produto não tem → `422 invalid_size`; produto indisponível → `422 product_unavailable`;
  entrega sem endereço → `422 address_required`; sem itens → `400 empty_cart`.
  Chave de idempotência: sem chave/fora do formato → `400 validation_error`; mesma chave e mesmo
  `request_hash` → o mesmo pedido (`201`, `Idempotent-Replayed: true`); mesma chave com outro
  hash → `422 idempotency_key_reused`.
- **Status**: só `POST /demo/orders/{id}/advance` muda (com `SELECT … FOR UPDATE` do pedido e
  revalidação da transição depois da trava — 001 research R11 L6), seguindo a máquina da
  [001 data-model](../001-contrato-api/data-model.md#orderstatus-base--transições); o tempo
  estimado começa em 10 min (entrega) ou 5 min (retirada) e cai 3 min por etapa (mínimo 1; 0 em
  `delivered`).

## Seed base

- Categorias: Machiato, Latte, Americano.
- 7 produtos com os preços aceitos (001 data-model), Iced Latte indisponível.
- 1 promoção: "Leve 2, pague 1".
- Ana Souza (`ana@coffee.dev`, `ana`, senha `123456` com hash gerado no seed, `cliente`),
  endereço "Casa — Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO".
- 2 pedidos de histórico da Ana: `ord_1001` entrega `delivered` e `ord_1002` retirada
  `delivered`.
