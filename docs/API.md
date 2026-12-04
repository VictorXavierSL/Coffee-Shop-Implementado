# API — Coffee Shop (contrato 1.3.0)

Referência legível do contrato. A **fonte única** é o arquivo OpenAPI 3.0.3
[`packages/api_contract/openapi.yaml`](../packages/api_contract/openapi.yaml): este documento e
o resumo do README seguem ele. O histórico de versões está em [API_CHANGELOG.md](API_CHANGELOG.md).

Quem atende o contrato:

- **Servidor de demonstração** (`server/`, spec 002): Dart + Postgres, separado do app. É o que o
  app usa.
- **Simulador em memória** (`packages/core/lib/src/api/mock_api_client.dart`): só para os testes.

Os dois passam pela **mesma bateria de testes**
(`packages/api_contract/lib/src/contract_suite.dart`), que confere cada resposta contra o
`openapi.yaml`.

## Convenções

| Tema | Regra |
|---|---|
| Endereço base | `http://localhost:8080/v1` (web e simulador iOS) · `http://10.0.2.2:8080/v1` (emulador Android) |
| Formato | JSON (`Content-Type: application/json`); corpo até **64 KB** (`413` acima disso). Exceção: a foto (`PUT /me/avatar`) vai em binário, até **5 MB** |
| Versão | `1.3.0`, no cabeçalho `X-Contract-Version` de toda resposta e em `GET /health` |
| Autenticação | `Authorization: Bearer <token>` em todas as rotas, menos as marcadas "não" no sumário abaixo |
| Token | Opaco e aleatório; vale **24 h** (`expiresAt`, configurável por `SESSION_TTL_SECONDS`). Depois disso, ou depois do logout → `401 unauthorized` |
| Conta lembrada | Lembrete do aparelho de **30 dias** (`REMEMBER_TTL_DAYS`), girado a cada uso. Na web vai no cookie `cs_remember` (`HttpOnly; SameSite=Strict; Path=/v1/auth`); no Android/iOS, no corpo (`"remember": "body"` → `rememberToken`) |
| Termos | Toda rota com login, menos `GET /me`, `POST /me/legal-acceptance` e `POST /auth/logout`, responde `403 terms_acceptance_required` se a conta não aceitou as versões vigentes dos Termos e da Política |
| Limites | Por conta: 5 senhas erradas → 15 min. Por IP: login 20 falhas/15 min, recuperação 10/15 min, cadastro 10/h. Por conta logada: CEP 30 consultas/min. Todos → `429` com `details.retryAfterSeconds`. O IP vem da conexão (`X-Forwarded-For` é ignorado) |
| Validação | Erro de campo → `400 validation_error` com `details.fields` (ex.: `{ "field": "password", "rule": "letter" }`) |
| Moeda | **Real (R$)**: `number` com até 2 casas (ex.: `14.90`). Os valores são calculados só pelo servidor |
| Datas | ISO 8601 em **UTC com `Z`** (ex.: `2026-12-02T14:30:00Z`); o app exibe no horário de Palmas-TO (UTC−3) |
| Tamanhos | `S`, `M`, `L` na API, exibidos como **P, M, G** |
| Paginação | Por deslocamento (1.2.0): `?limit=&offset=` → `{ "items": [...], "total", "nextOffset" }` (`nextOffset` é `null` no fim). As listas sem paginação vêm como `{ "items": [...] }` |
| Campos novos | Mudanças compatíveis podem acrescentar campos: o app **ignora campos desconhecidos** |
| Rotas "Simulado" | Só existem na demonstração; ver [SIMULACOES.md](SIMULACOES.md) |

## Sumário das rotas

