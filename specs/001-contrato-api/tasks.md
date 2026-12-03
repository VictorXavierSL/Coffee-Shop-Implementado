---

description: "Tarefas da 001 Contrato da API — parte BASE (onda 1)"
---

# Tasks: Contrato da API Evidente e Único — parte BASE (onda 1)

**Input**: Design documents from `specs/001-contrato-api/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/openapi.yaml](contracts/openapi.yaml),
[quickstart.md](quickstart.md)

**Tests**: obrigatórios — a spec pede verificação automática (FR-009) e a constitution exige
testes de contrato (IX) e testes com textos maliciosos (VIII, portão 1.5.0).

**Escopo**: só a fatia BASE. Rotas das ondas 2–8 (FR-005) ficam para os planos de cada onda.
O servidor (`server/`), o `HttpApiClient` e o banco são da **002 base**; aqui só entra o que o
contrato e o simulador precisam.

**Parada**: estas tarefas só começam depois da aprovação explícita do dono (skill
`/ondas-specs`). Comandos bloqueados por falta de administrador → parar e avisar.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: pode rodar em paralelo (arquivos diferentes, sem dependência pendente)
- **[Story]**: US1–US4 da [spec.md](spec.md)

---

## Phase 1: Setup

**Purpose**: ferramenta e pacote novo do contrato

- [X] T001 Conferir Flutter ≥ 3.27 / Dart ≥ 3.6 com `flutter --version`; se não houver, usar o zip oficial em `%USERPROFILE%\tools\flutter` (sem administrador, PATH do usuário) e anotar o caminho em `specs/001-contrato-api/quickstart.md` (seção Pré-requisitos)
- [X] T002 Criar o pacote Dart puro `packages/api_contract/` com `pubspec.yaml` (deps: `yaml`; dev: `test`, `lints`), `analysis_options.yaml` e `lib/api_contract.dart` exportando `src/`
- [X] T003 Copiar [contracts/openapi.yaml](contracts/openapi.yaml) para `packages/api_contract/openapi.yaml` (fonte única) e trocar a frase "Rascunho do plano..." de `info.description` por "Fonte única do contrato; resumo no README e detalhe em docs/API.md"
- [X] T004 Adicionar `api_contract` (path `../api_contract`) como `dev_dependency` e `http` como dependência em `packages/core/pubspec.yaml` (exceção 1.7.1); rodar `flutter pub get` em `packages/core`

---

## Phase 2: Foundational (bloqueia todas as histórias)

**Purpose**: carregar o contrato e validar respostas — base da verificação automática

- [X] T005 Implementar `ContractDocument` em `packages/api_contract/lib/src/contract.dart`: carrega o `openapi.yaml`, resolve `$ref` (schemas, responses, parameters), encontra a operação por método + caminho com parâmetros (`/orders/{id}`) e lista as respostas previstas
- [X] T006 Implementar `ResponseValidator` em `packages/api_contract/lib/src/response_validator.dart`: confere status previsto para a rota, `required`, tipos, `enum`, `nullable`, `pattern`, `minimum`/`maximum`, `minItems`/`maxItems`, `format: date-time`, `allOf` e o envelope `Error`; devolve a lista de divergências no formato `ROTA · campo · esperado X, veio Y`
- [X] T007 [P] Testes do validador em `packages/api_contract/test/response_validator_test.dart`: aceita os exemplos do contrato; acusa campo ausente, tipo errado, enum inválido, `null` não permitido, status não previsto e rota inexistente
- [X] T008 Atualizar `ApiException` em `packages/core/lib/src/api/api_client.dart`: campo opcional `details` (Map) lido de `error.details` (data-model.md: Envelope de erro `error.details`); em `ApiClientX._expect`, só falhas de rede (`TimeoutException`, `http.ClientException`, `SocketException` quando disponível) viram `network_error`/`timeout`; qualquer outro erro é relançado (corrige o mascaramento achado na revisão)
- [X] T009 Adicionar `HttpMethod.delete` ao atalho `ApiClientX` (`delete`) em `packages/core/lib/src/api/api_client.dart` para as próximas ondas, sem uso ainda

**Checkpoint**: contrato carregável e validador testado.

---

## Phase 3: User Story 2 — Contrato único seguido por simulador e servidor (Priority: P1) 🎯 MVP

**Goal**: o simulador em memória segue exatamente a 1.0.0 e uma bateria única acusa divergências.

**Independent Test**: [quickstart.md](quickstart.md) cenários 3 e 5.

### Tests for User Story 2

- [X] T010 [US2] Escrever a bateria única em `packages/core/test/contract/contract_suite.dart`: função `runContractSuite(ApiClient Function() makeClient)` que chama as 13 rotas da 1.0.0 (casos de sucesso e cada erro listado no `openapi.yaml`) e valida cada resposta com `ResponseValidator`; inclui a repetição do `POST /orders` com a mesma chave (um só pedido no histórico) e a chave reutilizada com outro corpo (`422 idempotency_key_reused`)
  - **Nota (002, 2026-12-02):** a bateria foi movida para `packages/api_contract/lib/src/contract_suite.dart` (Dart puro) para o servidor também rodá-la; o `packages/core` a usa por um adaptador (`test/contract/api_client_caller.dart`).
- [X] T011 [US2] Incluir na bateria os casos de acesso negado de [research.md R9](research.md#r9-portão-de-acesso-160--rotas-restritas-da-base): sem token, token inválido, token expirado (relógio injetável), depois do logout, pedido de outro cliente (`404` e status inalterado no avanço), `demo/reset` sem modo/sem chave/chave errada → `403 demo_disabled`; limite de tentativas: 5 senhas erradas seguidas → `429 account_locked` com `details.retryAfterSeconds`, senha certa também recusada durante o bloqueio, liberado depois de 15 min (relógio injetável); e-mail inexistente: `401` nas 4 primeiras e `429` na 5ª, igual a um e-mail real (research R11 L2)
- [X] T012 [US2] Incluir na bateria os textos maliciosos de [research.md R8](research.md#r8-segurança-de-texto-portão-150--campos-da-base) em cada campo (`' OR '1'='1`, `<script>alert(1)</script>`, `\r\n`, caracteres de controle, 10 000 caracteres, `%` e `_` na busca, tipos errados como `quantity: "2"`): esperado `400 validation_error` ou lista vazia na busca, nunca `500`, e nenhuma `message` contendo SQL, nome de tabela ou pilha
- [X] T013 [P] [US2] Criar `packages/core/test/contract/mock_contract_test.dart` rodando a bateria contra `MockApiClient(latency: Duration.zero)` envolvido no `AuthorizedApiClient`
- [X] T014 [P] [US2] Criar `packages/core/test/contract/server_contract_test.dart` rodando a bateria contra o servidor em `String.fromEnvironment('CONTRACT_BASE_URL')`; sem a variável, o grupo é pulado com a mensagem "servidor não configurado" (o `HttpApiClient` usado aqui é entregue pela 002 base; até lá o teste fica pulado)

### Implementation for User Story 2

- [X] T015 [US2] Reescrever os dados de `packages/core/lib/src/api/mock_database.dart` conforme data-model.md (seção Dados de demonstração): produtos em português com preços em R$ (Product.sizes, ProductSize.price), Iced Latte indisponível (Product.isAvailable), notas, contagem e características dentro dos limites (Product.rating, Product.reviewCount, Product.features), taxa cheia R$ 7,00 e cobrada R$ 5,00 (PriceSummary.deliveryFeeOriginal, PriceSummary.deliveryFee), conta Ana com nome, `username` `ana` e `role` `cliente` (User.name, User.username, User.role), endereço em Palmas-TO (Address.title, Address.line), entregador Carlos Lima (Order.courier) e tempo estimado (Order.estimatedMinutes); valores do resumo calculados como em data-model.md (PriceSummary.subtotal, PriceSummary.discount, PriceSummary.discountLabel, PriceSummary.total); senha comparada por hash de teste simples (o hash real é do servidor da 002)
- [X] T016 [US2] Sessões no `MockDatabase` com token aleatório (`Random.secure`, base64url) e validade (Session.token, Session.expiresAt), com relógio injetável `DateTime Function() now` para os testes; limite de tentativas conforme data-model.md (seção Limite de tentativas): contador e `lockedUntil` por **e-mail digitado normalizado**, exista a conta ou não (data-model.md: Limite de tentativas, "Contado por"; research R11 L2)
- [X] T017 [US2] Criar a validação central em `packages/core/lib/src/api/mock_validation.dart` aplicando as regras de data-model.md a LoginRequest.email, LoginRequest.password, QuoteRequest.items, OrderItemRequest.productId, OrderItemRequest.size, OrderItemRequest.quantity, OrderRequest.paymentMethod, OrderRequest.address (Address.title, Address.line), o parâmetro `q` (até 60) e ids de caminho (Id); tipo errado → `400 validation_error` com `details.fields`, nunca exceção
- [X] T018 [US2] Atualizar `packages/core/lib/src/api/mock_api_client.dart`: usar a validação de T017; login devolve `token`, `expiresAt`, `user`; `GET /orders/{id}` confere o dono **antes** e não altera nada (FR-007); produto indisponível → `422 product_unavailable`; `paymentMethod` fora de `pix|credit|debit` → `422 invalid_payment_method`; `POST /orders` idempotente pela chave (data-model.md: OrderRequest `Idempotency-Key`, IdempotencyRecord.key, IdempotencyRecord.requestHash, IdempotencyRecord.orderId): sem chave ou fora do formato → `400 validation_error`, mesma chave e corpo → mesmo pedido com `Idempotent-Replayed`, corpo diferente → `422 idempotency_key_reused` (research R11 L1); erros 404/405 no envelope. (O cabeçalho `X-Contract-Version` é só do servidor; o simulador não o envia.)
- [X] T019 [US2] Adicionar ao `MockApiClient` as rotas `GET /health` (sempre `ok`), `POST /demo/orders/{id}/advance` (máquina de estados de data-model.md: OrderStatus, idempotente em `delivered`, retirada pula `on_the_way`) e `POST /demo/reset` (com `demoMode` e `demoKey` no construtor; padrão desligado → `403 demo_disabled`)
- [X] T020 [US2] Atualizar os modelos em `packages/core/lib/src/models/models.dart`: `User.username`, `User.role`, `Session.expiresAt` (data-model.md: User.username, User.role, Session.expiresAt), `PaymentMethod` (`pix`, `credit`, `debit` — data-model.md: OrderRequest.paymentMethod) e leitura tolerante a campos desconhecidos
- [X] T021 [US2] Atualizar `packages/core/lib/src/repositories/repositories.dart`: `OrderRepository.place` recebe `PaymentMethod` e a `idempotencyKey` (gerada por quem chama, 24 bytes de `Random.secure` em base64url, sem pacote novo — research R11 L1); novo `OrderRepository.advanceDemo(id)` (`POST /demo/orders/{id}/advance`); `AuthRepository.login` guarda `expiresAt`
- [X] T022 [US2] Atualizar `packages/core/test/mock_api_client_test.dart` para a 1.0.0 (preços em R$, `pix`, avanço por `advanceDemo` e não por leitura) e rodar `flutter test` em `packages/core` até ficar verde
- [X] T023 [US2] Ajustar o app ao novo `core` sem mudar o visual: trocar `'Dinheiro/Carteira'` por `PaymentMethod` e o botão "Atualizar status" para chamar `advanceDemo` nas cenas em `lib/scenes/order/order_server.dart`, `lib/scenes/order/order_view_model.dart` e `lib/scenes/order_tracking/order_tracking_server.dart`; `Formatters.money` em `packages/core/lib/src/utils/validators.dart` passa a `R$ 14,90`; atualizar os fakes em `test/` e rodar `flutter analyze` e `flutter test` na raiz

**Checkpoint**: simulador na 1.0.0, bateria verde contra ele, app compilando com R$.

---

## Phase 4: User Story 3 — Contrato completo da fatia base (Priority: P1)

**Goal**: cada requisito de dados da onda 1 tem rota no contrato (SC-003 para a onda 1) e as rotas simuladas estão marcadas.

**Independent Test**: cruzar 001 FR-005 (Servidor 002) e 002 FR-004/FR-012 (base) com o `openapi.yaml`: 100% com rota.

- [X] T024 [US3] Criar `docs/SIMULACOES.md` com a seção "Operações de demonstração": `POST /v1/demo/orders/{id}/advance` e `POST /v1/demo/reset` (o que fazem, onde estão no simulador e no servidor, `DEMO_MODE`/`DEMO_RESET_KEY`, como remover)
- [X] T025 [US3] Conferir no `packages/api_contract/openapi.yaml` que toda rota `demo/*` tem `x-simulated: true` e "Simulado" no `summary`, com link para `docs/SIMULACOES.md`; anotar em `specs/001-contrato-api/plan.md` a tabela "requisito da onda 1 → rota"

---

## Phase 5: User Story 1 — Entender a API pelo README (Priority: P1)

**Goal**: README e `docs/API.md` evidentes e iguais ao contrato.

**Independent Test**: [quickstart.md](quickstart.md) cenário 1 (SC-001).

- [X] T026 [US1] Reescrever `docs/API.md` para a 1.0.0: endereço base `/v1` (local `http://localhost:8080/v1`, Android `http://10.0.2.2:8080/v1`), autenticação com validade, moeda R$, datas UTC, paginação, envelope com `details`, tabela completa de erros (20 do servidor, incluindo `429 account_locked` e `422 idempotency_key_reused`, + `network_error` e `timeout` do app), as 13 rotas com exemplos de Palmas-TO em R$ e link para `packages/api_contract/openapi.yaml`
- [X] T027 [US1] Substituir a seção "5. API" do `README.md` por "Contrato da API" (no índice, antes de "Como rodar"): endereço base, autenticação, formato de erro, versão 1.0.0 e tabela das 13 rotas (método, caminho, login, usada por, link para o detalhe em `docs/API.md`), marcando as rotas "Simulado"; trocar "servidor mockado no app" pelo servidor separado (detalhes de execução virão da 002) e registrar R$ e Palmas-TO (governança da constitution)
- [X] T028 [US1] Marcar no resumo do README as rotas do contrato sem uso no app como "não utilizada" (edge case da spec) — na 1.0.0: `GET /health` passa a ser usada pela 002/004; `demo/reset` fica "só demonstração"

---

## Phase 6: User Story 4 — Evoluir o contrato sem quebrar o app (Priority: P2)

**Goal**: versão e histórico visíveis; o app ignora campos novos.

**Independent Test**: [quickstart.md](quickstart.md) cenário 7 e o teste T030.

- [X] T029 [US4] Criar `docs/API_CHANGELOG.md` com a regra de versão de [research.md R3](research.md#r3-endereço-base-e-versão) e a entrada **1.0.0 — 2026-12-02** listando as mudanças incompatíveis (prefixo `/v1`, R$, `GET /orders/{id}` sem efeito, `paymentMethod` `pix|credit|debit`, `422 product_unavailable`, dados de Palmas-TO) e as compatíveis (`expiresAt`, `username`, `role`, `details`, `health`, `demo/*`, `429 account_locked`)
- [X] T030 [P] [US4] Teste em `packages/core/test/models_forward_compat_test.dart`: JSON de `Product`, `User` e `Order` com um campo extra desconhecido é lido sem erro e sem perder os campos conhecidos

---

## Phase 7: Polish & Cross-Cutting

- [X] T031 [P] Registrar em `docs/ARQUITETURA.md` o pacote `api_contract` (contrato único + validador) e o fluxo "contrato primeiro, em fatias"
- [X] T032 Rodar `dart analyze` e `dart test` em `packages/api_contract`, `flutter analyze` e `flutter test` na raiz e em `packages/core`; todos sem avisos e verdes
- [X] T033 Validar o quickstart (cenários 1, 2, 3, 5, 6, 7 e 8; o 4 fica para depois da 002 base) e marcar o resultado em `specs/001-contrato-api/quickstart.md`

---

## Dependencies & Execution Order

- **Setup (T001–T004)** → **Foundational (T005–T009)** → histórias.
- **US2 (T010–T023)** é o MVP e vem primeiro: as outras histórias documentam o que a US2 entrega.
- **US3 (T024–T025)** depende de T003 e T019.
- **US1 (T026–T028)** depende de US2 e US3 (documenta o contrato final da base).
- **US4 (T029–T030)** depende de T003; pode correr junto com US1.
- **Polish (T031–T033)** por último.
- Dentro da US2: T010 → T011/T012; T015–T017 → T018 → T019; T020 → T021 → T022 → T023.
- Depois desta spec: **002 base** (servidor, banco, seed, `HttpApiClient`, fora do ar) usa o
  `packages/api_contract` e destrava o T014 e o cenário 4 do quickstart.

## Parallel Opportunities

- T007 em paralelo com T008/T009 (pacotes diferentes).
- T013 e T014 em paralelo (arquivos diferentes, mesma bateria).
- T029/T030 em paralelo com T026–T028.
- T031 em paralelo com T032.

### Parallel Example: User Story 2

```text
Depois de T010–T012:
  T013 mock_contract_test.dart
  T014 server_contract_test.dart
```

## Implementation Strategy

1. **MVP**: Setup + Foundational + US2 → simulador e app na 1.0.0 com a bateria verde.
2. US3 + US1 → documentação evidente (README, `docs/API.md`, `docs/SIMULACOES.md`).
3. US4 → histórico e compatibilidade.
4. Seguir para a 002 base com o contrato congelado em 1.0.0 (mudanças depois disso entram no
   histórico).
