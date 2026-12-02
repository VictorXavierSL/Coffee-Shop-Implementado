# Data Model — 001 Contrato da API (parte BASE, onda 1)

Entidades **do contrato** (o que trafega no JSON). As tabelas do Postgres ficam no plano da
002 base, que segue estes formatos. Detalhe de tipos e exemplos: [contracts/openapi.yaml](contracts/openapi.yaml).

## Tipos comuns

| Tipo | Forma | Regras |
|---|---|---|
| `Money` | `number` | R$, ≥ 0, no máximo 2 casas; calculado só pelo servidor |
| `DateTime` | `string` (`date-time`) | ISO 8601 em UTC com `Z` |
| `Id` | `string` | `^[a-z0-9_]{1,40}$` (ex.: `p_caffe_mocha`, `ord_1001`, `u_1`) |
| `SizeCode` | `string` | `S` \| `M` \| `L` (exibidos como P/M/G) |
| `Page<T>` | `{ items: T[], page, pageSize, total }` | `page` ≥ 1; `pageSize` 1–50 (padrão 20) |

## Envelope de erro

| Campo | Tipo | Regras |
|---|---|---|
| `error.code` | string | estável, `snake_case`, da tabela de erros |
| `error.message` | string | em português, legível, sem detalhes internos |
| `error.details` | objeto ou ausente | opcional; `fields: [{ field, rule }]` no `validation_error`; `retryAfterSeconds` (inteiro ≥ 0) no `account_locked` |

## Versão do contrato

| Campo | Onde | Exemplo |
|---|---|---|
| `contractVersion` | `GET /health`, cabeçalho `X-Contract-Version`, `info.version` | `1.0.0` |
| Histórico | `docs/API_CHANGELOG.md` | versão, data, mudanças (compatível/incompatível) |

## Entidades da base

### User (resposta de login e `GET /me`)

| Campo | Tipo | Observação |
|---|---|---|
| `id` | Id | |
| `name` | string | 1–80 |
| `email` | string | |
| `username` | string | 3–20; usado no login pela 005 (onda 2) |
| `role` | `cliente` \| `adm` \| `entregador` | papel; rotas por papel na onda 7 |
| `avatarUrl` | string \| null | |
| `memberSince` | DateTime | |
| `address` | Address \| null | endereço padrão (Palmas-TO) |

Nunca vão na resposta: senha, hash, token de outros, dados de cartão.

### Limite de tentativas (login)

| Regra | Valor |
|---|---|
| Contado por | e-mail digitado, normalizado (minúsculo, sem espaços), **exista a conta ou não** (research R11, L2) |
| Senhas erradas seguidas para bloquear | 5 |
| Duração do bloqueio | 15 minutos |
| Resposta durante o bloqueio | `429 account_locked`, `details.retryAfterSeconds` |
| Zera o contador | login certo fora do bloqueio, ou fim do bloqueio |
| E-mail inexistente | ~~sempre `401 invalid_credentials`, sem bloqueio~~ → `401 invalid_credentials` e conta tentativa igual a um e-mail real; bcrypt falso para o tempo ser igual (2026-12-02, dono) |

### Session (resposta de login)

| Campo | Tipo | Observação |
|---|---|---|
| `token` | string | opaco, aleatório; o servidor guarda só o hash |
| `expiresAt` | DateTime | **novo** (compatível); depois dele → `401 unauthorized` |
| `user` | User | |

### Address

| Campo | Tipo | Regras |
|---|---|---|
| `title` | string | 1–60 |
| `line` | string | 1–160 |

O endereço completo (CEP, bairro, número) chega com a 014 (onda 2).

### Category

`{ id: Id, name: string }`

### Product

| Campo | Tipo | Observação |
|---|---|---|
| `id` | Id | |
| `name`, `subtitle`, `description` | string | em português |
| `categoryId` | Id | |
| `rating` | number | 0–5 |
| `reviewCount` | integer | ≥ 0 |
| `imageUrl` | string \| null | |
| `sizes` | ProductSize[] | 1–3, códigos únicos |
| `features` | string[] | `fast_delivery`, `quality_bean`, `extra_milk` |
| `isAvailable` | boolean | `false` → `422 product_unavailable` ao pedir |

Grão, perfil sensorial e ml chegam com a 006 (onda 3).

### ProductSize

`{ code: SizeCode, price: Money }`

### Promotion

`{ id: Id, tag: string, title: string, imageUrl: string | null }` — regras e cupons na 022.

