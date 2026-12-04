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

## 1.6.0 — 2026-12-04 (onda 7, primeira fatia: 024)

MINOR, em fatias (uma por spec da onda 7). Rotas, campos e códigos de erro novos; nada removido.
As fatias 025 a 030 entram nesta mesma versão.

- **024 — Painel de ADM (base)**: `GET /admin/dashboard`, `GET /admin/orders`, `GET /admin/orders/{id}`,
  `GET /admin/audit`, `GET /admin/demo` (`AdminDashboard`, `AdminOrderSummary`, `AdminOrderPage`,
  `AdminOrder`, `AuditEntry`, `AuditPage`, `AdminDemo`). Erros novos: `403 forbidden` (rota de ADM sem
  o papel), `403 staff_password_only` (conta ADM ou entregador em `external`, `remembered` e `resume`,
  com `details.role` e `details.codeSent`) e `403 reauth_required` (senha de novo, usada a partir da 026).
- **Mudança de regra, sem mudar o formato**: as rotas `/demo/*` passam a exigir a sessão de ADM
  (antes, qualquer sessão), menos `/demo/inbox` e `/demo/nfce`; `/demo/reset` e
  `/demo/legal/{type}/publish` aceitam a chave **ou** a sessão de ADM. As operações num pedido agem
  como o dono e ficam no registro de ações. O app de cliente deixou de chamar essas rotas.
- Conta ADM de demonstração no seed: `admin` / `admin@coffee.dev` / `123456`.
- **024 — Inter telas forçadas para todos** (decisão do dono, 2026-12-04): `POST /demo/inter-screens`
  (só ADM) e o campo opcional `demoInterScreen` em `GET /me/notifications/unread-count`
  (`DemoInterScreenCode`). A inter tela aparece para os clientes e entregadores, nunca para o ADM.
