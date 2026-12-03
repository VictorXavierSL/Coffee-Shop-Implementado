# Histórico do contrato da API

Fonte única: [`packages/api_contract/openapi.yaml`](../packages/api_contract/openapi.yaml).

## Regra de versão

| Mudança | Versão | Exemplo |
|---|---|---|
| Campo opcional novo, rota nova, código de erro novo | **MINOR** (1.0.0 → 1.1.0) | `expiresAt` na sessão |
| Remover ou renomear campo ou rota, mudar tipo ou significado | **MAJOR** (1.x → 2.0.0), com aprovação do dono | trocar dólar por real |
| Só texto (descrição, exemplo) | **PATCH** (1.0.0 → 1.0.1) | corrigir uma mensagem |

O app **ignora campos desconhecidos**, então uma mudança MINOR não quebra versões antigas do
app. A versão vai em `info.version`, em `GET /v1/health` e no cabeçalho `X-Contract-Version`.

## 1.3.0 — 2026-12-03 (onda 4: 007)

MINOR: rotas, campos, status e códigos novos; o corpo antigo do pedido continua aceito.

- **Carrinho na conta**: `GET /me/cart?deliveryType=`, `POST /me/cart/items`,
  `PATCH` e `DELETE /me/cart/items/{lineId}` (método `PATCH` novo no contrato). Esquemas `Cart`,
  `CartLine`, `CartNotice`, `CartItemRequest`.
- **Cartões salvos**: `GET /me/cards` (só mascarados: bandeira, 4 últimos, nome, validade;
  `limit: 5`). Esquemas `SavedCard`, `CardBrand`.
- **`POST /orders`**: sem `items`, usa o carrinho e paga no banco simulado; `card`
  (`savedCardId` + `cvv`) no crédito/débito e `expectedTotal`. `items` fica **obsoleto** (sai na
  2.0.0), assim como `POST /orders/quote`.
- **`Order.payment`** (`PaymentInfo`: `attemptId`, `method`, `status` pending/approved/declined/
  refunded, `reason`, `cardBrand`, `cardLast4`). **`OrderStatus`** ganha `awaiting_payment` e
  `not_paid`. Um app antigo trata status desconhecido como quiser; o app da 1.3.0 trata
  desconhecido como `not_paid`.
- **Erros novos**: `404 cart_line_not_found`, `404 card_not_found`, `409 total_changed`,
  `422 card_required`, `422 quantity_limit`, `422 cart_full`.
- Variáveis novas do servidor: `PAYMENT_APPROVAL_RATE`, `PAYMENT_SIMULATION`,
  `PAYMENT_DELAY_MS`, `PAYMENT_TIMEOUT_MS`.

Segunda fatia, mesma versão (015, Pix):

- **`POST /orders` com Pix** responde na hora: `awaiting_payment`, `payment.status: pending` e
  `Order.pix` (`PixCharge`: código copia e cola, matriz do QR, prazo, `secondsLeft`, `isDemo`).
- Rotas `GET /orders/{id}/pix`, `POST /orders/{id}/pix/renew`, `POST /orders/{id}/pix/cancel` e
  `POST /demo/orders/{id}/pix/settle` (**Simulado**). Esquemas `PixCharge`, `QrMatrix`,
  `PendingPayment`.
- `Cart.pendingPayment`; `PaymentInfo.status` + `expired`, `cancelled`.
- **Erros novos**: `409 pending_payment`, `404 pix_not_found`, `409 pix_already_paid`,
  `409 pix_not_renewable`, `409 pix_not_awaiting`.
- Variáveis novas do servidor: `PIX_EXPIRY_SECONDS`, `PIX_SETTLE_SECONDS`. Dependência nova do
  servidor: `qr` (constitution 2.2.0).

Terceira fatia, mesma versão (023, personalização):

- `Product.customization` (`CustomizationOptions`: açúcar, leite ou `null`, adicionais com preço e
  limite, `noteMaxLength`), só no `GET /products/{id}`.
- `POST /me/cart/items` aceita `customization` (ausente = tudo padrão). `CartLine` +
  `customization` (forma canônica) e `customizationSummary`. Linhas só somam com a mesma
  personalização; `unitPrice` já soma leite e adicionais.
- Rota nova `PUT /me/cart/items/{lineId}` (`{size, quantity, customization}`): edita a linha e
  junta com outra igual.
- **Erro novo**: `422 invalid_customization` (`details.fields[].rule`: `not_offered`,
  `unavailable`, `max_quantity`, `too_long`, `not_allowed`). Aviso novo no carrinho:
  `customization_removed`.

Quarta fatia, mesma versão (011-A, cadastro de cartão):

- Rota nova `POST /me/cards` (`CardCreateRequest`: `number`, `holderName`, `expiry` MM/AA, `cvv`)
  → `201 SavedCard`, só mascarado.
- **Erros novos**: `409 card_duplicate`, `422 card_limit`; `400 validation_error` com `rule`
  `luhn`, `expired` e `too_far`.

Quinta e última fatia, mesma versão (022-A, promoções e cupons):

- `Promotion` ganha `rule`, `startsAt`, `endsAt`, `couponCode`, `hasProducts` e `isSaved`;
  `GET /promotions` passa a devolver só as ativas, em ordem de destaque.
- `PriceSummary.coupon` e `Cart.coupon` (`AppliedCoupon`: `code`, `amount`, `label`), opcionais;
  `total = subtotal + deliveryFee − coupon.amount`. Aviso novo no carrinho: `coupon_removed`.
- Rotas novas: `GET /promotions/{id}/products`, `GET /me/coupons`, `PUT /me/coupons/{code}`,
  `PUT` e `DELETE /me/cart/coupon`.
