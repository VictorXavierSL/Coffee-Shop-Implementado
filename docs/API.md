# API — Coffee Shop (contrato 1.0.0)

Referência legível do contrato. A **fonte única** é o arquivo OpenAPI 3.0.3
[`packages/api_contract/openapi.yaml`](../packages/api_contract/openapi.yaml): este documento e
o resumo do README seguem ele. O histórico de versões está em [API_CHANGELOG.md](API_CHANGELOG.md).

Quem atende o contrato:

- **Servidor de demonstração** (`server/`, spec 002): Dart + Postgres, separado do app. É o que o
  app usa.
- **Simulador em memória** (`packages/core/lib/src/api/mock_api_client.dart`): só para os testes.

Os dois passam pela **mesma bateria de testes** (`packages/core/test/contract/`), que confere
cada resposta contra o `openapi.yaml`.

## Convenções

| Tema | Regra |
|---|---|
| Endereço base | `http://localhost:8080/v1` (web e simulador iOS) · `http://10.0.2.2:8080/v1` (emulador Android) |
| Formato | JSON (`Content-Type: application/json`); corpo até **64 KB** (`413` acima disso) |
| Versão | `1.0.0`, no cabeçalho `X-Contract-Version` de toda resposta e em `GET /health` |
| Autenticação | `Authorization: Bearer <token>` em todas as rotas, menos `POST /auth/login`, `GET /health` e `POST /demo/reset` |
| Token | Opaco e aleatório; vale **24 h** (`expiresAt`). Depois disso, ou depois do logout → `401 unauthorized` |
| Moeda | **Real (R$)**: `number` com até 2 casas (ex.: `14.90`). Os valores são calculados só pelo servidor |
| Datas | ISO 8601 em **UTC com `Z`** (ex.: `2026-12-02T14:30:00Z`); o app exibe no horário de Palmas-TO (UTC−3) |
| Tamanhos | `S`, `M`, `L` na API, exibidos como **P, M, G** |
| Paginação (próximas ondas) | `?page=1&pageSize=20` (máx. 50) → `{ "items": [...], "page", "pageSize", "total" }`. As listas da 1.0.0 vêm como `{ "items": [...] }` |
| Campos novos | Mudanças compatíveis podem acrescentar campos: o app **ignora campos desconhecidos** |
| Rotas "Simulado" | Só existem na demonstração; ver [SIMULACOES.md](SIMULACOES.md) |

## Sumário das rotas