- **Bloco de confirmação do gateway** (sem mudar o formato): o resultado do cartão e do Pix vem de
  um bloco que simula a resposta do gateway real (ver API.md, "Bloco de confirmação do gateway de
  pagamento").
- **030 — Perfil em análise e bloqueado**: `403 account_under_review` e `403 account_suspended`
  (`details.reason`) no login, `external`, `remembered` e `resume` (só com credenciais certas) e em
  qualquer rota com sessão (documentado em `GET /me`); as sessões da conta acabam. Respostas
  `AccountState` e `StaffOrAccountState`. Migração `025_account_review` (`users.status`,
  `status_reason`, `status_by`, `status_at`, `review_note`). As rotas do ADM da 030
  (`/admin/users/{id}/review`) ficam para o bloco B, com a 026.
- **025 — Painel de ADM (operação)**: cardápio (`/admin/products` com `beanId`, `profile` e `hasMilk`, `GET /admin/beans`, foto em
  `PUT /admin/products/{id}/image` e `GET /product-images/{id}`, `/admin/categories`, `/admin/extras`),
  promoções e cupons (`/admin/promotions`, `/admin/coupons` com `compatibility`, `uses`,
  `discountTotal`, `locked`), taxas (`GET`/`PUT /admin/fees`, senha a cada salvamento) e revisões
  (`/admin/reviews`, `/admin/reviews/{orderId}`, `.../decision`). Erros novos: `409 product_sold`,
  `409 coupon_code_taken`, `409 coupon_locked`, `409 review_already_decided`. Migração
  `020_admin_operation` (situação do produto, custos, compatibilidade do cupom, custo do momento da
  compra em `order_items`, decisão com nota). Produto indisponível no carrinho continua
  `422 product_unavailable` (da 1.3.0).
- **026 — Painel de ADM (pessoas)**: `/admin/users` (lista, ficha, `password-reset`, `unlock`,
  `suspend`, `reactivate`, `role`), `/admin/couriers`, `/admin/ratings` (`block`, `unblock`, `feature`,
  `DELETE`) e as ações da 030 (`/admin/users/{id}/review` e `/review/end`). `featured` na avaliação
  pública. Erros novos: `409 no_password`, `target_is_admin`, `not_suspended`, `not_under_review`,
  `last_admin`, `rating_not_blocked`, `rating_blocked`, `404 user_not_found`, `rating_not_found`.
  Migração `021_admin_people` (`last_login_at` e a moderação das avaliações).
- **027 — Painel de ADM (monitoramento)**: `GET /admin/dashboard/summary`, `/admin/dashboard/rankings`
  e `/admin/dashboard/regions` (período `today`, `7d`, `30d` ou `custom` com `from`/`to`, até 366 dias,
  fuso de Palmas) e `GET /admin/status` (serviços em verde, amarelo ou vermelho, números e erros das
  últimas 24 h por código). Lucro = faturamento − reembolsos − custo do momento da compra; pedido
  cancelado antes do preparo fora do custo. Regiões só por bairro, com o centro do bairro (nunca o
  endereço). Migração `022_admin_monitoring` (`orders.address_district`, `orders.cancelled_stage`,
  `district_centers`, `error_events`, `health_samples`).
- **028 — Painel do entregador**: `/courier/available`, `/courier/deliveries` (e `take`, `return`,
  `marks`), `/courier/trip/start`, `/courier/history`, `/courier/position` e
  `POST /admin/orders/{id}/courier`. `GET /orders/{id}/map` ganha `courier.source` (`gps` ou
  `simulated`); `AdminOrder` ganha `assignedCourier`. Revisão: motivo `absent` e as decisões
  `wait_retry` e `cancel_refund`. Erros novos: `409 already_taken`, `courier_limit`, `trip_started`,
  `nothing_to_start`, `invalid_transition`, `courier_inactive`. Migração `023_courier`. Política de
  Privacidade **3.0** (localização do entregador e guarda do chat).
- **029 — Chat da entrega**: `GET /orders/{id}/chat` e `POST .../chat/messages` (cliente),
  `GET /courier/deliveries/{id}/chat` e `POST .../chat/messages` (entregador da vez), `GET /admin/chats`
  e `GET /admin/chats/{orderId}` (ADM, só leitura, auditada como `chat.read`). Erros novos:
  `409 chat_not_open`, `409 chat_closed`, `429 chat_rate_limited`. O filtro `type` do registro aceita
  `chat`. Migração `024_chat`.

## 1.5.0 — 2026-12-03 (onda 6: 010, 011-B, 014-C, 021-B, 022-B)

MINOR, em fatias (uma por spec). Rotas e campos novos; nada removido.

- **010 — Perfil**: `PATCH /me`, `PUT /me/email`, `PUT /me/password` (encerra as outras
  sessões), `GET /me/orders` (histórico com cursor, `OrderSummary`, `OrderHistoryPage`);
  `User.hasPassword`.
- **011-B — Meus cartões**: `DELETE /me/cards/{id}` (`204`; outro dono ou inexistente → `404
  card_not_found`).
- **014-C — Endereço pelo perfil**: nenhuma rota nova (usa `PUT /me/address` da 014-A/B); regra
  nova na bateria: trocar o endereço não muda o endereço dos pedidos já feitos.
- **021-B — Meus dados e excluir conta**: `POST /me/data-export` (JSON formatado, 1 por hora, `429
  export_too_soon`), `GET /me/deletion` (`AccountDeletionPreview`), `POST /me/delete` (`204`; `409
  order_in_progress`, `refund_not_accepted`, `last_admin`); `ReauthRequest`, `DataExport`,
  `AccountDeletionRequest`. **Política de Privacidade 2.0** (as contas de demonstração já vêm com o aceite).
- **022-B — Meus cupons**: `GET /me/coupons` ganha `history` (`CouponHistoryItem`: usados e vencidos nos
  últimos 90 dias) e `AccountCoupon.expiresToday` (vence em menos de 24 h). Só campos novos.

## 1.4.0 — 2026-12-03 (onda 5: 008, 014-B, 016, 017, 018, 019, 020)

MINOR, em fatias (uma por spec). Rotas e campos novos; nada removido.

- **008 — Mapa da entrega**: `GET /orders/{id}/map` (`DeliveryMap`, `MapPoint`, `MapRoute`,
  `MapSource`, `MapCourier`). Trajeto real pelo OSRM e imagens do OpenStreetMap, com cache de
  30 dias e plano B (`source: fallback`) sem erro. A taxa de entrega passa a depender da
  distância (R$ 5,00 até 3 km, + R$ 1,00/km, teto R$ 15,00); o formato do resumo não muda.
- **014-B — Ponto do endereço**: `POST /me/address/locate` (`AddressLocation`) e
  `POST /me/address/preview` (`RoutePreview`); `point` opcional em `AddressRequest` e
  `DeliveryAddress` (`pointStatus: confirmed`); erro novo `422 no_route`.
- **016 — Detalhamento do pedido**: status novos (`awaiting_courier`, `at_door`, `completed`,
  `ready_for_pickup`, `picked_up`, `cancelled`); `Order.delivery` (`DeliveryProgress`),
  `Order.cancellation` (`Cancellation`, `Refund`); itens com `sizeMl`, `imageUrl`,
  `customizationSummary`. Rotas `POST /orders/{id}/received`, `POST /orders/{id}/door-seen` e,
  simuladas, `POST /demo/orders/{id}/courier`, `/review` e `POST /demo/deliveries/sweep`. Erro
  novo `409 invalid_order_state`. Variáveis `DELIVERY_CONFIRM_TIMEOUT_MIN`,
  `DELIVERY_SWEEP_SECONDS`. Um app antigo vê status desconhecido; o da 1.3.0 o trata como
  `not_paid` (aceito: o pedido segue no detalhamento novo).
- **017 — Cancelar pedido**: `GET /orders/{id}/cancellation` (`CancellationQuote`),
  `POST /orders/{id}/cancel`, `POST /orders/{id}/refund` (`Idempotency-Key`) e, simulada,
  `POST /demo/orders/{id}/cancellation/settle`. `Cart.cancellationFeePercent` (obrigatório),
  `LegalType` + `cancellation`. Erros novos `409 cancel_not_allowed` e
  `409 refund_not_available`. Migração `013_cancellation`.
- **018 — Comprovante e NFC-e simulada**: `GET /orders/{id}/receipt` (PDF),
  `GET /orders/{id}/invoice` (`Invoice`, `InvoiceStatus`), `/invoice/pdf` (DANFE),
  `/invoice/xml` e, simulada, `GET /demo/nfce?chave=`. `Order.invoice` (opcional). Erros novos
  `409 receipt_not_available` e `409 invoice_not_ready`. Variáveis `FISCAL_ISSUER`,
  `FISCAL_RETRY_SECONDS`. Migração `014_invoices`.
- **019 — Avaliações**: `PUT /me/reviews/products/{id}` e `PUT /orders/{id}/rating`
  (`RatingRequest`, `MyReview`, `OrderRatingState`); `Review.verifiedPurchase` (obrigatório),
  `Product.canReview` e `Product.myReview` (só no detalhe), `Order.rating` (opcional). Erros novos
  `403 review_not_allowed` e `409 order_not_received`; comentário longo → `400 validation_error`.
  Migração `015_ratings`.
- **020 — Notificações** (fecha a 1.4.0): `GET /me/notifications` (cursor, 20 por vez, 30 dias),
  `GET /me/notifications/unread-count`, `POST /me/notifications/{id}/read`,
  `POST /me/notifications/read-all` e a demonstração `POST /demo/pix/{orderId}/expiring`
  (`NotificationType`, `NotificationLink`, `Notification`, `NotificationPage`, `UnreadCount`). Erro
  novo `404 notification_not_found`. Migração `016_notifications` (com `pix_charges.expiring_notified_at`).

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