### QuoteRequest / OrderRequest

| Campo | Tipo | Regras |
|---|---|---|
| `Idempotency-Key` (cabeçalho, só pedido) | string | `^[A-Za-z0-9_-]{16,64}$`, obrigatório; gerada pelo app por tentativa de compra e reutilizada nas repetições (research R11, L1) |
| `deliveryType` | `deliver` \| `pick_up` | |
| `items[]` | `{ productId: Id, size: SizeCode, quantity: 1–20 }` | 1–30 itens |
| `paymentMethod` (só pedido) | `pix` \| `credit` \| `debit` | sem dinheiro; processamento real na 007 (onda 4) |
| `address` (só pedido) | Address | obrigatório quando `deliver` |

### PriceSummary

| Campo | Tipo | Regra |
|---|---|---|
| `subtotal` | Money | soma de `unitPrice × quantity` |
| `deliveryFeeOriginal` | Money | taxa cheia (`0` na retirada) |
| `deliveryFee` | Money | taxa cobrada |
| `discount` | Money | `deliveryFeeOriginal − deliveryFee` |
| `discountLabel` | string \| null | `null` sem desconto |
| `total` | Money | `subtotal + deliveryFee` |

### Order

| Campo | Tipo | Observação |
|---|---|---|
| `id` | Id | `ord_NNNN` |
| `userId` | Id | |
| `status` | OrderStatus | |
| `deliveryType` | `deliver` \| `pick_up` | |
| `address` | Address \| null | `null` na retirada |
| `paymentMethod` | `pix` \| `credit` \| `debit` | |
| `items[]` | `{ productId, name, size, quantity, unitPrice }` | valores do momento da compra |
| `summary` | PriceSummary | |
| `createdAt` | DateTime | |
| `estimatedMinutes` | integer | ≥ 0 |
| `courier` | `{ name, phone }` \| null | fictício de Palmas-TO; `null` na retirada |

### IdempotencyRecord (só no servidor, não trafega)

| Campo | Regra |
|---|---|
| `key` + `userId` | únicos juntos; a mesma chave de outro cliente não colide |
| `requestHash` | SHA-256 do corpo normalizado; diferente com a mesma chave → `422 idempotency_key_reused` |
| `orderId` | pedido criado; a repetição devolve este pedido com `201` e `Idempotent-Replayed: true` |
| validade | 24 h |

### OrderStatus (base) — transições

```text
deliver:  placed → preparing → on_the_way → delivered
pick_up:  placed → preparing → delivered
```

Só `POST /demo/orders/{id}/advance` muda o status na base (leitura nunca muda). Em
`delivered`, o avanço responde `200` com o pedido igual (idempotente). As 5 etapas, o
cancelamento e a confirmação dupla substituem esta máquina na 016/017 (onda 5).

### Health

| Campo | Tipo | Valores |
|---|---|---|
| `status` | string | `ok` \| `degraded` |
| `database` | string | `ok` \| `down` |
| `contractVersion` | string | `1.0.0` |
| `serverVersion` | string | versão do pacote do servidor |
| `time` | DateTime | hora do servidor |

## Dados de demonstração (exemplos do contrato e seed base da 002)

Valores **propostos** (podem ser ajustados pelo dono antes do implement):

| Produto | Categoria | P | M | G |
|---|---|---|---|---|
| Caffe Mocha | Latte | 12,90 | 14,90 | 17,90 |
| Flat White | Latte | 10,90 | 12,90 | 15,90 |
| Mocha Fusi | Machiato | 16,90 | 18,90 | 21,90 |
| Caffe Panna | Americano | 13,90 | 15,90 | 18,90 |
| Caramel Machiato | Machiato | 13,90 | 15,90 | 18,90 |
| Americano | Americano | 7,90 | 9,90 | 12,90 |
| Iced Latte (indisponível) | Latte | 11,90 | 13,90 | 16,90 |

- Taxa de entrega: cheia **R$ 7,00**, cobrada **R$ 5,00** ("1 desconto aplicado"); retirada sem
  taxa. Fica numa configuração do servidor (vira configurável pelo ADM na 025).
- Conta: **Ana Souza**, `ana@coffee.dev` / usuário `ana` / senha `123456` (guardada com hash).
- Endereço da Ana: "Casa" — "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte,
  Palmas-TO". Loja: **Praça dos Girassóis**, Palmas-TO.
- Entregador fictício: **Carlos Lima**, `(63) 90000-0000` (número fictício).