| Método | Rota | Login | Usada por |
|---|---|---|---|
| GET | [`/health`](#get-health) | não | Aviso de fora do ar (002/004) |
| POST | [`/auth/login`](#post-authlogin) | não | Login |
| POST | [`/auth/logout`](#post-authlogout) | sim | Home (sair) |
| GET | [`/me`](#get-me) | sim | Launch, Home |
| GET | [`/categories`](#get-categories) | sim | Home |
| GET | [`/products`](#get-products) | sim | Home (grade e busca) |
| GET | [`/products/{id}`](#get-productsid) | sim | Detalhes |
| GET | [`/promotions`](#get-promotions) | sim | Home (banner) |
| POST | [`/orders/quote`](#post-ordersquote) | sim | Pedido (resumo) |
| POST | [`/orders`](#post-orders) | sim | Pedido ("Fazer pedido") |
| GET | [`/orders/{id}`](#get-ordersid) | sim | Acompanhamento |
| POST | [`/demo/orders/{id}/advance`](#post-demoordersidadvance) | sim | Acompanhamento ("Atualizar status") — **Simulado** |
| POST | [`/demo/reset`](#post-demoreset) | chave | Só demonstração — **Simulado** |

## Erros

Todo erro segue o mesmo envelope. `details` é opcional:

```json
{
  "error": {
    "code": "validation_error",
    "message": "Dados inválidos.",
    "details": { "fields": [{ "field": "email", "rule": "format" }] }
  }
}
```

| HTTP | `code` | Quando | Inter tela no app ([INTER_TELAS.md](INTER_TELAS.md)) |
|---|---|---|---|
| 400 | `validation_error` | Campo ausente, tipo errado ou fora do formato; `details.fields` diz qual e a regra | Mensagem no campo |
| 400 | `empty_cart` | Cotação ou pedido sem itens | Estado vazio do carrinho |
| 401 | `invalid_credentials` | Login com e-mail ou senha errados (mensagem genérica) | Mensagem no formulário |
| 401 | `unauthorized` | Token ausente, inválido, vencido ou depois do logout | Sessão expirada → login (o carrinho fica) |
| 403 | `demo_disabled` | Rotas `demo/*` com o modo de demonstração desligado, ou `POST /demo/reset` sem a chave certa | Mensagem curta |
| 404 | `product_not_found` | Produto inexistente | Copo vazio, "Voltar ao cardápio" |
| 404 | `order_not_found` | Pedido inexistente **ou de outro cliente** (não confirma que existe) | Copo vazio, "Ir para o início" |
| 404 | `not_found` | Rota inexistente | Copo vazio, "Ir para o início" |
| 405 | `method_not_allowed` | Rota existe, mas não com esse método | Algo deu errado (café derramado) |
| 413 | `payload_too_large` | Corpo acima de 64 KB | Algo deu errado (café derramado) |
| 415 | `unsupported_media_type` | `POST` com corpo que não é `application/json` | Algo deu errado (café derramado) |
| 422 | `invalid_item` | `productId` inexistente | Mensagem no carrinho |
| 422 | `invalid_size` | Tamanho não oferecido pelo produto | Mensagem no carrinho |
| 422 | `product_unavailable` | Produto indisponível no momento | Copo vazio, "Voltar ao cardápio" |
| 422 | `address_required` | Entrega sem endereço | Mensagem no endereço |
| 422 | `invalid_payment_method` | Forma de pagamento fora de `pix`, `credit`, `debit` | Mensagem no pagamento |
| 422 | `idempotency_key_reused` | A mesma `Idempotency-Key` com outro conteúdo de pedido | Algo deu errado, "Voltar ao carrinho" |
| 429 | `account_locked` | 5 senhas erradas seguidas para o mesmo e-mail → bloqueio de 15 min; `details.retryAfterSeconds` | Mensagem no formulário, com os minutos |
| 500 | `internal_error` | Erro inesperado (sem detalhes internos) | Algo deu errado (café derramado) |
| 503 | `service_unavailable` | Banco de dados fora do ar | Fora do ar (letreiro) |
| 0 | `network_error` | Gerado no app: sem conexão com o servidor | Fora do ar (letreiro) |
| 0 | `timeout` | Gerado no app: o servidor não respondeu em 10 s | Fora do ar (letreiro) |
| 0 | `no_internet` | Gerado no app: aparelho sem internet (DNS ou rede inalcançável; na web, `navigator.onLine`) | Sem internet (Wi-Fi de vapor); volta sozinho |

As mensagens são em português e **nunca** mostram consulta, tabela, pilha ou caminho de arquivo.
No app, toda resposta fora de 2xx vira `ApiException(statusCode, code, message, details)`.

---

## Servidor

### `GET /health`

Pública. Usada para detectar o servidor fora do ar e a volta dele.

**`200 OK`**

```json
{
  "status": "ok",
  "database": "ok",
  "contractVersion": "1.0.0",
  "serverVersion": "1.0.0",
  "time": "2026-12-02T14:30:00Z"
}
```

**`503 service_unavailable`** quando o banco está fora.

## Autenticação

### `POST /auth/login`

Pública. Login por e-mail e senha (o login por nome de usuário entra na 005).

```json
{ "email": "ana@coffee.dev", "password": "123456" }
```

| Campo | Regra |
|---|---|
| `email` | 3–254 caracteres, formato de e-mail; comparado em minúsculas |
| `password` | 6–128 caracteres |

**`200 OK`**

```json
{
  "token": "Zx8k…(43 caracteres)",
  "expiresAt": "2026-12-03T14:30:00Z",
  "user": {
    "id": "u_1",
    "name": "Ana Souza",
    "email": "ana@coffee.dev",
    "username": "ana",
    "role": "cliente",
    "avatarUrl": null,
    "memberSince": "2026-03-14T10:00:00Z",
    "address": {
      "title": "Casa",
      "line": "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO"
    }
  }
}
```

**Limite de tentativas:** as falhas são contadas pelo **e-mail digitado**, exista a conta ou não
(para o bloqueio não revelar quais e-mails têm conta). Na 5ª senha errada seguida →
`429 account_locked` por 15 minutos, inclusive para a senha certa:

```json
{
  "error": {
    "code": "account_locked",
    "message": "Muitas tentativas. Tente novamente em 15 minutos.",
    "details": { "retryAfterSeconds": 900 }
  }
}
```

Erros: `400 validation_error`, `401 invalid_credentials`, `429 account_locked`, `413`, `415`.

### `POST /auth/logout`

Encerra a sessão; o token deixa de valer. **`204 No Content`**. Erro: `401 unauthorized`.

### `GET /me`

Usuário logado (mesmo formato de `user` acima). Erro: `401 unauthorized`.

## Catálogo

### `GET /categories`

```json
{ "items": [{ "id": "machiato", "name": "Machiato" }, { "id": "latte", "name": "Latte" }, { "id": "americano", "name": "Americano" }] }
```

A aba "Todos" é montada pelo app.

### `GET /products`

| Parâmetro | Regra |
|---|---|
| `categoryId` (opcional) | `^[a-z0-9_]{1,40}$` |
| `q` (opcional) | até 60 caracteres; busca no nome e no subtítulo sem diferenciar maiúsculas; `%` e `_` são texto comum |

**`200 OK`**

```json
{
  "items": [
    {
      "id": "p_caffe_mocha",
      "name": "Caffe Mocha",
      "subtitle": "Espuma cremosa",
      "description": "Espresso com chocolate e leite vaporizado…",
      "categoryId": "latte",
      "rating": 4.8,
      "reviewCount": 230,
      "imageUrl": "assets/images/coffee_1.png",
      "sizes": [
        { "code": "S", "price": 12.90 },
        { "code": "M", "price": 14.90 },
        { "code": "L", "price": 17.90 }
      ],
      "features": ["fast_delivery", "quality_bean", "extra_milk"],
      "isAvailable": true
    }
  ]
}
```

`features`: `fast_delivery`, `quality_bean`, `extra_milk`. Erros: `400 validation_error`, `401`.

### `GET /products/{id}`

Um produto (formato acima). Erros: `400` (id fora do formato), `401`, `404 product_not_found`.

### `GET /promotions`

```json
{ "items": [{ "id": "promo_bogo", "tag": "Promo", "title": "Leve 2, pague 1", "imageUrl": "assets/images/banner.png" }] }
```

### Dados de demonstração

| Produto | Categoria | P | M | G |
|---|---|---|---|---|
| Caffe Mocha | Latte | R$ 12,90 | R$ 14,90 | R$ 17,90 |
| Flat White | Latte | R$ 10,90 | R$ 12,90 | R$ 15,90 |
| Mocha Fusi | Machiato | R$ 16,90 | R$ 18,90 | R$ 21,90 |
| Caffe Panna | Americano | R$ 13,90 | R$ 15,90 | R$ 18,90 |
| Caramel Machiato | Machiato | R$ 13,90 | R$ 15,90 | R$ 18,90 |
| Americano | Americano | R$ 7,90 | R$ 9,90 | R$ 12,90 |
| Iced Latte (indisponível) | Latte | R$ 11,90 | R$ 13,90 | R$ 16,90 |

Loja: Praça dos Girassóis, Palmas-TO. Entregador fictício: Carlos Lima, (63) 90000-0000.

## Pedidos

### `POST /orders/quote`

Calcula os valores sem criar o pedido.

```json
{
  "deliveryType": "deliver",
  "items": [{ "productId": "p_caffe_mocha", "size": "M", "quantity": 1 }]
}
```

| Campo | Regra |
|---|---|
| `deliveryType` | `deliver` ou `pick_up` |
| `items` | 1–30 itens; `productId` no formato de id, `size` `S`/`M`/`L`, `quantity` inteiro 1–20 |

**`200 OK`**

```json
{
  "subtotal": 14.90,
  "deliveryFeeOriginal": 7.00,
  "deliveryFee": 5.00,
  "discount": 2.00,
  "discountLabel": "1 desconto aplicado",
  "total": 19.90
}
```

- `subtotal` = soma de `preço do tamanho × quantidade`;
- entrega: taxa cheia **R$ 7,00**, cobrada **R$ 5,00**; retirada: sem taxa e `discountLabel: null`;
- `discount` = `deliveryFeeOriginal − deliveryFee`; `total` = `subtotal + deliveryFee`.

Erros: `400 validation_error`, `400 empty_cart`, `401`, `422 invalid_item`, `422 invalid_size`,
`422 product_unavailable`.

### `POST /orders`

Cria o pedido. Exige o cabeçalho **`Idempotency-Key`** (`^[A-Za-z0-9_-]{16,64}$`): o app gera
uma chave por tentativa de compra e a **reutiliza** se precisar repetir (ex.: a resposta se
perdeu no tempo limite).

- Mesma chave e mesmo conteúdo → devolve o **mesmo pedido** (`201`, cabeçalho
  `Idempotent-Replayed: true`), sem criar outro.
- Mesma chave com outro conteúdo → `422 idempotency_key_reused`.
- A chave vale por 24 h e é de cada cliente.

```http
POST /v1/orders
Authorization: Bearer <token>
Idempotency-Key: 4qR0b2v9Xc1mPz7LkT3sWd8YfH6nJa5e
Content-Type: application/json
```

```json
{
  "deliveryType": "deliver",
  "paymentMethod": "pix",
  "address": { "title": "Casa", "line": "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO" },
  "items": [{ "productId": "p_caffe_mocha", "size": "M", "quantity": 1 }]
}
```

| Campo | Regra |
|---|---|
| `paymentMethod` | `pix`, `credit` ou `debit` (sem dinheiro; o processamento chega na 007) |
| `address` | obrigatório na entrega: `title` 1–60 e `line` 1–160 caracteres, sem caracteres de controle |

**`201 Created`**

```json
{
  "id": "ord_1001",
  "userId": "u_1",
  "status": "placed",
  "deliveryType": "deliver",
  "address": { "title": "Casa", "line": "Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO" },
  "paymentMethod": "pix",
  "items": [{ "productId": "p_caffe_mocha", "name": "Caffe Mocha", "size": "M", "quantity": 1, "unitPrice": 14.90 }],
  "summary": {
    "subtotal": 14.90, "deliveryFeeOriginal": 7.00, "deliveryFee": 5.00,
    "discount": 2.00, "discountLabel": "1 desconto aplicado", "total": 19.90
  },
  "createdAt": "2026-12-02T14:30:00Z",
  "estimatedMinutes": 25,
  "courier": { "name": "Carlos Lima", "phone": "(63) 90000-0000" }
}
```

Na retirada, `address` e `courier` vêm `null`. Os preços do pedido são os do momento da compra.

Erros: `400 validation_error` (inclui chave ausente ou fora do formato), `400 empty_cart`, `401`,
`422 invalid_item`, `422 invalid_size`, `422 product_unavailable`, `422 address_required`,
`422 invalid_payment_method`, `422 idempotency_key_reused`.

### `GET /orders/{id}`

Consulta o pedido **do próprio cliente**. **Não altera nada**: chamar várias vezes devolve o
mesmo status. Pedido de outro cliente → `404 order_not_found`.

Status: `placed` → `preparing` → `on_the_way` → `delivered` (retirada pula `on_the_way`).

Erros: `400`, `401`, `404 order_not_found`.

## Demonstração (Simulado)

Detalhes, onde ficam e como remover: [SIMULACOES.md](SIMULACOES.md).

### `POST /demo/orders/{id}/advance`

**Simulado.** Avança **uma** etapa do pedido do próprio cliente e devolve o pedido (`200`). Em
`delivered`, devolve o pedido igual. Pedido de outro cliente → `404` e nada muda. Só funciona
com o servidor em `DEMO_MODE=true`; desligado → `403 demo_disabled`.

### `POST /demo/reset`

**Simulado.** Restaura os dados de demonstração (`204`). Só funciona com o servidor em
`DEMO_MODE=true` **e** o cabeçalho `X-Demo-Key` igual a `DEMO_RESET_KEY`; senão
`403 demo_disabled` (sem dizer se a chave estava errada).