| Método | Rota | Login | Usada por |
|---|---|---|---|
| GET | [`/health`](#get-health) | não | Aviso de fora do ar (002/004) |
| POST | [`/auth/login`](#post-authlogin) | não | Login, tela de senha |
| POST | [`/auth/register`](#post-authregister) | não | Criar conta (005 US2) |
| POST | [`/auth/external`](#post-authexternal) | não | Google/Apple — **Simulado** (005 US3) |
| POST | [`/auth/remembered`](#post-authremembered) | não | Launch → boas-vindas (005 US5) |
| POST | [`/auth/resume`](#post-authresume) | não | Boas-vindas ("Entrar" com 1 toque) |
| POST | [`/auth/logout`](#post-authlogout) | sim | Home (sair), "Trocar de conta" |
| POST | [`/auth/password/forgot`](#post-authpasswordforgot) | não | Esqueci minha senha (005 US6) |
| POST | [`/auth/password/reset`](#post-authpasswordreset) | não | Esqueci minha senha |
| GET | [`/me`](#get-me) | sim | Launch, Home |
| PUT · DELETE | [`/me/avatar`](#put-meavatar) | sim | Criar conta (foto) |
| GET | [`/avatars/{id}`](#get-avatarsid) | não | Foto em qualquer tela |
| GET | [`/legal`](#get-legal) | não | Aceite dos termos (021-A) |
| GET | [`/legal/{type}`](#get-legaltype) | não | Termos, Privacidade, Créditos |
| POST | [`/me/legal-acceptance`](#post-melegal-acceptance) | sim | Aceite dos termos |
| GET | [`/cep/{cep}`](#get-cepcep) | sim | Cadastro de endereço (014-A) |
| PUT | [`/me/address`](#put-meaddress) | sim | Cadastro de endereço |
| GET | [`/categories`](#get-categories) | sim | Home |
| GET | [`/products`](#get-products) | sim | Home (grade por categoria) |
| GET | [`/products/{id}`](#get-productsid) | sim | Detalhes |
| GET | [`/products/{id}/reviews`](#get-productsidreviews) | sim | Detalhes (avaliações, 006) |
| GET | [`/me/favorites`](#get-mefavorites) | sim | Favoritos (006) |
| PUT · DELETE | [`/me/favorites/{productId}`](#put-mefavoritesproductid) | sim | Coração (006) |
| GET | [`/me/recommendation`](#get-merecommendation) | sim | Home (indicação do dia, 006) |
| GET | [`/catalog/products`](#get-catalogproducts) | sim | Busca e Catálogo (031) |
| GET | [`/catalog/popular`](#get-catalogpopular) | sim | Busca ("Mais pedidos", 031) |
| GET | [`/promotions`](#get-promotions) | sim | Home (banner) e Promoções (022-A) |
| GET | [`/promotions/{id}/products`](#cupons-022-a) | sim | "Ver cafés" da promoção (022-A) |
| GET | [`/me/coupons`](#cupons-022-a) | sim | "Seus cupons" na folha do pedido (022-A) |
| PUT | [`/me/coupons/{code}`](#cupons-022-a) | sim | "Salvar cupom" (022-A) |
| PUT, DELETE | [`/me/cart/coupon`](#cupons-022-a) | sim | Aplicar, trocar e remover o cupom do pedido (022-A) |
| GET | [`/me/cart`](#get-mecart) | sim | Painel lateral, Pedido (007) |
| POST | [`/me/cart/items`](#post-mecartitems) | sim | "+" e "Comprar" (007) |
| PUT | [`/me/cart/items/{lineId}`](#put-mecartitemslineid) | sim | "Salvar alterações" da personalização (023) |
| PATCH · DELETE | [`/me/cart/items/{lineId}`](#patch-mecartitemslineid) | sim | Quantidade no painel e no pedido (007) |
| GET | [`/me/cards`](#get-mecards) | sim | Pedido (cartão salvo, 007) |
| POST | [`/me/cards`](#post-mecards) | sim | "Adicionar cartão" no pagamento (011-A) |
| GET | [`/orders/{id}/pix`](#pix-015) | sim | Tela do Pix (consulta a cada 2 s, 015) |
| POST | [`/orders/{id}/pix/renew`](#pix-015) | sim | "Gerar novo Pix" (015) |
| POST | [`/orders/{id}/pix/cancel`](#pix-015) | sim | "Escolher outra forma de pagamento" (015) |
| POST | [`/demo/orders/{id}/pix/settle`](#pix-015) | sim | "Simular pagamento agora" — **Simulado** (015) |
| POST | [`/orders/quote`](#post-ordersquote) | sim | Obsoleta desde a 1.3.0 (o resumo vem do carrinho) |
| POST | [`/orders`](#post-orders) | sim | Pedido ("Fazer pedido", paga no banco simulado) |
| GET | [`/orders/{id}`](#get-ordersid) | sim | Acompanhamento |
| POST | [`/demo/orders/{id}/advance`](#post-demoordersidadvance) | sim | Acompanhamento ("Atualizar status") — **Simulado** |
| POST | [`/demo/inter-screens`](#post-demointer-screens) | ADM | Forçar inter tela para todos os clientes e entregadores (1.6.0, 024) — **Simulado** |
| POST | [`/demo/reset`](#post-demoreset) | chave | Só demonstração — **Simulado** |
| GET | [`/demo/inbox`](#get-demoinbox) | não | Recuperação (aviso "Caixa de demonstração") — **Simulado** |
| POST | [`/demo/legal/{type}/publish`](#post-demolegaltypepublish) | chave | Publicar versão nova dos termos — **Simulado** |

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
| 400 | `empty_cart` | Cotação ou pedido sem itens (na 1.3.0: carrinho da conta vazio) | Estado vazio do carrinho |
| 400 | `invalid_code` | Código de recuperação errado, vencido, já usado ou com as 5 tentativas esgotadas (sempre a mesma resposta) | Mensagem no campo do código |
| 401 | `invalid_credentials` | Login com usuário/e-mail ou senha errados: "Usuário ou senha incorretos." (mensagem genérica) | Mensagem no formulário |
| 401 | `unauthorized` | Token ausente, inválido, vencido ou depois do logout | Sessão expirada → tela de senha por cima (conta lembrada) ou login (o carrinho fica) |
| 401 | `session_expired` | `POST /auth/resume` com a sessão vencida; o lembrete continua valendo | Tela de senha |
| 401 | `invalid_grant` | Comprovante do Google/Apple não aceito | Mensagem no login |
| 403 | `demo_disabled` | Rotas `demo/*` com o modo de demonstração desligado, ou rota com chave (`X-Demo-Key`) sem a chave certa | Mensagem curta |
| 403 | `terms_acceptance_required` | A conta não aceitou as versões vigentes dos Termos e da Política (`details`: versões vigentes) | Tela de aceite por cima |
| 404 | `remembered_not_found` | Nenhuma conta lembrada válida neste aparelho (vencida, revogada ou reutilizada); apaga o cookie | Onboarding / login completo |
| 404 | `cep_not_found` | "CEP não encontrado. Confira os números." | Mensagem no campo CEP |
| 404 | `product_not_found` | Produto inexistente | Copo vazio, "Voltar ao cardápio" |
| 404 | `order_not_found` | Pedido inexistente **ou de outro cliente** (não confirma que existe) | Copo vazio, "Ir para o início" |
| 404 | `cart_line_not_found` | Linha que não está no carrinho da conta (ou é de outra conta) | Mensagem curta; relê o carrinho |
| 404 | `card_not_found` | Cartão salvo inexistente ou de outra conta | Mensagem no pagamento |
| 409 | `card_duplicate` | Cartão já cadastrado na conta (011-A) | Mensagem no campo do número |
| 422 | `card_limit` | A conta já tem 5 cartões (011-A) | Mensagem curta |
| 409 | `total_changed` | `expectedTotal` diferente do total de agora; `details.cart` traz o carrinho novo | Aviso "Os valores mudaram…" e o total novo |
| 409 | `pending_payment` | Já há um Pix valendo para a conta (`details.orderId`) | Aviso "Você tem um Pix aguardando pagamento" e "Ver Pix" |
| 404 | `pix_not_found` | Pedido sem Pix | Mensagem curta |
| 409 | `pix_already_paid` | Gerar novo ou desistir de um Pix já pago | Mostra o resultado aprovado |
| 409 | `pix_not_renewable` | Gerar novo de um Pix recusado ou cancelado | Mensagem curta; volta ao carrinho |
| 409 | `pix_not_awaiting` | Atalho de demonstração num Pix que não está aguardando | Relê o Pix |
| 404 | `not_found` | Rota inexistente | Copo vazio, "Ir para o início" |
| 405 | `method_not_allowed` | Rota existe, mas não com esse método | Algo deu errado (café derramado) |
| 409 | `email_taken` | Cadastro com e-mail que já tem conta | Mensagem no campo e-mail |
| 409 | `username_taken` | Cadastro com nome de usuário em uso | Mensagem no campo usuário |
| 409 | `terms_outdated` | Aceite (no cadastro ou depois) de uma versão que não é mais a vigente (`details`: versões vigentes) | Mostra a versão nova para aceitar de novo |
| 413 | `payload_too_large` | Corpo acima de 64 KB, ou foto acima de 5 MB ("A foto passa de 5 MB. Escolha outra.") | Algo deu errado (café derramado); na foto, mensagem no cadastro |
| 415 | `unsupported_media_type` | `POST` com corpo que não é `application/json`, ou foto que não é JPG/PNG pelos bytes | Algo deu errado (café derramado); na foto, mensagem no cadastro |
| 422 | `invalid_item` | `productId` inexistente | Mensagem no carrinho |
| 422 | `invalid_size` | Tamanho não oferecido pelo produto | Mensagem no carrinho |
| 422 | `product_unavailable` | Produto indisponível no momento | Copo vazio, "Voltar ao cardápio" |
| 422 | `address_required` | Entrega sem endereço | Mensagem no endereço |
| 422 | `invalid_payment_method` | Forma de pagamento fora de `pix`, `credit`, `debit` | Mensagem no pagamento |
| 422 | `idempotency_key_reused` | A mesma `Idempotency-Key` com outro conteúdo de pedido | Algo deu errado, "Voltar ao carrinho" |
| 422 | `card_required` | Crédito ou débito sem `card` | Mensagem no pagamento |
| 422 | `quantity_limit` | Mais de 20 unidades na mesma linha do carrinho | Mensagem curta |
| 422 | `invalid_customization` | Personalização que o café não aceita, acima do limite, esgotada ou observação longa (023) | Mensagem curta |
| 422 | `cart_full` | Carrinho já com 30 itens diferentes | Mensagem curta |
| 422 | `invalid_cep` | "Informe um CEP com 8 dígitos." | Mensagem no campo CEP |
| 422 | `outside_service_area` | CEP fora do município de Palmas: "Entregamos apenas em Palmas - TO." | Mensagem no campo CEP |
| 429 | `account_locked` | 5 senhas erradas seguidas para a mesma conta (e-mail e usuário somam) → bloqueio de 15 min; `details.retryAfterSeconds` | Mensagem no formulário, com os minutos |
| 429 | `too_many_attempts` | Limite por IP (login, recuperação, cadastro) ou de consultas de CEP; `details.retryAfterSeconds` | Mesma mensagem do `account_locked`, com os minutos |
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
  "contractVersion": "1.1.0",
  "serverVersion": "1.1.0",
  "time": "2026-12-02T14:30:00Z"
}
```

**`503 service_unavailable`** quando o banco está fora.

## Autenticação

### `POST /auth/login`

Pública. Login por **e-mail ou nome de usuário** (005 US1). Com `@` o servidor procura pelo
e-mail; sem `@`, pelo usuário (sem diferenciar maiúsculas).

```json
{ "identifier": "ana", "password": "123456", "remember": "body" }
```

| Campo | Regra |
|---|---|
| `identifier` | 1–254 caracteres; e-mail ou usuário. `email` (da 1.0.0) continua aceito como apelido até a 2.0.0 |
| `password` | 6–128 caracteres (a regra de senha **nova**, 8–72 com letra e número, vale no cadastro e na troca) |
| `remember` (opcional) | `cookie` (padrão, web) ou `body` (Android/iOS: o lembrete volta em `rememberToken`) |

**`200 OK`** — `AuthResult`: a `Session` da 1.0.0 mais o lembrete do aparelho.

```json
{
  "token": "Zx8k…(43 caracteres)",
  "expiresAt": "2026-12-03T14:30:00Z",
  "rememberToken": "só com remember=body",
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
    },
    "provider": "password",
    "emailConfirmed": true,
    "termsAccepted": true,
    "hasAddress": true,
    "deliveryAddress": { "cep": "77006…", "street": "…", "district": "Plano Diretor Norte", "block": "…", "lot": "…", "complement": null, "reference": null, "city": "Palmas", "state": "TO", "pointStatus": "pending", "formatted": "…" }
  }
}
```

Na web a resposta traz `Set-Cookie: cs_remember=…; HttpOnly; SameSite=Strict; Path=/v1/auth`.
Conta inexistente, senha errada e conta só de Google/Apple recebem a **mesma** resposta
`401 invalid_credentials` "Usuário ou senha incorretos." (o servidor roda o bcrypt mesmo sem
conta, para o tempo ser igual).

**Limite de tentativas:** as falhas são contadas **pela conta** (e-mail e usuário da mesma conta
somam) ou, se a conta não existe, pelo que foi digitado. Na 5ª senha errada seguida →
`429 account_locked` por 15 minutos, inclusive para a senha certa. À parte, 20 falhas do mesmo IP
em 15 min, em contas quaisquer → `429 too_many_attempts`:

```json
{
  "error": {
    "code": "account_locked",
    "message": "Muitas tentativas. Tente novamente em 15 minutos.",
    "details": { "retryAfterSeconds": 900 }
  }
}
```

Erros: `400 validation_error`, `401 invalid_credentials`, `429 account_locked`,
`429 too_many_attempts`, `413`, `415`.

### `POST /auth/register`

Pública. Cria a conta, já logada (005 US2), com o aceite dos termos (021-A).

```json
{
  "name": "Rafa Lima",
  "username": "rafa",
  "email": "rafa@exemplo.com",
  "password": "cafe2026",
  "acceptedTerms": { "termsVersion": "1.0", "privacyVersion": "1.0" },
  "remember": "body"
}
```

| Campo | Regra |
|---|---|
| `name` | 1–80 caracteres |
| `username` | `^[a-z][a-z0-9._]{2,19}$` (3–20, começa com letra) |
| `email` | formato de e-mail, sem quebra de linha |
| `password` | 8–72 caracteres, ao menos uma letra e um número. Falhas listadas em `details.fields`: `{field: "password", rule: "min_length" \| "letter" \| "digit"}` |
| `acceptedTerms` | obrigatório; as versões vigentes de `GET /legal` |

**`201 Created`** — `AuthResult` com `"emailConfirmation": "auto_approved"` (**Simulado**: o
e-mail é dado como confirmado na hora; ver [SIMULACOES.md](SIMULACOES.md)).

Erros: `400 validation_error`, `409 email_taken`, `409 username_taken`, `409 terms_outdated`,
`429 too_many_attempts` (10 cadastros por hora por IP).

### `POST /auth/external`

**Simulado.** Pública. Entrar com Google ou Apple (005 US3). `grant` é o comprovante do
provedor; no modo simulado (`EXTERNAL_AUTH=simulated`) só valem `demo-google` (conta Bia Google) e
`demo-apple` (conta Caio Apple).

```json
{ "provider": "google", "grant": "demo-google", "remember": "body" }
```

**`200 OK`** — `AuthResult`. Uma identidade nova cria a conta sem senha e **sem aceite**
(`termsAccepted: false`): o app mostra a tela de aceite no primeiro acesso.

Erros: `400 validation_error`, `401 invalid_grant`, `429 too_many_attempts`.

### `POST /auth/remembered`

Pública. A conta lembrada neste aparelho, para a tela de boas-vindas (005 US5). Na web o lembrete
vem no cookie; no Android/iOS, no corpo:

```json
{ "rememberToken": "…" }
```

**`200 OK`**

```json
{ "name": "Ana Souza", "avatarUrl": null, "initials": "AS", "loginHint": "ana", "provider": "password", "sessionActive": true }
```

`sessionActive: false` → o app vai direto à tela de senha (ou repete a folha do Google/Apple).

Erros: `400 validation_error`, `404 remembered_not_found` (apaga o cookie).

### `POST /auth/resume`

Pública. "Entrar" com 1 toque na boas-vindas: com a sessão ainda válida, devolve um **token novo**
(o antigo é revogado) e **gira o lembrete**. Mesmo corpo do `/auth/remembered`.

**`200 OK`** — `AuthResult`.

- Sessão vencida → `401 session_expired` "Sua sessão terminou. Digite a senha para entrar." (o
  lembrete continua; o app mostra a tela de senha).
- Lembrete vencido, revogado ou **já usado** (reuso detectado) → `404 remembered_not_found`, e o
  aparelho é esquecido.

### `POST /auth/logout`

Encerra a sessão **e esquece o aparelho** (o lembrete é revogado e o cookie apagado): é o "Sair" e
o "Trocar de conta". **`204 No Content`**. Erro: `401 unauthorized`.

### `POST /auth/password/forgot`

Pública. Pede o código de recuperação (005 US6).

```json
{ "identifier": "ana@coffee.dev" }
```

**`202 Accepted`** — sempre a mesma resposta, exista a conta ou não, e também para um pedido
feito antes de 60 s do anterior:

```json
{ "message": "Se existir uma conta, enviamos um código." }
```

O código tem 6 dígitos, vale 15 min, é de uso único e aceita 5 tentativas. No modo de
demonstração ele vai para a [caixa de demonstração](#get-demoinbox) e para o terminal do servidor;
nenhuma outra rota o devolve. Conta só de Google/Apple recebe no "e-mail" a orientação de entrar
pelo provedor.

Erros: `400 validation_error`, `429 too_many_attempts` (10 por IP em 15 min).

### `POST /auth/password/reset`

Pública. Troca a senha com o código e **encerra todas as sessões e lembretes** da conta.

```json
{ "identifier": "ana@coffee.dev", "code": "123456", "newPassword": "cafe2026" }
```

**`204 No Content`**. Código errado, vencido, já usado ou esgotado → o mesmo
`400 invalid_code` "Código inválido ou vencido. Peça um novo.". Senha nova fora da regra →
`400 validation_error`. `429 too_many_attempts` como no `forgot`.

### `GET /me`

Usuário logado (mesmo formato de `user` acima). Fica fora da barreira dos termos: responde mesmo
com `termsAccepted: false`. Erro: `401 unauthorized`.

### `PUT /me/avatar`

Envia a foto de perfil em **binário** (`Content-Type: image/jpeg` ou `image/png`), até **5 MB**. O
tipo é conferido pelos **bytes** do arquivo, não só pelo cabeçalho. **`200 OK`** — `User` com o
`avatarUrl` novo (`/v1/avatars/{id}`).

Erros: `401`, `403 terms_acceptance_required`, `413 payload_too_large` ("A foto passa de 5 MB.
Escolha outra."), `415 unsupported_media_type` ("Envie uma foto JPG ou PNG.").

`DELETE /me/avatar` remove a foto (o app volta às iniciais): **`200 OK`** com o `User`.

### `GET /avatars/{id}`

Pública (o id é aleatório, 16–64 caracteres). Devolve a imagem com o `Content-Type` certo e
`X-Content-Type-Options: nosniff`. Erro: `404 not_found`.

## Termos, privacidade e créditos (021-A)

### `GET /legal`

Pública. Versões vigentes:

```json
{
  "terms": { "version": "1.0", "effectiveAt": "2026-12-02T00:00:00Z" },
  "privacy": { "version": "1.0", "effectiveAt": "2026-12-02T00:00:00Z" },
  "credits": { "version": "1.0", "effectiveAt": "2026-12-02T00:00:00Z" }
}
```

### `GET /legal/{type}`

Pública. `type`: `terms`, `privacy` ou `credits` (outro → `404 not_found`).

```json
{ "type": "terms", "version": "1.0", "title": "Termos de Uso", "body": "## …\n- …", "effectiveAt": "2026-12-02T00:00:00Z", "changesSummary": null }
```

O `body` é **texto puro** (`## ` subtítulo, `- ` item): volta exatamente como foi gravado e o app
nunca o interpreta como HTML.

### `POST /me/legal-acceptance`

Aceita as versões vigentes (primeiro acesso pelo Google/Apple ou versão nova).

```json
{ "termsVersion": "1.0", "privacyVersion": "1.0" }
```

**`200 OK`** — `User` com `termsAccepted: true`. Erros: `400 validation_error`, `401`,
`409 terms_outdated` (`details`: versões vigentes).

### Barreira dos termos

Depois que uma versão nova dos Termos ou da Política é publicada, toda rota com login, menos
`GET /me`, `POST /me/legal-acceptance` e `POST /auth/logout`, responde
`403 terms_acceptance_required` "Atualizamos nossos termos. Aceite para continuar." até a conta
aceitar. O app abre a tela de aceite por cima.

## Endereço (014-A)

### `GET /cep/{cep}`

Consulta o CEP **pelo servidor** (o app nunca chama o serviço de CEP). `cep` com ou sem hífen.

**`200 OK`**

```json
{ "cep": "77001…", "street": "…", "district": "…", "city": "Palmas", "state": "TO", "source": "viacep" }
```

`source`: `viacep` (consulta real), `cache` (consulta repetida, sem chamar o serviço) ou
`fallback` (**plano B**: o serviço não respondeu em 5 s; o CEP é aceito pela faixa de Palmas e
`street`/`district` vêm `null` para o cliente digitar). O serviço fora do ar **nunca** vira `503`.

Erros: `401`, `403 terms_acceptance_required`, `422 invalid_cep`, `404 cep_not_found`,
`422 outside_service_area`, `429 too_many_attempts` (30 consultas por minuto por conta).

### `PUT /me/address`

Salva o endereço de entrega (um por conta, só Palmas-TO). O servidor **valida tudo de novo** e
ignora cidade e estado vindos do app.

```json
{ "cep": "77001-000", "street": "…", "district": "…", "block": "Quadra 104 Norte", "lot": "10", "complement": "Casa 2", "reference": "Perto da praça" }
```

| Campo | Regra |
|---|---|
| `cep` | 8 dígitos (com ou sem hífen), de Palmas |
| `street` | 2–120 caracteres |
| `district` | 2–80 caracteres |
| `block` | 1–30 caracteres ("Informe a quadra.") |
| `lot` | 1–10 caracteres ("Informe o lote.") |
| `complement` (opcional) | até 80 caracteres |
| `reference` (opcional) | até 120 caracteres |

**`200 OK`** — `DeliveryAddress` (`cep`, `street`, `district`, `block`, `lot`, `complement`,
`reference`, `city: "Palmas"`, `state: "TO"`, `pointStatus: "pending"` até o pino da 014-B,
`formatted`). Depois disso o `GET /me` traz `hasAddress: true`, o `deliveryAddress` e o `address`
da 1.0.0 (`title` + `line`) derivado dele.

Erros: os mesmos do `GET /cep/{cep}` e `400 validation_error`.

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
      "reviewCount": 4,
      "imageUrl": "assets/images/coffee_1.png",
      "sizes": [
        { "code": "S", "price": 12.90, "ml": 150 },
        { "code": "M", "price": 14.90, "ml": 250 },
        { "code": "L", "price": 17.90, "ml": 350 }
      ],
      "features": ["fast_delivery", "quality_bean", "extra_milk"],
      "isAvailable": true,
      "bean": { "id": "bean_cerrado", "name": "Arábica Cerrado Mineiro", "origin": "Cerrado Mineiro (MG)", "roast": "medium", "illustration": "bag_classic" },
      "profile": { "bitterness": 3.5, "sweetness": 3.0, "acidity": 1.0, "body": 4.5 }
    }
  ]
}
```

`features`: `fast_delivery`, `quality_bean`, `extra_milk`. Erros: `400 validation_error`, `401`.

Campos da 1.2.0 (onda 3, 006):

- `rating` e `reviewCount` são **calculados** das avaliações: média com 1 casa (arredondada para
  cima no meio), `0` sem avaliações.
- `sizes[].ml`: inteiro de 30 a 1000 (padrão P 150, M 250, G 350).
- `bean`: objeto ou `null`; `roast` é `light`, `medium` ou `dark`; `illustration` é a chave do saco
  no Design System (`bag_classic`, `bag_light`, `bag_dark`).
- `profile`: objeto ou `null`; cada índice vai de 0 a 5 em passos de 0,5, ou `null` (o app oculta).

### `GET /products/{id}`

Um produto (formato acima). Erros: `400` (id fora do formato), `401`, `404 product_not_found`.

### `GET /products/{id}/reviews`

Avaliações só de leitura (006 US2). `limit` 1–20 (padrão 5), `offset` 0–10000 (padrão 0).

```json
{
  "average": 4.8,
  "total": 4,
  "items": [
    { "id": "rv_mocha_1", "authorName": "Carla M.", "rating": 5, "comment": "O chocolate não esconde o café.", "createdAt": "2026-11-28T18:00:00Z" }
  ],
  "nextOffset": null
}
```

Da mais recente para a mais antiga. `authorName` = primeiro nome + inicial do sobrenome. `comment`
é texto puro ou `null`. Erros: `400 validation_error`, `401`, `403 terms_acceptance_required`,
`404 product_not_found`.

### `GET /me/favorites`

`{ "items": [Product, ...] }`, do favoritado mais recente ao mais antigo, inclusive indisponíveis.

### `PUT /me/favorites/{productId}`

Favorita. `204`, também quando já era favorito (idempotente). Erros: `400`, `401`, `403`,
`404 product_not_found`.

### `DELETE /me/favorites/{productId}`

Desfavorita. `204`, também quando não era favorito (idempotente). Erros: `400`, `401`, `403`.

### `GET /me/recommendation`

Indicação do dia (006 US4), **determinística** (mesmos dados, mesma indicação).

```json
{
  "product": { "id": "p_caffe_panna", "name": "Caffe Panna", "...": "Product completo" },
  "reason": "your_orders",
  "basedOn": { "productId": "p_americano", "name": "Americano" },
  "relation": "category",
  "chance": 0.25
}
```

`reason`: `your_orders` (com `basedOn` e `relation`, `category` ou `bean`) ou `most_ordered`
(os dois `null`). `chance` (0 a 1) vem de `RECOMMENDATION_CHANCE`; quem sorteia é o app.
`204 No Content`: nenhum café disponível. Regra completa em [SIMULACOES.md](SIMULACOES.md).

### `GET /catalog/products`

Busca e catálogo (031). Não altera nada.

| Parâmetro | Regra |
|---|---|
| `q` (opcional) | 2–50 caracteres depois de tirar controle e espaços das pontas (vazio = ausente); compara sem acento e sem diferenciar maiúsculas no nome, na descrição, no grão e na origem; `%` e `_` são texto |
| `categoryId` (opcional) | padrão de id; inexistente → lista vazia |
| `limit` | 1–20, padrão 20 |
| `offset` | 0–10000, padrão 0 |

```json
{ "items": [Product, ...], "total": 7, "nextOffset": null }
```

Com `q`: o nome que começa pelo termo vem primeiro, depois o nome que contém, depois o resto;
sem `q`, a ordem do cardápio. Erros: `400 validation_error`, `401`, `403`.

### `GET /catalog/popular`

Até 5 cafés disponíveis, do mais pedido ao menos pedido (empate: ordem do cardápio):
`{ "items": [Product, ...] }`.

### `GET /promotions`

```json
{ "items": [{ "id": "promo_bogo", "tag": "Promo", "title": "Leve 2, pague 1", "imageUrl": "assets/images/banner.png",
              "rule": "50% no Caffe Mocha e no Flat White com o cupom LEVE2",
              "startsAt": "2026-11-03T12:00:00Z", "endsAt": "2027-12-03T12:00:00Z",
              "couponCode": "LEVE2", "hasProducts": true, "isSaved": false }] }
```

Desde a 1.3.0 (022-A): só as promoções **ativas**, em ordem de destaque (a primeira é o banner da
Home; sem nenhuma, a Home não mostra banner). Toda promoção tem um cupom: não há desconto
automático.

### Cupons (022-A)

- `GET /promotions/{id}/products`: os cafés participantes (sem lista própria, todos os
  disponíveis); promoção que não está valendo → `404 promotion_not_found`.
- `GET /me/coupons`: a carteira da conta, só disponíveis e reservados, os que vencem antes
  primeiro: `{ "items": [{ "code": "BEMVINDO10", "rule": "10% no primeiro pedido", "expiresAt": "…",
  "status": "available", "origin": "welcome" }] }`.
- `PUT /me/coupons/{code}`: salva o cupom de uma promoção (repetir devolve o mesmo, `200`).
- `PUT /me/cart/coupon` com `{ "code": " cafe10 " }` (aparado, sem espaços e em maiúsculas pelo
  servidor): `200 Cart` com `coupon` e `summary.coupon` (`{ "code": "CAFE10", "amount": 2.98,
  "label": "Desconto (CAFE10)" }`). Um cupom por pedido: aplicar outro troca o atual.
- `DELETE /me/cart/coupon`: `200 Cart` sem cupom (idempotente).

Cálculo: o desconto vale só sobre os **produtos** participantes (com os adicionais da 023), nunca
sobre a taxa de entrega; `total = subtotal + deliveryFee − coupon.amount`, nunca abaixo de
R$ 1,00. `discount` e `discountLabel` continuam sendo o desconto da taxa de entrega.

Recusas (todas `422`, com a mensagem pronta para a tela), na ordem: `coupon_not_found` (também o
cupom de outra conta), `coupon_not_started` ("Este cupom vale a partir de DD/MM."),
`coupon_expired`, `coupon_already_used`, `coupon_no_products`, `coupon_min_not_met` ("Este cupom
vale para pedidos a partir de R$ X."). Formato inválido → `400 validation_error`. Dez códigos
inválidos em 1 hora → `429 too_many_attempts` por 15 minutos; os cupons da carteira continuam
funcionando.

Toda resposta `Cart` revalida o cupom: se deixou de valer, ele sai e vem o aviso `coupon_removed`
("O cupom CAFE10 saiu: o pedido ficou abaixo de R$ 20,00."). No `POST /orders`, o cupom é
revalidado e **reservado** na mesma transação (se saiu, `409 total_changed` com o carrinho e o
aviso; reservado em outro pedido que ainda espera pagamento, `422 coupon_already_used`). Só vira
**usado** quando o pagamento é aprovado; recusado, estornado, Pix expirado ou cancelado devolvem o
cupom. O pedido guarda o código e o valor em `summary.coupon`.

Cupons de demonstração:

| Código | Regra | Caso |
|---|---|---|
| `CAFE10` | 10% nos produtos, em pedidos a partir de R$ 20,00 | percentual com mínimo |
| `MENOS5` | R$ 5,00 de desconto nos produtos | valor fixo |
| `LEVE2` | 50% no Caffe Mocha e no Flat White (promoção "Leve 2, pague 1", banner) | cafés específicos |
| `VENCIDO` | 15%, terminou ontem | expirado |
| `EMBREVE` | 15%, começa daqui a 7 dias | ainda não começou |
| `BEMVINDO10` | 10% no primeiro pedido, 30 dias, só da conta | boas-vindas (Bia, Caio, Davi e toda conta nova) |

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

Pagamento simulado (007, **Simulado**): Caffe Mocha e Americano sempre aprovam, Mocha Fusi sempre
recusa, Caffe Panna aprova e é estornado; os demais aprovam em 80% das vezes. Detalhes em
[SIMULACOES.md](SIMULACOES.md#pagamento-007).

## Carrinho e cartões (007)

O carrinho mora **na conta**, no servidor: o mesmo em qualquer aparelho e depois de sair e
entrar. O preço é sempre lido do cardápio na hora (o app não calcula valores).

### `GET /me/cart`

Parâmetro opcional `deliveryType` (`deliver`, padrão, ou `pick_up`): muda só o resumo.

**`200 OK`** — `Cart`:

```json
{
  "lines": [
    { "lineId": "cl_1", "productId": "p_caffe_mocha", "name": "Caffe Mocha", "imageUrl": "assets/images/coffee_1.png",
      "size": "M", "quantity": 2, "unitPrice": 14.90, "lineTotal": 29.80, "isAvailable": true }
  ],
  "count": 2,
  "deliveryType": "deliver",
  "summary": { "subtotal": 29.80, "deliveryFeeOriginal": 7.00, "deliveryFee": 5.00, "discount": 2.00,
               "discountLabel": "1 desconto aplicado", "total": 34.80 },
  "notices": []
}
```

`count` é o número de unidades (o número da sacola). Um café que ficou indisponível continua na
lista com `isAvailable: false` e impede o pedido até sair.

### `POST /me/cart/items`

`{ "productId": "p_caffe_mocha", "size": "M", "quantity": 1, "customization": {...} }` (`quantity`
1–20; `customization` opcional, 023). O mesmo café no mesmo tamanho e com a mesma personalização
**soma** na linha que já existe. **`200 OK`** — o `Cart`.

Erros: `400 validation_error`, `404 product_not_found`, `422 invalid_size`,
`422 product_unavailable`, `422 quantity_limit` (mais de 20 na linha), `422 cart_full` (30 linhas).
`422 invalid_customization` (023).

### Personalização (023)

O detalhe do produto traz `customization`:

```json
{
  "sugar": { "options": [{ "id": "sugar_normal", "label": "Normal", "price": 0 }], "defaultId": "sugar_normal" },
  "milk": { "options": [{ "id": "milk_oat", "label": "Aveia", "price": 2.00 }], "defaultId": "milk_whole" },
  "extras": [{ "id": "extra_shot", "name": "Dose extra de espresso", "price": 3.00, "maxQuantity": 2, "isAvailable": true }],
  "noteMaxLength": 100
}
```

`milk: null` = café sem leite. O corpo `customization` do carrinho é
`{ "sugar": "sugar_less", "milk": "milk_oat", "extras": [{ "id": "extra_shot", "quantity": 2 }], "note": "bem quente" }`;
campo ausente = padrão. O servidor:

- confere cada id contra as opções do café (`422 invalid_customization` com `details.fields`:
  `not_offered`, `not_allowed` para leite em café sem leite, `unavailable`, `max_quantity`,
  `too_long`);
- limpa a observação (tira controles, quebras viram espaço, só espaços = `null`; até 100
  caracteres depois de limpar);
- calcula `unitPrice` = tamanho + leite + adicionais × quantidade;
- devolve na linha a forma canônica e o `customizationSummary` ("Aveia · Pouco açúcar · +2 doses ·
  Obs.: bem quente"; `null` quando tudo é padrão);
- ao ler o carrinho, tira o que acabou, recalcula e manda o aviso `customization_removed`.

O pedido pago grava a personalização, o resumo e o total dos adicionais em cada item (exibidos na
onda 5).

### `PUT /me/cart/items/{lineId}`

`{ "size": "M", "quantity": 1, "customization": {...} }` (023). Edita a linha; se ela ficar igual
a outra, as duas viram uma só com a soma (até 20, senão `422 quantity_limit`). **`200 OK`** — o
`Cart`. Erros: `400`, `404 cart_line_not_found`, `422 invalid_customization`, `invalid_size`,
`quantity_limit`.

### `PATCH /me/cart/items/{lineId}`

`{ "quantity": 3 }` (1–20). **`200 OK`** — o `Cart`. Linha que não existe ou de outra conta →
`404 cart_line_not_found`.

### `DELETE /me/cart/items/{lineId}`

Tira a linha. Idempotente: linha que já saiu também devolve **`200 OK`** com o `Cart`.

### `GET /me/cards`

Cartões salvos da conta, **só mascarados** (sem número completo nem código de segurança):

```json
{ "items": [{ "id": "card_ana", "brand": "visa", "last4": "4242", "holderName": "ANA SOUZA",
              "expiryMonth": 12, "expiryYear": 2030 }], "limit": 5 }
```

Na demonstração, a Ana já tem o Visa final 4242.

### `POST /me/cards`

Cadastro de cartão de **demonstração** (011-A): só o formato é conferido, sem banco nenhum.

```json
{ "number": "4242 4242 4242 4242", "holderName": "Ana Souza", "expiry": "12/30", "cvv": "123" }
```

**`201 Created`** — o `SavedCard` (só bandeira, 4 últimos, nome em maiúsculas e validade). O
número e o código de segurança são conferidos e descartados: nunca gravados, devolvidos nem
registrados. Ordem das recusas:

1. `400 validation_error` com todos os campos errados: `number` (`format`: 13 a 19 dígitos depois de
   tirar espaços e traços; `luhn`), `holderName` (letras, espaço, ponto, apóstrofo e hífen, 2 a 26),
   `expiry` (`MM/AA`), `cvv` (3 ou 4 dígitos);
2. `400` com `expiry`/`expired` (mês anterior ao atual em Palmas) ou `too_far` (mais de 20 anos);
3. `422 card_limit` (5 por conta);
4. `409 card_duplicate` (mesma bandeira, 4 últimos e validade na conta).

Bandeira pelo número: Elo por uma lista curta de prefixos (ver docs/SIMULACOES.md), Visa (`4`),
Mastercard (`51`–`55`, `2221`–`2720`); o resto é `other` ("Cartão").

## Pedidos

### `POST /orders/quote`

**Obsoleta desde a 1.3.0** (sai na 2.0.0): o resumo vem do `GET /me/cart`. Calcula os valores
sem criar o pedido.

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
- entrega: taxa pela distância (1.4.0, ver `GET /orders/{id}/map`), R$ 5,00 até 3 km; o "de" fica R$ 2,00 acima; retirada: sem taxa e `discountLabel: null`;
- `discount` = `deliveryFeeOriginal − deliveryFee`; `total` = `subtotal + deliveryFee`.

Erros: `400 validation_error`, `400 empty_cart`, `401`, `422 invalid_item`, `422 invalid_size`,
`422 product_unavailable`.

### `POST /orders`

**1.3.0 (007): o pedido é o carrinho da conta.** Sem `items` no corpo, o servidor usa o carrinho,
cobra no **banco simulado** e só então responde:

```json
{
  "deliveryType": "pick_up",
  "paymentMethod": "credit",
  "card": { "savedCardId": "card_ana", "cvv": "123" },
  "expectedTotal": 14.90
}
```

| Campo | Regra |
|---|---|
| `card` | obrigatório no crédito e no débito (`422 card_required`); proibido no Pix. `cvv` só dígitos, 3 ou 4; **nunca é gravado, devolvido nem registrado em log** |
| `expectedTotal` | opcional: o total que o cliente viu. Diferente do total de agora → `409 total_changed` com `details.cart` (o carrinho novo), sem criar pedido |

Passos no servidor: (1) transação curta cria o pedido `awaiting_payment` e a tentativa
`pending`; (2) o banco é chamado **fora** da transação, com tempo limite (`PAYMENT_TIMEOUT_MS`,
15 s); (3) outra transação aplica o resultado. A resposta traz `payment`:

```json
"payment": { "attemptId": "pay_3", "method": "credit", "status": "approved", "reason": null,
             "cardBrand": "visa", "cardLast4": "4242" }
```

| `payment.status` | Pedido | Carrinho |
|---|---|---|
| `approved` | `placed` (segue a entrega) | esvaziado (só as linhas compradas) |
| `declined` | `not_paid`; `reason` "Pagamento recusado pelo banco. Tente outra forma de pagamento." | intacto |
| `refunded` | `not_paid`; aprovado e estornado porque o pedido não pôde ser confirmado (ou o banco não respondeu a tempo) | intacto |

Repetir a mesma chave devolve o pedido **no estado atual** (pode estar `pending` se o banco ainda
não respondeu; o app consulta `GET /orders/{id}` até sair). Novos erros:
`404 card_not_found`, `409 total_changed`, `422 card_required`.

**Corpo antigo (1.2.0, obsoleto):** com `items`, o pedido é criado como antes, pago na hora (sem
banco), e já sai com `payment.status: approved`.

**Pix (015):** com `paymentMethod: pix`, a resposta vem **na hora**, sem esperar o banco:
`status: awaiting_payment`, `payment.status: pending` e a cobrança em `pix` (ver
[Pix](#pix-015)). Já existindo um Pix valendo para a conta → `409 pending_payment` com
`details.orderId`.

### Bloco de confirmação do gateway de pagamento (simulado)

A API recebe a resposta do gateway de pagamento por um **bloco de confirmação**: para cada
cobrança (cartão de crédito, débito e Pix), o servidor monta um pedido de confirmação e recebe de
volta uma decisão, aprovado ou recusado.

| Item | Valor |
|---|---|
| O que a API envia | `reference` (no cartão, o `attemptId`; no Pix, o `txid`), `amountCents` (valor em centavos de R$) e `method` (`credit`, `debit` ou `pix`) |
| O que a API recebe | `approved` ou `declined` |
| Endpoint do gateway real | `POST https://gateway-de-pagamento.exemplo/v1/confirmations` (fictício, a definir com o gateway escolhido) |
| Onde fica | `server/lib/src/payments/gateway_confirmation.dart` (`GatewayConfirmation`) |

**Na verdade não há chamada de rede:** o endpoint acima é onde ficaria a API real. Hoje o bloco é
só um arquivo que **simula a confirmação**: ele apenas sorteia a resposta, aprovando com a
chance de `PAYMENT_APPROVAL_RATE` (padrão 0,8). Para ligar um gateway real, troca-se só o corpo
de `GatewayConfirmation.respond` pela chamada HTTP ao endpoint do gateway; o resto do servidor e
o contrato desta página não mudam.

Os cafés de cenário continuam valendo antes do bloco, só na demonstração: Mocha Fusi sempre
recusa, Caffe Panna aprova e estorna, Caffe Mocha e Americano sempre aprovam (com
`PAYMENT_SIMULATION=scenarios`, o padrão). Pedido com cafés comuns, ou com
`PAYMENT_SIMULATION=random`, vai ao bloco. Isso não muda o formato de nenhuma resposta da API.

### Pix (015)

`PixCharge` (o mesmo em `Order.pix` e nas rotas abaixo):

```json
{
  "orderId": "ord_1003", "status": "awaiting", "amount": 14.90,
  "code": "00020101021226440014br.gov.bcb.pix0122pix@coffeeshop.invalid...6304A1B2",
  "qr": { "size": 33, "rows": ["111111100...", "..."] },
  "expiresAt": "2026-12-03T10:10:00.000Z", "secondsLeft": 600, "isDemo": true
}
```

| Campo | Regra |
|---|---|
| `status` | `awaiting` → `paid` (pedido `placed`, carrinho sem as linhas pagas), `declined` (pedido `not_paid`), `expired` (prazo vencido, nada cobrado) ou `cancelled` (desistiu) |
| `code` | BR Code (EMV) com a chave `pix@coffeeshop.invalid`: tem cara de Pix, mas **nenhum banco consegue pagar** (domínio `.invalid`, RFC 2606) |
| `qr` | matriz do QR gerada no servidor **do mesmo texto** de `code` (pacote `qr`); `1` = módulo escuro |
| `secondsLeft` | calculado pelo relógio do servidor; o app recomeça a contagem dele a cada resposta |

| Rota | Resposta | Erros |
|---|---|---|
| `GET /orders/{id}/pix` | `200` `PixCharge` (**só lê**) | `404 order_not_found` (inclui outra conta), `404 pix_not_found` |
| `POST /orders/{id}/pix/renew` | `201` `PixCharge` novo (código e prazo novos, mesmo pedido) | `409 pix_already_paid`, `409 pix_not_renewable` |
| `POST /orders/{id}/pix/cancel` | `200` `PixCharge` `cancelled` (repetir → o mesmo) | `409 pix_already_paid` |
| `POST /demo/orders/{id}/pix/settle` | `200` `PixCharge` já respondido (o resultado continua o sorteado) — **Simulado** | `403 demo_disabled`, `409 pix_not_awaiting` |

`Cart.pendingPayment` (`orderId`, `method: pix`, `expiresAt`): o Pix da conta que ainda vale;
`null` sem Pix pendente. `PaymentInfo.status` ganhou `expired` e `cancelled`.

Exige o cabeçalho **`Idempotency-Key`** (`^[A-Za-z0-9_-]{16,64}$`): o app gera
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

Status: até a 1.3.0, `placed` → `preparing` → `on_the_way` → `delivered`; na 1.4.0, as cadeias novas da 016 (abaixo).
Desde a 1.3.0 também `awaiting_payment` (esperando o banco) e `not_paid` (recusado ou estornado),
que ficam fora da sequência e fora dos "mais pedidos"; o avanço de demonstração não os muda.

Erros: `400`, `401`, `404 order_not_found`.

### Detalhamento e encerramento da entrega (016)

**1.4.0.** Status novos e o encerramento com duas confirmações (cliente e entregador).

- Entrega: `placed` → `preparing` → `awaiting_courier` → `on_the_way` → `at_door` →
  `delivered` (alguém confirmou) → `completed`. Retirada: `placed` → `preparing` →
  `ready_for_pickup` → `picked_up`. Também `cancelled` (com `cancellation`). Pedidos antigos
  `delivered` viraram `completed`.
- `Order.delivery` (`DeliveryProgress`): `atDoorAt`, `doorSeen`, `customerConfirmed`,
  `courierDelivered`, `notice` (`absent_retry` ou `null`). A divergência entre as marcações
  **nunca** aparece para o cliente (vai para a fila interna de análise).
- `Order.cancellation` (`Cancellation`): `reason` (`customer`, `absent`, `refused`),
  `cancelledAt` e `refund` (`Refund`: `status`, `amount`, `retainedDeliveryFee`,
  `retainedCancellationFee`, `method`, `cardLast4`). O cupom usado volta à carteira.
- Itens: `sizeMl`, `imageUrl` e `customizationSummary`, gravados no momento da compra.
- Prazos (`DELIVERY_CONFIRM_TIMEOUT_MIN`, 60 por padrão): sem confirmações, `at_door` vira
  `delivered` depois de 1 prazo e `completed` depois de 2; uma confirmação sozinha conclui
  depois de 1 prazo. Valem na leitura e na varredura (`DELIVERY_SWEEP_SECONDS`).

| Rota | Resposta | Erros |
|---|---|---|
| `POST /orders/{id}/received` | `200` `Order` ("Recebi meu café"; repetir → o mesmo) | `404 order_not_found`, `409 invalid_order_state` |
| `POST /orders/{id}/door-seen` | `204` (a animação da porta já tocou) | `404 order_not_found` |
| `POST /demo/orders/{id}/courier` `{ "mark": "delivered" \| "absent" \| "refused" }` | `200` `Order` — **Simulado** (o entregador, até a 028) | `403 demo_disabled`, `409 invalid_order_state`, `400 validation_error` |
| `POST /demo/orders/{id}/review` `{ "decision": "retry" \| "cancel" \| "cancel_full_refund" \| "close" }` | `200` `Order` — **Simulado** (o ADM, até a 025) | `403 demo_disabled`, `409 invalid_order_state`, `400 validation_error` |
| `POST /demo/deliveries/sweep` `{ "now": "<ISO 8601>"? }` | `200 { "closed": n }` — **Simulado** | `403 demo_disabled`, `400 validation_error` |

### Cancelar pedido e reembolso (017)

**1.4.0.** Só o dono; de outra conta → `404 order_not_found`.

| Rota | Resposta | Erros |
|---|---|---|
| `GET /orders/{id}/cancellation` | `200` `CancellationQuote` (`allowed`, `reason`, `refundAmount`, `retainedDeliveryFee`, `retainedCancellationFee`, `feePercent`); nada é gravado | `404 order_not_found` |
| `POST /orders/{id}/cancel` | `200` `Order` (`cancelled`, `cancellation.reason: customer`, `refund.status: processing`); repetir → o mesmo | `409 cancel_not_allowed` |
| `POST /orders/{id}/refund` (cabeçalho `Idempotency-Key`) | `200` `Order` (`refund.status`: `requested`, `refunded` ou `failed`); mesma chave → um estorno só | `400` (sem chave), `409 refund_not_available` |
| `POST /demo/orders/{id}/cancellation/settle` | `200` `Order` (`processing → available` agora) — **Simulado** | `403 demo_disabled` |

- Pode cancelar em `placed`, `preparing` e `awaiting_courier`. Depois (`on_the_way`, `at_door`,
  `ready_for_pickup`, encerrados) → `allowed: false`, `reason: already_out`.
- Valor: antes do preparo, 100% do que foi pago pelos produtos; depois, menos a taxa de
  cancelamento do pedido (`cancellation_fee_percent`, 10%). A taxa de entrega não volta. O
  cupom usado volta à carteira.
- Reembolso: `processing` → (banco simulado, `PAYMENT_DELAY_MS`) `available` → "Solicitar
  reembolso" → `requested` → `refunded` ou `failed` ("Tentar de novo", mesma chave).
- `Cart.cancellationFeePercent` (aviso do pedido) e `GET /legal/cancellation` (políticas, com a
  taxa configurada no texto; não entra no aceite).

### Comprovante e nota fiscal de demonstração (018)

**1.4.0.** Só o dono; de outra conta → `404 order_not_found`. Os arquivos são gerados pelo
servidor (o app só salva ou compartilha) e vão com `Cache-Control: no-store` e o nome no
`Content-Disposition`.

| Rota | Resposta | Erros |
|---|---|---|
| `GET /orders/{id}/receipt` | `200 application/pdf` (comprovante: "Demonstração", "Este comprovante não é documento fiscal.", cupom, personalização e, se cancelado, o reembolso) | `409 receipt_not_available` (sem pagamento aprovado) |
| `GET /orders/{id}/invoice` | `200` `Invoice` (`status` `processing`/`issued`/`cancelled`, `number`, `series`, `accessKey` de 44 dígitos, `issuedAt`, `cancelledAt`) | `409 receipt_not_available` |
| `GET /orders/{id}/invoice/pdf` | `200 application/pdf` (DANFE NFC-e em cupom de 80 mm, QR para a página de demonstração, tarja "CANCELADA") | `409 invoice_not_ready` (em processamento) |
| `GET /orders/{id}/invoice/xml` | `200 application/xml` (leiaute simplificado 4.00, `<tpAmb>2</tpAmb>`, "SEM VALOR FISCAL") | `409 invoice_not_ready` |
| `GET /demo/nfce?chave={44 dígitos}` | `200 text/html` "Documento de demonstração, sem valor fiscal" — **Simulado** | `404` chave desconhecida |

- `Order.invoice` (`Invoice` ou `null`): `null` sem pagamento aprovado.
- Uma nota por pedido: baixar de novo devolve o mesmo número e a mesma chave. Emitida na
  aprovação (cartão ou Pix); falha na emissão deixa `processing` e o servidor tenta de novo a
  cada `FISCAL_RETRY_SECONDS`. Cancelamento ou estorno → `cancelled`.
- Textos do cliente são escapados no XML (sem entidades externas) e no PDF. Emitente fictício e
  como trocar pela emissão real: [SIMULACOES.md](SIMULACOES.md).

### Avaliações dos cafés e do pedido (019)

**1.4.0.** Só quem **recebeu** o café avalia (pedido `delivered`, `completed` ou `picked_up`).
Uma avaliação por café e uma por pedido; repetir edita (idempotente).

| Rota | Corpo | Resposta | Erros |
|---|---|---|---|
| `PUT /me/reviews/products/{id}` | `RatingRequest` `{ "rating": 1..5, "comment": "..." \| null }` | `200` `MyReview` (`rating`, `comment`, `status` `visible`/`hidden`, `updatedAt`) | `403 review_not_allowed` (não recebeu o café), `404 product_not_found`, `400 validation_error` |
| `PUT /orders/{id}/rating` | `RatingRequest` | `200` `MyReview` | `404 order_not_found` (inclusive de outra conta), `409 order_not_received`, `400 validation_error` |

- Campos novos: `Review.verifiedPurchase` (selo "Comprou este café"), `Product.canReview` e
  `Product.myReview` (só no `GET /products/{id}`), `Order.rating` (`OrderRatingState`:
  `orderRated`, `rating`, `pendingProductIds`; `null` se o pedido não foi recebido).
- Comentário: até **250 caracteres como o cliente vê** (um emoji composto conta 1; o servidor
  conta com o pacote `characters`); controle, caracteres invisíveis e marcas de direção são
  removidos (o ZWJ dos emojis fica); no máximo 3 quebras de linha seguidas; só espaços → `null`.
  O texto é guardado e devolvido **igual** (`<script>` volta como texto): a proteção é a consulta
  parametrizada no servidor e o `Text` no app.
- A avaliação do pedido fica só para a loja: não aparece em nenhuma rota de produto.
- Avaliação oculta pela moderação (`hidden`, 026) não entra na média nem na lista; o autor ainda
  a vê em `myReview`.

### Notificações no app (020)

**1.4.0 (fecha a onda 5).** Criadas **pelo servidor** nos eventos do pedido, por conta; o app só
lê. Só as da própria conta, últimos 30 dias, mais nova primeiro.

| Rota | Resposta | Erros |
|---|---|---|
| `GET /me/notifications?cursor=&limit=` (1–20, padrão 20) | `200` `NotificationPage` `{ items: Notification[], nextCursor }` | `400 validation_error` |
| `GET /me/notifications/unread-count` | `200` `{ "count": 3 }`; 1.6.0: mais `demoInterScreen` quando o ADM forçou uma inter tela (ver [`POST /demo/inter-screens`](#post-demointer-screens)) | — |
| `POST /me/notifications/{id}/read` | `204` (idempotente) | `404 notification_not_found` (inclusive de outra conta) |
| `POST /me/notifications/read-all` | `204` | — |
| `POST /demo/pix/{orderId}/expiring` (**Simulado**, DEMO_MODE) | `200` `{ "notified": true }` | `403 demo_disabled`, `404` |

`Notification`: `id`, `type`, `title` (até 120), `body` (até 240), `link { screen, orderId }`,
`read`, `createdAt`. `screen`: `order_detail`, `pix`, `order_rating` ou `chat` (029, onda 7).

| Evento | `type` | Título | Leva a |
|---|---|---|---|
| Pagamento aprovado (cartão, Pix, corpo 1.2.0) | `order_confirmed` | "Pedido confirmado" | `order_detail` |
| Pronto para retirada | `ready_for_pickup` | "Seu pedido está pronto para retirada" | `order_detail` |
| Saiu para entrega | `out_for_delivery` | "Seu pedido saiu para entrega" | `order_detail` |
| Na porta | `at_door` | "Seu café está na porta!" | `order_detail` |
| Entregue, concluído ou retirado | `delivered` e depois `rate_order` | "Pedido entregue. Bom café!" / "Conte como foi seu pedido" | `order_detail` / `order_rating` |
| Aprovado e estornado (007) | `payment_refunded` | "O valor de R$ X foi estornado" | `order_detail` |
| Cancelado por você (017) | `order_cancelled` | "Pedido cancelado" | `order_detail` |
| Entregador não encontrou (sem o "Recebi") | `courier_absent_retry` | "O entregador não encontrou você. Ele vai tentar de novo em breve." | `order_detail` |
| Cancelado na entrega (ausente, recusado) | `delivery_cancelled` | o motivo da 016 | `order_detail` |
| Reembolso disponível / concluído (017) | `refund_available` / `refund_completed` | "Reembolso disponível: R$ X" / "Reembolso concluído: R$ X" | `order_detail` |
| Pix a 2 minutos de expirar | `pix_expiring` | "Seu Pix expira em 2 minutos" | `pix` |
| Nota emitida (018) | `invoice_issued` | "Nota fiscal disponível (demonstração)" | `order_detail` |

- Uma por pedido e tipo (repetir o evento não duplica), menos `courier_absent_retry` (uma por
  tentativa) e `pix_expiring` (uma por cobrança).
- A marcação escondida do entregador (divergência da 016) **não** gera notificação.
- Título e texto só levam números do pedido e valores em R$; o app mostra sempre como texto.

### Perfil e histórico de compras (010)

**1.5.0 (onda 6).** Só a própria conta (`/me`); textos com as mesmas regras do cadastro (005).

| Rota | Corpo | Resposta | Erros |
|---|---|---|---|
| `PATCH /me` | `{ name?, username? }` (ao menos um) | `200 User` | `400 validation_error`, `409 username_taken` |
| `PUT /me/email` | `{ email, password? }` (senha se `hasPassword`) | `200 User` (e-mail novo já confirmado, simulado) | `400` (`password: invalid`), `409 email_taken`, `429` |
| `PUT /me/password` | `{ currentPassword?, newPassword }` | `204`; as outras sessões e lembretes são encerrados | `400` (`currentPassword: invalid`/`required`, regras da senha), `429` (5 erros em 15 min) |
| `GET /me/orders?cursor&limit` | — | `200 { items: OrderSummary[], nextCursor }`, 10 por vez (1–20), mais novo primeiro | `400` (`cursor`, `limit`) |

`User.hasPassword` (novo): `false` em conta Google/Apple que nunca criou senha ("Criar senha", sem
a atual). `OrderSummary`: `id`, `number`, `createdAt`, `status`, `itemsSummary` ("Caffe Mocha M ×2
+ 1 item"), `itemCount`, `total`, `paymentMethod`, `cardLast4` (só os 4 últimos dígitos).

### Meus cupons (022-B)

**1.5.0.** `GET /me/coupons` continua com `items` (disponíveis) e ganha `history`: `{ code, rule,
status: used|expired, date, orderId }`, usados e vencidos nos últimos 90 dias, mais recente primeiro.
Cada cupom disponível traz `expiresToday` (`true` quando faltam menos de 24 h: "Vence hoje").

### Meus dados e excluir conta (021-B)

**1.5.0.** Só a própria conta; barreira de termos.

| Rota | Corpo | Resposta | Erros |
|---|---|---|---|
| `POST /me/data-export` | `{ password }` ou `{ grant }` (Google/Apple, simulado) | `200` JSON formatado, `Content-Disposition: attachment; filename="meus-dados-AAAA-MM-DD.json"` | `400` (`password`/`grant: invalid`), `429 export_too_soon` (1 por hora) ou `429` de senha errada |
| `GET /me/deletion` | — | `200 { deletes, keeps, orderInProgress, refundAvailable, confirmWith }` | — |
| `POST /me/delete` | `{ password }` ou `{ word: "EXCLUIR" }`, `acceptRefundLoss` | `204`; todas as sessões encerradas | `400`, `409 order_in_progress`, `409 refund_not_accepted`, `409 last_admin`, `429` |

O arquivo traz `perfil`, `endereco`, `cartoes` (bandeira, 4 últimos, nome e validade), `pedidos`,
`pagamentos`, `avaliacoes`, `favoritos`, `notificacoes`, `cupons` e `aceites`; nunca hash de senha,
tokens, número de cartão ou CVV. Texto que começa com `=`, `+` ou `@` sai com apóstrofo (planilhas).
Na exclusão, pedidos e notas ficam sem dono e as avaliações aparecem como "Cliente".

### `DELETE /me/cards/{id}` (011-B)

**1.5.0.** Remove um cartão salvo da própria conta ("Meus cartões" no perfil): `204`. Cartão de outra
conta ou que não existe → `404 card_not_found` (a mesma resposta, sem revelar que existe). Pedidos
antigos continuam com os 4 últimos dígitos; pagar com o cartão removido → `404 card_not_found`.

### `POST /me/address/locate` e `POST /me/address/preview`

**1.4.0 (014-B).** Passo do mapa do cadastro de endereço; nenhuma das duas grava nada.

- `locate` (corpo do `PUT /me/address`, sem `point`) → `AddressLocation`: `point` provável,
  `found` (`false` = centro do setor ou a loja; o cliente arrasta o pino), `source`, `tileUrl`,
  `attribution`. Mesmos erros do `PUT` (CEP, Palmas, limite de 30 por minuto).
- `preview` (`{ "point": { "lat": -10.1792, "lng": -48.3281 } }`) → `RoutePreview`: trajeto da
  loja ao ponto, `distanceMeters`, `deliveryFee` (pela distância) e `source`. Ponto fora de
  Palmas → `422 outside_service_area`; sem caminho → `422 no_route`.
- `PUT /me/address` aceita `point` (opcional): válido → `pointStatus: confirmed` e o `point` na
  resposta e no `GET /me`; sem ponto → `pending` (como na 014-A).

### `GET /orders/{id}/map`

**1.4.0 (008).** Mapa da entrega, calculado pelo servidor. Só o dono vê; de outra conta ou
inexistente → `404 order_not_found`.

```json
{
  "orderId": "ord_1003", "deliveryType": "deliver",
  "store": { "lat": -10.1845, "lng": -48.3336 },
  "destination": { "lat": -10.1789, "lng": -48.3276 },
  "route": { "points": [{ "lat": -10.1845, "lng": -48.3336 }, { "lat": -10.1789, "lng": -48.3276 }],
             "distanceMeters": 1200, "durationSeconds": 170 },
  "courier": { "name": "Carlos Lima", "position": { "lat": -10.1820, "lng": -48.3336 } },
  "stage": "on_the_way", "stageLabel": "Saiu para entrega", "etaMinutes": 2,
  "source": "osm", "tileUrl": "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
  "attribution": "© colaboradores do OpenStreetMap"
}
```

- `source`: `osm` (consultado agora), `cache` (trajeto guardado, 30 dias) ou `fallback` (plano B:
  trajeto aproximado em "L", sem imagens; `tileUrl: null`). Serviço fora **nunca** vira erro.
- Retirada: `destination`, `route` e `courier` são `null` (só a loja).
- Entregador: na loja até "Saiu para entrega"; sobre o trajeto, pelo tempo desde a saída (até
  95%); no destino depois da chega. `etaMinutes` é `null` depois da chegada.
- **Taxa de entrega pela distância (008 A-3):** R$ 5,00 até 3 km, mais R$ 1,00 por km (ou
  fração) acima, com teto de R$ 15,00; o "de" riscado fica R$ 2,00 acima. A distância é a do
  trajeto guardado ou, sem ele, a aproximada; o cálculo nunca chama a rede.

## Painel de ADM (024)

Contrato 1.6.0. Todas as rotas `/admin/*` exigem uma sessão cujo papel, lido do banco **em toda
chamada**, seja `adm`. Sem o papel: `403 forbidden` ("Acesso negado.", sem dizer o que existe), e a
tentativa vai para a tabela `access_denials`. O app trata esse `403` como "volta ao login".

| Rota | O que devolve |
|---|---|
| `GET /admin/dashboard` | `AdminDashboard`: `salesToday` (R$, pagos aprovados do dia menos os reembolsos do dia), `ordersToday`, `openOrders`, `pendingReviews`, `computedAt`. "Do dia" no fuso de Palmas-TO (UTC−3) |
| `GET /admin/orders?filter=today\|open\|all&status=&cursor=` | `AdminOrderPage`: 20 `AdminOrderSummary` por vez (`customerName` "Cliente" quando a conta foi excluída) e `nextCursor` |
| `GET /admin/orders/{id}` | `AdminOrder`: o `Order` como o cliente vê (cartão só com os 4 últimos), mais `customer`, `courierMark`, `review` e `timeline` |
| `GET /admin/audit?from=&to=&adminId=&type=&cursor=` | `AuditPage`: `AuditEntry` do mais novo para o mais antigo, 20 por vez; `type` é o prefixo da ação (`demo`, `product`, `user`...) |
| `GET /admin/demo` | `AdminDemo`: `enabled` (`DEMO_MODE`) e a lista de operações |

**Conta ADM só com senha (FR-002a).** `POST /auth/external`, `POST /auth/remembered` e
`POST /auth/resume` respondem `403 staff_password_only` para contas `adm` e `entregador`, com
`details.role` e `details.codeSent` (no `external`, conta sem senha recebe o código de recuperação da
005 para criar a sua). O login dessas contas nunca devolve lembrete nem cookie.

**Senha de novo (FR-008).** As ações sensíveis da 026 levam o cabeçalho `X-Admin-Password`; falta ou
erro → `403 reauth_required`; 5 erros → `429` (limitador `pwd:<id>`).

**Registro de ações.** A tabela `audit_log` só aceita acréscimos (gatilho no Postgres). Antes e
depois são montados pelo servidor, sem senhas, tokens nem dados de cartão.

## Painel de ADM: operação (025)

Contrato 1.6.0. Mesmo portão da 024 (papel `adm` em toda chamada) e toda escrita vai ao registro de
ações com o antes e o depois.

| Rota | O que faz | Erros |
|---|---|---|
| `GET /admin/products?status=`, `POST /admin/products`, `GET`/`PUT`/`DELETE /admin/products/{id}` | `AdminProduct`: tamanhos com preço, custo, ml e `loss` (custo acima do preço, permitido com aviso), adicionais aceitos, `status` (`active`, `unavailable`, `archived`), `sold`, `beanId`, `profile` (amargor, doçura, acidez e corpo de 0 a 5 em meios pontos, ou nulo) e `hasMilk` | `400`, `404`, `409 product_sold` (excluir produto já vendido: arquive) |
| `GET /admin/beans` | Grãos (`Bean`) para o formulário do produto | — |
| `PUT /admin/products/{id}/image` (bytes) | Foto JPG ou PNG até 5 MB, conferida pelos bytes (mesma regra da foto de perfil); `200 { imageUrl }`, servida em `GET /v1/product-images/{id}` | `404`, `413`, `415` |
| `GET`/`POST /admin/categories`, `PUT /admin/categories/{id}` | Categoria (1 a 30 caracteres, sem repetir) com a contagem de produtos | `400`, `409` |
| `GET`/`POST /admin/extras`, `PUT /admin/extras/{id}` | `AdminExtra`: preço, custo, limite (1 a 5) e disponível | `400` |
| `GET`/`POST /admin/promotions`, `PUT /admin/promotions/{id}` | `AdminPromotion`: título, selo, regra, período e o cupom ligado; a primeira é o banner da Home | `400` |
| `GET`/`POST /admin/coupons`, `GET`/`PUT /admin/coupons/{id}` | `AdminCoupon` com `uses`, `discountTotal`, `locked` e `compatibility { categories, sizes, products }` (grupos somados por "e"; vazio = todos) | `400`, `409 coupon_code_taken`, `409 coupon_locked` (cupom usado: só encurtar `endsAt` e mudar `rule`) |
| `GET /admin/fees`, `PUT /admin/fees` (pede `X-Admin-Password`) | `Fees`: `deliveryBase`, `deliveryBaseKm`, `deliveryPerKm`, `deliveryMax`, `cancellationPercent`, `updatedBy`, `updatedAt`. Valem para cotações e pedidos novos; o pedido guarda as suas | `400` (fora da faixa, teto menor que a base), `403 reauth_required`, `429` |
| `GET /admin/reviews` | Fila da 016: divergência, depois não recebido e recusado, depois aguardando confirmação; o mais antigo primeiro | — |
| `GET /admin/reviews/{orderId}` | `ReviewDetail`: pedido, marcações do cliente e do entregador, decisões permitidas e a decisão tomada | `404` (saiu da fila) |
| `POST /admin/reviews/{orderId}/decision` `{ decision, note }` | A primeira decisão vale; estornos pelo fluxo idempotente da 007; o cliente recebe a notificação | `400`, `404`, `409 review_already_decided` (com `decidedBy` e `decidedAt`) |

Os textos do cliente que citam a taxa de cancelamento (aviso antes de "Fazer pedido", detalhamento e
"Políticas de cancelamento e reembolso") usam o valor configurado: `Cart.cancellationFeePercent`,
`CancellationQuote.feePercent` e a marcação `{{taxa}}` do documento.

## Painel de ADM: pessoas (026)

Contrato 1.6.0. Mesmo portão da 024; toda ação vai ao registro. ★ = cabeçalho `X-Admin-Password` a
cada ação (falta ou erro → `403 reauth_required`; 5 erros → `429`).

| Rota | O que faz | Erros |
|---|---|---|
| `GET /admin/users?q&status&role&cursor` | `AdminUserPage` (20 por vez). Busca por nome, usuário ou e-mail com `%`, `_` e `\` tratados como texto. `status`: `active`, `suspended`, `under_review` ou `locked` (bloqueada por tentativas) | `400` |
| `GET /admin/users/{id}` | `AdminUserDetail`: ficha mínima (sem senha, token, cartão nem endereço), último acesso, situação, motivo, nota da análise, pedidos e o histórico de ações de ADM | `404 user_not_found` |
| `POST /admin/users/{id}/password-reset` | `202`; o código vai pela caixa da 005 (o ADM nunca vê) | `409 no_password` (conta Google/Apple) |
| `POST /admin/users/{id}/unlock` | `204`; zera o bloqueio por tentativas | `404` |
| `POST /admin/users/{id}/suspend` ★ `{ reason }` | Suspende (motivo de 1 a 250) e encerra as sessões; o login mostra o motivo só com a senha certa (`403 account_suspended`) | `400`, `409 target_is_admin`, `409 order_in_progress` |
| `POST /admin/users/{id}/reactivate` ★ | Volta a ativa | `409 not_suspended` |
| `POST /admin/users/{id}/review` ★ `{ note? }` e `/review/end` ★ | "Colocar em análise" (nota interna até 500, só o ADM vê) e "Encerrar análise" (030) | `409 target_is_admin`, `409 account_suspended`, `409 not_under_review` |
| `PUT /admin/users/{id}/role` ★ `{ role }` | `cliente`, `adm` ou `entregador`; encerra as sessões; conta de equipe sem senha recebe o código da 005 (`codeSent: true`) | `409 last_admin` (sempre um ADM ativo), `409 order_in_progress` |
| `GET /admin/couriers`, `GET /admin/couriers/{id}` | Lista e ficha dos entregadores, com `counters` (em andamento, concluídas hoje, "Cliente ausente" em 30 dias; 0 até a 028) | `404` |
| `GET /admin/ratings?kind&productId&rating&withComment&blocked&featured&cursor` | `AdminRatingPage`: avaliações de café (`kind=product`) ou do pedido (`kind=order`) | `400` |
| `POST /admin/ratings/{id}/block` `{ reason }`, `/unblock`, `/feature` | Bloquear (sai do público e da média, perde o destaque; motivo interno), desbloquear, destacar (1 por café, troca o atual) | `404`, `409 rating_not_blocked`, `409 rating_blocked` |
| `DELETE /admin/ratings/{id}` | Exclui a de café (o cliente pode avaliar de novo) ou, com o id do pedido, a do pedido | `404` |

Para o cliente: `GET /products/{id}/reviews` traz `featured` e a avaliação em destaque vem primeiro
("Em destaque"). A própria avaliação bloqueada continua aparecendo para o autor como "Oculta pela
moderação" (019). O login grava `users.last_login_at` (migração `021_admin_people`).

## Painel de ADM: monitoramento (027)

Contrato 1.6.0. Mesmo portão da 024 (cliente → `403 forbidden`). Todo cálculo é do servidor, em
centavos; o app só exibe.

**Período** (`summary`, `rankings` e `regions`): `period=today|7d|30d|custom` (padrão `today`), no fuso
de Palmas-TO. "7d" e "30d" terminam hoje e incluem hoje. `custom` pede `from` e `to` como datas
`AAAA-MM-DD` (inclusivas, no máximo 366 dias). Data que não existe (`2026-13-40`), `to` antes de
`from`, intervalo maior que 1 ano, `from`/`to` fora do `custom`, `period` fora da lista ou parâmetro
desconhecido → `400 validation_error`. Toda resposta repete o período (`period`, `from`, `to` em UTC e
`granularity`: `hour` no "Hoje", `day` nos outros).

| Rota | O que faz |
|---|---|
| `GET /admin/dashboard/summary` | `DashboardSummary`: faturamento, descontos, reembolsos, taxas retidas, custo, lucro, pedidos, ticket médio, `missingCostProducts` e a série (`series`: um ponto por hora ou por dia, com `revenue` e `profit`) |
| `GET /admin/dashboard/rankings` | `mostOrdered` (top 10 por unidades no período) e `bestRated` (top 10 pela média, só avaliações visíveis, mínimo 3, de todo o tempo) |
| `GET /admin/dashboard/regions` | `districts` (bairro, pedidos de entrega, clientes diferentes, faturamento e o **centro do bairro**), `pickUp` ("Retirada na loja") e `tileUrl`/`attribution` do mapa (nulos = mapa simplificado) |
| `GET /admin/status` | `ServerStatus`: serviços (`server`, `database`, `map`, `cep`, `payment`, `pix`, `nfce`, `email`) com `state` `ok`/`slow`/`fallback`/`down`, `latencyMs`, `simulated` e `history24h`; tempo de resposta médio e pedidos por minuto (últimos 5 minutos), ligado desde, versões, fila de análise e `errors24h` (código e contagem) |

**Fórmulas** (027 FR-002, research R1):

- Pedidos do período: pagamento aprovado e criados no período.
- Faturamento: valor pago. Descontos: desconto da taxa de entrega + cupom.
- Reembolsos: reembolsos de cancelamento **concluídos** no período (pela data da conclusão).
- Taxas retidas: taxa de cancelamento + taxa de entrega que ficaram com a loja nos pedidos do período.
- Custo: custo **do momento da compra** (`order_items.unit_cost` e `extras_cost`, 025) dos pedidos que
  não foram cancelados antes do preparo. Pedido cancelado depois do preparo entra no custo.
- **Lucro = faturamento − reembolsos − custo.** A soma da série bate com o total.
- `missingCostProducts`: produtos não arquivados com algum tamanho sem custo ("o lucro pode estar
  maior que o real").

**Regiões e LGPD**: o bairro é o do endereço no momento da compra (`orders.address_district`); sem
bairro → "Outros". A resposta nunca traz endereço nem o ponto de um pedido: só o centro do bairro
(`district_centers`, preenchido pela migração com os bairros conhecidos; bairro sem centro vem com
`center: null` e fica só na lista). Pedidos de conta excluída continuam nos totais.

**Status**: o servidor verifica a cada 30 s (banco com `SELECT 1`; mapa e CEP pelo último resultado das
consultas reais, sem chamar os serviços públicos à toa) e guarda as amostras por 24 h. Amarelo: acima
de 1 s ou no plano B; com `MAP_PROVIDER=simulated` ou `CEP_PROVIDER=simulated`, mapa e CEP ficam no
plano B. Os simulados (banco de pagamento, Pix, NFC-e e e-mail da demonstração) aparecem com
`simulated: true`. Cada resposta de erro grava só o código e o status em `error_events` (sem conta,
rota nem corpo), apagados depois de 24 h. Migração `022_admin_monitoring`.

## Painel do entregador (028)

Contrato 1.6.0. As rotas `/courier/*` exigem o papel `entregador`, lido do banco a cada chamada
(cliente ou ADM → `403 forbidden`, registrado como no ADM). A conta de entregador entra **só com
senha** (`403 staff_password_only` com `details.role: entregador` no Google/Apple, na boas-vindas e na
conta lembrada). Conta de demonstração: `entregador` / `entregador@coffee.dev` / `123456` ("Carlos Lima").

| Rota | O que faz | Erros |
|---|---|---|
| `GET /courier/available` | Pedidos de entrega em "Aguardando entregador", sem dono: bairro, distância da loja, número de itens e minutos de espera. Nunca nome nem endereço | — |
| `POST /courier/deliveries/{id}/take` | Pega a entrega (atômico); no máximo 3 em andamento | `409 already_taken` ("Outro entregador já pegou este pedido."), `409 courier_limit` |
| `POST /courier/deliveries/{id}/return` | Devolve antes de iniciar a viagem (`204`) | `409 trip_started` |
| `POST /courier/trip/start` | As entregas pegas passam para "Saiu para entrega" e o cliente é avisado (020) | `409 nothing_to_start` |
| `GET /courier/deliveries` | Minhas entregas em andamento: primeiro nome, endereço completo, destino e itens com a personalização; `assignedByAdmin`, `canReturn`, `retryAvailable` | — |
| `GET /courier/history?cursor` | Concluídas, 20 por vez: só data, bairro e resultado (`received`, `absent`, `refused`, `cancelled`) | `400` |
| `POST /courier/position { lat, lng, at }` | Ponto do GPS a cada 10 s com entrega na rua (`204`). Fora de Palmas, mais de 150 km/h desde o ponto anterior ou sem entrega na rua → `202 { ignored: true }` | `400` |
| `POST /courier/deliveries/{id}/marks { markId, kind, at }` | `arrived` (→ na porta), `received` (confirmação do entregador da 016), `absent`, `refused`, `retry`. `markId` é um UUID do aparelho: repetido devolve a mesma resposta sem marcar de novo | `400`, `409 invalid_transition` |
| `POST /admin/orders/{id}/courier { courierId }` (ADM) | Designa ou redesigna: só entregador ativo, limite de 3; vai ao registro (`courier.assign`). O detalhe do pedido do ADM traz `assignedCourier` | `409 courier_inactive`, `409 courier_limit`, `409 invalid_order_state` |

**"Cliente ausente"** não cancela: a revisão do ADM recebe o motivo `absent` (grupo 2), ou
`divergence` (grupo 1) se o cliente já tocou em "Recebi meu café" (o cliente continua vendo "Pedido
entregue"). Decisões do ADM para o ausente: `wait_retry` (volta a "Saiu para entrega"),
`confirm_delivery`, `cancel_refund` (cancela pela política, a taxa de entrega fica) e `refund_all`
(cancela e devolve tudo). O "Tentar de novo" do entregador fecha essa revisão; o prazo da porta só
recomeça no próximo "Cheguei". **Recusado** segue a regra da 016/017.

**Mapa do cliente**: `GET /orders/{id}/map` traz `courier.source`: `gps` quando há um ponto real com
menos de 30 s; senão `simulated` (a posição pelo trajeto, plano B da 008). O trajeto do GPS é apagado
24 h depois de a entrega terminar. Migração `023_courier`.

## Chat da entrega (029)

Contrato 1.6.0. Um chat por pedido de **entrega**. Escreve-se só com o pedido em "Saiu para entrega"
ou "Estamos na porta" (inclui o "Tentar de novo" da 028); antes, `state: not_open`; depois do "Recebi",
concluído ou cancelado, `state: closed` (só leitura para o cliente). Quem vê: o **cliente do pedido**, o
**entregador da vez** (enquanto a entrega não encerra; o redesignado perde o acesso e o novo vê o
histórico) e o **ADM**, só lendo. Outros → `404` (não revela que existe).

| Rota | Quem | O que faz | Erros |
|---|---|---|---|
| `GET /orders/{id}/chat?after` | cliente | `ChatThread { orderId, state, peerName, messages }`; com `after` (id da última), só as novas | `400`, `404` |
| `POST /orders/{id}/chat/messages { body, clientMessageId }` | cliente | `201 ChatMessage`; o mesmo `clientMessageId` devolve a mesma mensagem (não duplica) | `400`, `404`, `409 chat_not_open`, `409 chat_closed`, `429 chat_rate_limited` |
| `GET /courier/deliveries/{id}/chat?after` | entregador da vez | Igual, mais `quickReplies` ("Cheguei", "Estou a 5 minutos", "Não encontrei o endereço", "Pode descer?") | `400`, `404` |
| `POST /courier/deliveries/{id}/chat/messages` | entregador da vez | Igual ao do cliente | idem |
| `GET /admin/chats?courier&order&username&cursor` | ADM | Pedidos com mensagens (número, entregador, @usuário, data da última, quantidade, estado), 20 por vez; `%`, `_` e `\` como texto; `order` só dígitos | `400` |
| `GET /admin/chats/{orderId}` | ADM | A conversa, só leitura; cada leitura vai ao registro (`chat.read`, filtro `type=chat`) | `404` |

**Texto** (portão 1.5.0): de 1 a 250 caracteres como a pessoa vê; controles, invisíveis e marcas de
direção (`U+202E` e afins) são removidos; só espaços → `400`; nunca vira link nem HTML no app.
**Limite**: 10 mensagens por minuto por pessoa (`429 chat_rate_limited`, "Aguarde um pouco para
enviar."). **Aviso**: cada mensagem cria uma notificação `chat_message` (020) para o outro lado, uma por
conversa até ser lida, sem o texto da mensagem; o entregador recebe pelo painel. **Guarda**: as
mensagens são apagadas 6 meses depois do encerramento do pedido (na varredura das entregas); conta
excluída (021-B) aparece como "Cliente removido". Migração `024_chat`.

## Perfil em análise e bloqueado (030)

Contrato 1.6.0. A situação da conta é conferida **depois das credenciais certas** no login, no
`external`, no `remembered` e no `resume`, e **em toda chamada com sessão**. Bloqueada vence em
análise; credenciais erradas continuam com o `401` da 005, sem revelar a situação.

| Código | Quando | `details` |
|---|---|---|
| `403 account_under_review` | conta em análise | nenhum (a nota interna nunca vai ao cliente) |
| `403 account_suspended` | conta bloqueada | `reason` (até 250 caracteres, mostrado como texto) |

Ao responder um desses códigos, o servidor encerra as sessões e os aparelhos lembrados da conta.
As ações do ADM ("Colocar em análise" e "Encerrar análise", `POST /admin/users/{id}/review` e
`/review/end`) estão na seção da 026. Contas de demonstração: `cliente_analise` e
`cliente_bloqueado` (senha `123456`).

## Demonstração (Simulado)

Detalhes, onde ficam e como remover: [SIMULACOES.md](SIMULACOES.md).

Desde a 1.6.0 (024), as rotas `/demo/*` exigem a sessão de ADM (cliente → `403 forbidden`), menos
`/demo/inbox` e `/demo/nfce`. `/demo/reset` e `/demo/legal/{type}/publish` aceitam a chave
`X-Demo-Key` **ou** a sessão de ADM. As operações num pedido agem como o dono do pedido e são
registradas como `demo.<operação>`.

### `POST /demo/inter-screens`

1.6.0 (024, decisão do dono de 2026-12-04). O ADM força uma inter tela de erro da 004 para **todas
as contas de cliente e entregador**, nunca para quem é ADM (nem para ele mesmo). Só ADM e
`DEMO_MODE`; registrada como `demo.interscreens`.

```json
{ "screen": "server_down" }
```

| Campo | Regra |
|---|---|
| `screen` | `no_internet`, `server_down`, `unexpected_error`, `product_unavailable`, `order_not_found` ou `not_found`; outro valor → `400 validation_error`. A sessão expirada não entra, porque tiraria todo mundo da conta |

Resposta `201 { "id": "dis_...", "screen": "server_down", "expiresAt": "..." }`. Cada conta recebe
cada envio **uma vez**, em até **2 minutos**, no campo `demoInterScreen` de
`GET /me/notifications/unread-count` (`{ "count": 3, "demoInterScreen": { "id": "dis_...",
"screen": "server_down" } }`); o campo não vem para ADM. O app mostra a inter tela por cima da tela
em que a pessoa está, e "Tentar novamente" a devolve para lá.

### `POST /demo/orders/{id}/advance`

**Simulado.** Avança **uma** etapa do pedido (sessão de ADM, 1.6.0) e devolve o pedido (`200`). Na 1.4.0 para em
`at_door` (entrega) ou `picked_up` (retirada) e devolve o pedido igual; o fim vem das
confirmações (016). Pedido que não existe → `404` e nada muda. Só funciona
com o servidor em `DEMO_MODE=true`; desligado → `403 demo_disabled`.

### `POST /demo/reset`

**Simulado.** Restaura os dados de demonstração (`204`). Só funciona com o servidor em
`DEMO_MODE=true` **e** o cabeçalho `X-Demo-Key` igual a `DEMO_RESET_KEY`; senão
`403 demo_disabled` (sem dizer se a chave estava errada).

### `GET /demo/inbox`

**Simulado.** Pública. A caixa de e-mails de demonstração, onde chega o código da recuperação de
senha. Parâmetro `to`: o e-mail ou o usuário da conta (1–254 caracteres).

**`200 OK`** — as últimas 5 mensagens da conta, da mais nova para a mais antiga:

```json
{ "messages": [{ "subject": "Seu código do Coffee Shop", "body": "Seu código para criar uma senha nova é 482913. Ele vale por 15 minutos e só uma vez. …", "createdAt": "2026-12-03T12:00:00Z" }] }
```

Conta que não existe → lista vazia. Só funciona com `DEMO_MODE=true`; desligado →
`403 demo_disabled`, e o app esconde o aviso "Caixa de demonstração". Com `MAILER=smtp`, nada é
gravado aqui.

### `POST /demo/legal/{type}/publish`

**Simulado.** Publica uma versão nova (versão vigente + 0.1) dos Termos (`terms`), da Política
(`privacy`) ou dos Créditos (`credits`), para testar o novo aceite. Mesma proteção do reset:
`DEMO_MODE=true` **e** `X-Demo-Key` igual a `DEMO_RESET_KEY`; senão `403 demo_disabled`.

```json
{ "changesSummary": "Novo prazo de cancelamento." }
```

**`200 OK`** — o `LegalDocument` novo. Depois disso, toda conta passa pela
[barreira dos termos](#barreira-dos-termos) até aceitar. Erros: `400 validation_error`
(`changesSummary` de 1 a 500 caracteres), `403 demo_disabled`, `404 not_found` (tipo fora da lista).