- **Erros novos**: `404 promotion_not_found`, `404 coupon_not_found` (salvar), `422 coupon_not_found`,
  `coupon_not_started`, `coupon_expired`, `coupon_already_used`, `coupon_no_products`,
  `coupon_min_not_met`; `429 too_many_attempts` nos cupons.
- A conta nova recebe o `BEMVINDO10` na criação (cadastro, Google e Apple).

## 1.2.0 — 2026-12-03 (onda 3: 006, 031)

MINOR: só campos e rotas novos; um app da 1.1.0 continua funcionando.

- **Product**: `bean` (ou `null`), `profile` (quatro índices de 0 a 5, passo 0,5, cada um podendo
  ser `null`) e `sizes[].ml`. `rating` e `reviewCount` passam a ser calculados das avaliações
  (mesmo formato).
- **Avaliações** (só leitura): `GET /products/{id}/reviews?limit=&offset=`.
- **Favoritos na conta**: `GET /me/favorites`, `PUT` e `DELETE /me/favorites/{productId}`
  (idempotentes, `204`).
- **Indicação do dia**: `GET /me/recommendation` (`200` com `chance`, ou `204`). Variável nova
  do servidor: `RECOMMENDATION_CHANCE` (padrão `0.25`).
- **Busca e catálogo**: `GET /catalog/products?q=&categoryId=&limit=&offset=` (`total` e
  `nextOffset`) e `GET /catalog/popular`. O `GET /products?q=` da 1.0.0 continua igual (até 60
  caracteres); o app passou a buscar pela rota nova.

## 1.1.0 — 2026-12-02 (onda 2: 005, 021-A, 014-A)

MINOR: só rotas, campos e códigos novos. Um app da 1.0.0 continua funcionando (ignora os campos
novos), menos onde a regra de negócio mudou de propósito: contas sem aceite dos termos recebem
`403 terms_acceptance_required` nas rotas autenticadas.

- **Login** (`POST /auth/login`): `identifier` (e-mail **ou** usuário); `email` continua aceito
  como apelido até a 2.0.0. Mensagem genérica "Usuário ou senha incorretos.". Novo limite por IP
  (`429 too_many_attempts`, 20 falhas em 15 min). Resposta `AuthResult` = `Session` +
  `rememberToken` (só com `remember: "body"`).
- **Conta lembrada**: `POST /auth/remembered`, `POST /auth/resume`; cookie `cs_remember`
  (`HttpOnly; SameSite=Strict; Path=/v1/auth`); CORS com `Access-Control-Allow-Credentials`.
  `POST /auth/logout` passa a esquecer o aparelho.
- **Cadastro** `POST /auth/register` (com `acceptedTerms`), **Google/Apple simulados**
  `POST /auth/external`, **recuperação** `POST /auth/password/forgot` e `/reset`, **foto**
  `PUT/DELETE /me/avatar` e `GET /avatars/{id}`, caixa de demonstração `GET /demo/inbox`.
- **Termos** (021-A): `GET /legal`, `GET /legal/{type}`, `POST /me/legal-acceptance`,
  `POST /demo/legal/{type}/publish`; barreira `403 terms_acceptance_required`.
- **Endereço** (014-A): `GET /cep/{cep}`, `PUT /me/address`; modelo novo `DeliveryAddress` (o
  `Address` da 1.0.0, `title` + `line`, não muda).
- `User` ganha `provider`, `emailConfirmed`, `termsAccepted`, `hasAddress` e `deliveryAddress`.
- Códigos novos: `too_many_attempts`, `email_taken`, `username_taken`, `invalid_grant`,
  `remembered_not_found`, `session_expired`, `invalid_code`, `terms_outdated`,
  `terms_acceptance_required`, `invalid_cep`, `cep_not_found`, `outside_service_area`.
- Erros de validação continuam `400 validation_error` com `details.fields` (como na 1.0.0); os
  planos falavam em `422`, e valeu o formato que já existia. A senha fraca lista as regras que
  faltam em `fields` (`password`: `min_length`, `letter`, `digit`).
- Rotas de demonstração desligadas respondem `403 demo_disabled`, como o `/demo/reset`.

## 1.0.0 — 2026-12-02

Primeira versão com número (onda 1, specs 001 e 002). Antes havia só a descrição em
`docs/API.md`, sem versão.

**Incompatíveis com o contrato antigo:**

- prefixo **`/v1`** em todas as rotas;
- valores em **real (R$)** e novos preços de demonstração (antes eram dólares do Figma);
- `GET /orders/{id}` **não altera mais** o pedido; o avanço passou para
  `POST /demo/orders/{id}/advance`;
- `paymentMethod` passa a ser `pix`, `credit` ou `debit` (sem dinheiro);
  outro valor → `422 invalid_payment_method`;
- pedir produto indisponível → `422 product_unavailable` (antes era aceito);
- `POST /orders` exige o cabeçalho `Idempotency-Key`; a mesma chave com outro conteúdo →
  `422 idempotency_key_reused`;
- tipo errado no corpo → `400 validation_error` (antes podia virar erro interno);
- dados de demonstração em Palmas-TO (endereço da Ana, entregador Carlos Lima).

**Compatíveis (acréscimos):**

- `expiresAt` na sessão (token vale 24 h);
- `username` e `role` no usuário;
- `details` no envelope de erro (`fields`, `retryAfterSeconds`);
- `GET /health`, `POST /demo/orders/{id}/advance`, `POST /demo/reset`;
- `429 account_locked` (5 senhas erradas → 15 min), `403 demo_disabled`,
  `405 method_not_allowed`, `413 payload_too_large`, `415 unsupported_media_type`,
  `500 internal_error`, `503 service_unavailable`;
- cabeçalhos `X-Contract-Version` (toda resposta) e `Idempotent-Replayed` (repetição de pedido).
