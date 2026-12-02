---

description: "Tarefas da 002 Servidor Mock Separado — parte BASE (onda 1)"
---

# Tasks: Servidor Mock Separado com Banco — parte BASE (onda 1)

**Input**: Design documents from `specs/002-servidor-mock-postgres/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/cli-e-configuracao.md](contracts/cli-e-configuracao.md),
[quickstart.md](quickstart.md); **001 base concluída** (`packages/api_contract` com o contrato
1.0.0 e o simulador alinhado).

**Tests**: obrigatórios (constitution IX e portões 1.5.0/1.6.0; spec US4 e edge cases).

**Parada**: só começa depois da aprovação explícita do dono. Download/instalação bloqueados por
falta de administrador → parar e avisar (não contornar).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: pode rodar em paralelo
- **[Story]**: US1–US4 da [spec.md](spec.md)

---

## Phase 1: Setup

- [ ] T001 Postgres portátil: escrever `server/tool/pg_local.ps1` (`init` com `initdb -U coffee -A scram-sha-256 -E UTF8 --locale=C --pwfile`, `start`/`stop`/`status` com `pg_ctl`, `createdb coffee_shop` e `coffee_test`), usando `%USERPROFILE%\tools\pgsql` e `%USERPROFILE%\tools\pgdata`, e o equivalente `server/tool/pg_local.sh`; o script só avisa (não baixa) se os binários não existirem; `start` usa `-l pg.log` e, se falhar, mostra as últimas linhas do log; recusa pasta com espaço no caminho (research S11)
- [ ] T002 Baixar o zip oficial de binários do PostgreSQL 16+ para Windows em `%USERPROFILE%\tools\pgsql` (permitido pelo dono, sem administrador) e rodar `pg_local.ps1 init` e `start`; se algo for bloqueado, parar e avisar
- [ ] T003 Criar o pacote `server/` com `pubspec.yaml` (`shelf`, `shelf_router`, `postgres` ^3, `bcrypt`, `crypto`; dev: `test`, `lints`, `api_contract` path `../packages/api_contract`), `analysis_options.yaml` e `dart pub get`
- [ ] T004 [P] Criar `server/.env.example` com as variáveis de [contracts/cli-e-configuracao.md](contracts/cli-e-configuracao.md) (inclui `SERVER_DEBUG_DELAY_MS=0`) e conferir que `server/.env` é ignorado pelo `.gitignore`
- [ ] T005 [P] Criar `server/docker-compose.yml` **opcional** (serviço Postgres 16 com as mesmas variáveis), com comentário "Sugestão — não é necessário"

---

## Phase 2: Foundational (bloqueia todas as histórias)

- [ ] T006 `server/lib/src/config.dart`: `Config.fromEnvironment()` com carregador simples de `.env` (sem pacote), validação de cada variável (faixas de contracts/cli-e-configuracao.md) e erro que cita a variável sem mostrar segredos
- [ ] T007 `server/migrations/001_base.sql` com as tabelas de data-model.md (users, login_attempts, sessions, categories, products, product_sizes, promotions, settings, orders, order_items, idempotency_keys, schema_migrations) com as colunas e limites de cada uma (data-model.md: users.name, users.email, users.username, users.password_hash, users.role, login_attempts.identifier, login_attempts.failed_attempts, login_attempts.locked_until, idempotency_keys.key, idempotency_keys.request_hash, idempotency_keys.order_id, users.address_title, users.address_line, sessions.token_hash, sessions.expires_at, sessions.revoked_at, products.rating, products.review_count, products.features, product_sizes.code, product_sizes.price, orders.status, orders.delivery_type, orders.address_title, orders.address_line, orders.payment_method, orders.estimated_minutes, order_items.quantity, order_items.unit_price), incluindo os `CHECK` de users.role, product_sizes.code, product_sizes.price, orders.status, orders.delivery_type, orders.payment_method, endereço obrigatório na entrega e order_items.quantity, e a sequência `order_seq` a partir de 1001
- [ ] T008 `server/lib/src/db/database.dart`: pool do `postgres` 3.x, `migrate()` (aplica `migrations/*.sql` em ordem e grava `schema_migrations`), `transaction()`, conexão com 5 tentativas e erro "Banco de dados indisponível em HOST:PORTA. Veja o README, seção Servidor."; só `Sql.named` com parâmetros; `statement_timeout` de 5 s; conexão perdida no meio de uma requisição → `503 service_unavailable` e nova conexão na próxima; limpeza na subida de `login_attempts` sem uso há 24 h e de `idempotency_keys` com mais de 24 h (research S11)
- [ ] T009 [P] `server/lib/src/http/responses.dart`: `jsonOk`, `jsonCreated`, `noContent` e `apiError(status, code, message, {details})` no envelope da 001
- [ ] T010 Middlewares em `server/lib/src/http/`: `request_log.dart` (sem corpo/senha/token, `\r\n` neutralizados), `error_boundary.dart` (→ `500 internal_error` sem detalhes), `cors.dart` (origens localhost/127.0.0.1), `contract_version.dart` (`X-Contract-Version: 1.0.0`), `body_limit.dart` (64 KB → `413`), `json_only.dart` (`415`) e `debug_delay.dart` (atraso de `SERVER_DEBUG_DELAY_MS`, 0–5000, só com `DEMO_MODE=true`, usado pelo quickstart da 004)
- [ ] T011 `server/lib/src/validation/validator.dart`: validação central com as regras de 001 research R8 para LoginRequest.email, LoginRequest.password, `q`, Id (categoryId e ids de caminho), DeliveryType, PaymentMethod, OrderItemRequest.productId/size/quantity, QuoteRequest.items, Address.title, Address.line (../001-contrato-api/data-model.md); tipo errado → `400 validation_error` com `details.fields`
- [ ] T012 `server/lib/src/auth/password_hasher.dart` (bcrypt, custo de `BCRYPT_COST`) e `server/lib/src/auth/session_service.dart` (token 32 bytes `Random.secure` base64url, grava sessions.token_hash com SHA-256, sessions.expires_at com `SESSION_TTL_HOURS`, `revoke`, `resolve` só se `revoked_at IS NULL AND expires_at > now()`, relógio injetável)
- [ ] T013 Middleware `server/lib/src/http/auth.dart`: rotas públicas `POST /auth/login`, `GET /health`, `POST /demo/reset`; demais exigem sessão válida → `401 unauthorized`; tentativa negada registrada no log (rota, data/hora, motivo)
- [ ] T014 `server/lib/server.dart`: `buildHandler(Config, Database)` montando o `Pipeline` na ordem de research S2 e o `Router`; rota inexistente → `404 not_found`, método errado → `405 method_not_allowed`
- [ ] T015 [P] Testes de unidade sem banco em `server/test/unit/`: `config_test.dart`, `validator_test.dart` (inclui os textos maliciosos da 001 R8), `middlewares_test.dart` (413, 415, 404, 405, CORS, cabeçalho de versão, `500` sem detalhes) e `session_service_test.dart` (expiração com relógio injetado)
- [ ] T016 [P] Ajuda de testes `server/test/support/test_db.dart`: conecta em `coffee_test`, migra e limpa; sem Postgres, marca os grupos como pulados com "Postgres não disponível"

**Checkpoint**: servidor sobe vazio com middlewares, validação e sessão testados.

---

## Phase 3: User Story 1 — Subir o servidor e usar o app com ele (Priority: P1) 🎯 MVP

**Goal**: as 13 rotas da 1.0.0 com dados persistentes e o app usando o servidor por HTTP.

**Independent Test**: [quickstart.md](quickstart.md) cenários 1, 2, 3 e 8.

### Tests for User Story 1

- [ ] T017 [P] [US1] `server/test/contract/server_contract_test.dart`: roda a bateria de contrato da 001 (`packages/api_contract`) contra `buildHandler` com o banco de teste (todas as rotas, erros, acesso negado e textos maliciosos)
- [ ] T018 [P] [US1] `server/test/integration/persistence_test.dart`: cria pedido, fecha o pool, abre outro handler e encontra o pedido (SC-003); `' OR '1'='1` no login e na busca não muda o resultado; concorrência: 5 logins errados simultâneos bloqueiam exatamente uma vez, e-mail inexistente recebe o mesmo `429` na 5ª tentativa, dois `POST /orders` simultâneos com a mesma chave criam um só pedido, dois `advance` simultâneos avançam uma etapa cada sem pular
- [ ] T019 [P] [US1] `server/test/unit/pricing_test.dart`: centavos, taxa da entrega e retirada, `discount` e `discount_label` (data-model.md: Regras de negócio da base — Preço) e `order_status_test.dart` (máquina de status e minutos estimados); `server/test/integration/login_lockout_test.dart`: 5 erros → `429` com tempo restante, senha certa recusada no bloqueio, liberado depois de 15 min (relógio injetável), contador zera no login certo, 5 logins errados simultâneos contam certo, e-mail inexistente não bloqueia

### Implementation for User Story 1

- [ ] T020 [US1] `server/lib/src/seed/seed_base.dart`: seed base de data-model.md (seção Seed base) com o hash bcrypt gerado na hora; `seedIfEmpty()` usado na subida
- [ ] T021 [US1] Rotas de autenticação em `server/lib/src/auth/auth_routes.dart`: `POST /auth/login` (sempre roda o bcrypt; mensagem genérica `invalid_credentials`; limite de tentativas da research S6 com login_attempts.identifier, login_attempts.failed_attempts e login_attempts.locked_until (data-model.md) contado pelo e-mail digitado, exista a conta ou não, com bcrypt contra hash falso quando o e-mail não existe (research S11) → `429 account_locked` com `details.retryAfterSeconds`; devolve `token`, `expiresAt`, `user` sem segredos), `POST /auth/logout` (`revoked_at`), `GET /me`
- [ ] T022 [P] [US1] `server/lib/src/catalog/catalog_routes.dart`: `GET /categories` (por `position`), `GET /products` (`categoryId`, `q` com `ILIKE … ESCAPE` e escape de `%`/`_`/`\`), `GET /products/{id}` (`404 product_not_found`), `GET /promotions`
- [ ] T023 [US1] `server/lib/src/orders/pricing.dart` e `server/lib/src/orders/order_routes.dart`: `POST /orders/quote` e `POST /orders` (erros de data-model.md: Regras de negócio da base — Pedido; idempotência por idempotency_keys.key, idempotency_keys.request_hash e idempotency_keys.order_id na mesma transação do pedido (research S11); nome e preço copiados em order_items.name e order_items.unit_price; courier das `settings`), `GET /orders/{id}` só do dono e sem alterar nada
- [ ] T024 [US1] `server/lib/src/health/health_routes.dart`: `GET /health` com `SELECT 1` (`200` ok; `503 service_unavailable` com `database: down`)
- [ ] T025 [US1] `server/lib/src/demo/demo_routes.dart`: `POST /demo/orders/{id}/advance` (dono; `SELECT … FOR UPDATE` e revalidação da transição depois da trava; `server/lib/src/orders/order_status.dart`; `DEMO_MODE=false` → `403 demo_disabled`)
- [ ] T026 [US1] `server/bin/server.dart` e `server/bin/migrate.dart`: carregam `Config`, conectam (mensagem clara e código 1 sem banco), migram, `seedIfEmpty`, sobem em `0.0.0.0:PORT` e imprimem `Coffee Shop API 1.0.0 em http://0.0.0.0:PORT/v1`
- [ ] T027 [US1] `packages/core/lib/src/api/http_api_client.dart`: `HttpApiClient(baseUrl, {http.Client? client, Duration timeout = 10 s})` com URL + query codificada, JSON, mapeamento de rede → `network_error`, tempo esgotado → `timeout`, corpo de erro → `ApiException`; envia os cabeçalhos do `ApiRequest` (inclui `Idempotency-Key`); resposta que chega depois do tempo limite é ignorada; exportar em `packages/core/lib/core.dart`
- [ ] T028 [P] [US1] `packages/core/test/http_api_client_test.dart` com `MockClient` do pacote `http/testing.dart`: sucesso, erro de negócio, 500, sem rede e tempo esgotado
- [ ] T029 [US1] `lib/app/api_config.dart` (padrões por plataforma, `API_BASE_URL`, `USE_MOCK_API`) e troca em `lib/app/app_dependencies.dart` de `MockApiClient` por `HttpApiClient` (ou o simulador com `USE_MOCK_API=true`), mantendo o `AuthorizedApiClient`
- [ ] T030 [US1] Ligar o `server_contract_test.dart` da 001 (`packages/core/test/contract/`) ao `HttpApiClient` e rodá-lo com `--dart-define=CONTRACT_BASE_URL=http://localhost:8080/v1`

**Checkpoint**: servidor real atendendo o app; contrato verde dos dois lados.

---

## Phase 4: User Story 2 — Restaurar os dados de demonstração (Priority: P2)

**Goal**: voltar ao seed em menos de 1 minuto.

**Independent Test**: [quickstart.md](quickstart.md) cenário 4.

- [ ] T031 [US2] `reset()` em `server/lib/src/seed/seed_base.dart`: numa transação, `TRUNCATE … RESTART IDENTITY CASCADE` das tabelas de dados, reinicia `order_seq` e aplica o seed; `server/bin/reset.dart` imprime o tempo gasto
- [ ] T032 [US2] `POST /demo/reset` em `server/lib/src/demo/demo_routes.dart`: só com `DEMO_MODE=true`, `DEMO_RESET_KEY` não vazio e `X-Demo-Key` igual (comparação em tempo constante); senão `403 demo_disabled` e registro no log
- [ ] T033 [P] [US2] `server/test/integration/reset_test.dart`: cria dados, restaura, confere só o seed e tempo < 60 s; casos de `403` do reset pela API

---

## Phase 5: User Story 3 — Aviso de servidor fora do ar (Priority: P2)

**Goal**: falha de conexão ou erro interno → aviso de fora do ar com "Tentar novamente"; erro de negócio → mensagem do erro.

**Independent Test**: [quickstart.md](quickstart.md) cenários 5 e 6.

- [ ] T034 [US3] Em `packages/core/lib/src/api/api_client.dart`: `ApiException.timeout`, `isServerDown` (`network_error`, `timeout`, 500, 502, 503, 504) e `isBusiness`
- [ ] T035 [US3] Nos ViewModels `lib/scenes/launch/launch_view_model.dart`, `lib/scenes/login/login_view_model.dart`, `lib/scenes/home/home_view_model.dart`, `lib/scenes/product_detail/product_detail_view_model.dart`, `lib/scenes/order/order_view_model.dart` e `lib/scenes/order_tracking/order_tracking_view_model.dart`: guardar a última ação; com `isServerDown`, expor o estado "Servidor fora do ar. Tente novamente." e `retry()` que repete a ação; a repetição automática vale só para leituras; o envio do pedido só repete por toque e **com a mesma chave de idempotência**, que só muda quando o carrinho muda (001 research R11 L1); erros de negócio continuam mostrando a mensagem (a inter tela da 004 substitui esse estado na mesma onda)
- [ ] T036 [P] [US3] Testes em `test/scenes/` (fakes de `test/helpers/fakes.dart` lançando `ApiException.network` e `500`): estado de fora do ar, `retry()` repete a ação e senha errada mostra a mensagem de negócio
- [ ] T037 [P] [US3] `server/test/integration/database_down_test.dart`: sem banco, `bin/server.dart` sai com código 1 e a mensagem clara; com o banco caindo depois, `GET /health` → `503`

---

## Phase 6: User Story 4 — Testes continuam rodando sem servidor (Priority: P3)

**Goal**: `flutter test` verde sem servidor e sem banco.

**Independent Test**: [quickstart.md](quickstart.md) cenário 7.

- [ ] T038 [US4] Conferir que nenhum teste do app nem do `core` depende de servidor (os de servidor ficam atrás de `CONTRACT_BASE_URL`) e que os testes do `server/` que pedem banco são pulados sem Postgres; rodar tudo com o servidor parado

---

## Phase 7: Polish & Cross-Cutting

- [ ] T039 README: nova seção "Servidor de demonstração" (pré-requisitos sem administrador, Postgres portátil com `pg_local.ps1`, `.env`, migrar, subir, apontar o app com `API_BASE_URL`, restaurar, Docker Compose como **sugestão**) e atualização de "Estrutura de pastas", "Como rodar" e "Testes"; conta de demonstração e dados em Palmas-TO/R$ (governança da constitution)
- [ ] T040 [P] `docs/ARQUITETURA.md`: servidor separado (camadas, middlewares, `HttpApiClient` como Strategy, simulador só para testes) e `docs/SIMULACOES.md`: seção do seed e do reset
- [ ] T041 `dart analyze` e `dart test` em `server/`; `flutter analyze` e `flutter test` na raiz e em `packages/core`; todos sem avisos e verdes
- [ ] T042 Validar os 8 cenários do [quickstart.md](quickstart.md) e marcar o resultado

---

## Dependencies & Execution Order

- **001 base concluída** → Setup (T001–T005) → Foundational (T006–T016) → histórias.
- **US1 (T017–T030)** é o MVP; US2, US3 e US4 dependem dela.
- **US2 (T031–T033)** depende de T020 e T025.
- **US3 (T034–T037)** depende de T027/T029; T035 depende de T034.
- **US4 (T038)** depois de US1 e US3.
- **Polish (T039–T042)** por último.
- Dentro da US1: T020 → T021–T025 → T026; T027 → T028/T029 → T030.

## Parallel Opportunities

- T004 e T005; T009 e T015/T016.
- T017, T018 e T019 (arquivos de teste diferentes).
- T022 em paralelo com T021 (rotas diferentes).
- T028 em paralelo com T029.
- T033, T036, T037 e T040.

### Parallel Example: User Story 1

```text
T017 server_contract_test.dart
T018 persistence_test.dart
T019 pricing_test.dart + order_status_test.dart
```

## Implementation Strategy

1. **MVP**: Setup + Foundational + US1 → app falando com o servidor real.
2. US2 (restauração) e US3 (fora do ar) → apresentações reproduzíveis e erros claros.
3. US4 + Polish → testes sem infraestrutura e README completo.
4. Em seguida, na mesma onda: 003 e 004 (a inter tela de fora do ar substitui o estado simples
   da T035).
