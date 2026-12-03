# Tasks: Autenticação e Criação de Conta (005, onda 2)

**Input**: `specs/005-autenticacao-contas/` — [plan.md](plan.md), [spec.md](spec.md),
[research.md](research.md), [data-model.md](data-model.md),
[contracts/auth-1.1.0.md](contracts/auth-1.1.0.md), [quickstart.md](quickstart.md)

**Tests**: incluídos. A constitution (princípio IX e portão de segurança de texto 1.5.0) e a regra
6 do `ONDAS.md` pedem que cada spec entregue os próprios testes, inclusive os textos maliciosos.

**Parada obrigatória**: estas tarefas só rodam depois do `/speckit-analyze` e da **aprovação do
dono** (ponto 44 da linha do tempo). Se um comando for bloqueado por permissão, parar e avisar.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: pode rodar em paralelo (arquivos diferentes, sem depender de tarefa aberta)
- **[Story]**: história da spec (US1 … US6)

## Path Conventions

App em `lib/`, dados em `packages/core`, DS em `packages/design_system`, contrato em
`packages/api_contract`, servidor em `server/`, testes do app em `test/`.

---

## Phase 1: Setup (Shared Infrastructure)

- [X] T001 Conferir a constitution 2.1.0 (exceções do princípio X para `image_picker` e `flutter_secure_storage`) e adicionar os dois pacotes em `pubspec.yaml`; rodar `flutter pub get` e anotar as versões no `plan.md` (Technical Context)
- [X] T002 [P] Acrescentar `MAILER`, `EXTERNAL_AUTH`, `SESSION_TTL_SECONDS`, `REMEMBER_TTL_DAYS` e `COOKIE_SECURE` em `server/.env.example`, com os padrões da tabela "Configuração nova" do `plan.md`
- [X] T003 [P] Ler as variáveis novas em `server/lib/src/config.dart` (com `copyWith`) e cobrir em `server/test/unit/config_test.dart`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: contrato primeiro (regra 2 do `ONDAS.md`), depois banco, segurança comum e o encaixe
do app. Nenhuma história começa antes desta fase.

### Contrato 1.1.0

- [X] T004 Subir `packages/api_contract/openapi.yaml` para **1.1.0**: rotas, modelos (`User.provider`, `User.emailConfirmed`, `AuthResult`, `RememberedAccount`) e códigos novos de [contracts/auth-1.1.0.md](contracts/auth-1.1.0.md); `version` e `X-Contract-Version` = 1.1.0
- [X] T005 [P] Registrar a 1.1.0 em `docs/API_CHANGELOG.md` (MINOR, `email` vira apelido de `identifier` até a 2.0.0)
- [X] T006 Acrescentar à bateria `packages/api_contract/lib/src/contract_suite.dart` os casos das regras 1–8 de [contracts/auth-1.1.0.md](contracts/auth-1.1.0.md), agrupados por história (ficam falhando até o simulador e o servidor) e ajustar `packages/api_contract/test/response_validator_test.dart` aos modelos novos

### Banco e seed

- [X] T007 Criar `server/migrations/002_auth.sql` com as mudanças de `users` (`data-model.md` → `users.password_hash`, `users.provider`, `users.email_confirmed_at`, `users.avatar_id`, `users.username`) e as tabelas novas (`data-model.md` → `remembered_devices.id`, `remembered_devices.user_id`, `remembered_devices.token_hash`, `remembered_devices.previous_hash`, `remembered_devices.session_token_hash`, `remembered_devices.login_hint`, `remembered_devices.created_at`, `remembered_devices.last_used_at`, `remembered_devices.expires_at`, `remembered_devices.revoked_at`; `ip_attempts.ip`, `ip_attempts.scope`, `ip_attempts.failures`, `ip_attempts.window_start`, `ip_attempts.locked_until`; `external_identities.provider`, `external_identities.subject`, `external_identities.user_id`, `external_identities.created_at`; `password_resets.id`, `password_resets.user_id`, `password_resets.code_hash`, `password_resets.salt`, `password_resets.attempts`, `password_resets.requested_at`, `password_resets.expires_at`, `password_resets.used_at`; `demo_inbox.id`, `demo_inbox.user_id`, `demo_inbox.to_address`, `demo_inbox.subject`, `demo_inbox.body`, `demo_inbox.created_at`; `user_avatars.id`, `user_avatars.user_id`, `user_avatars.content_type`, `user_avatars.data`, `user_avatars.created_at`); limpar `login_attempts` (`data-model.md` → `login_attempts.identifier`)
- [X] T008 Atualizar `server/lib/src/seed/seed_base.dart` com Bia Google e Caio Apple e as identidades externas (`data-model.md`, "Seed"); a Ana ganha `provider = 'password'`; `POST /demo/reset` limpa as tabelas novas em `server/lib/src/demo/demo_routes.dart`

### Segurança comum no servidor

- [X] T009 [P] Estender `server/lib/src/validation/validator.dart`: `identifier`, `username`, `name`, `password` novo (8–72, letra e número, `details.password`), `code` (6 dígitos), `provider`/`grant` e e-mail **sem `\r`/`\n`** (research R10; `data-model.md` → `users.username`) com testes em `server/test/unit/validator_test.dart`, incluindo os textos maliciosos de R10
- [X] T010 Criar `server/lib/src/auth/rate_limiter.dart`: contador por conta com a chave `user:<id>` / `id:<identificador>` (`data-model.md` → `login_attempts.identifier`) e por IP com escopos `login`, `recovery`, `register` (`data-model.md` → `ip_attempts.scope`, `ip_attempts.failures`, `ip_attempts.locked_until`), UPSERT atômico, `429 account_locked` / `429 too_many_attempts` com `retryAfterSeconds`; IP pela conexão, ignorando `X-Forwarded-For` (research R2)
- [X] T011 Criar `server/lib/src/auth/remember_service.dart`: criar lembrete, girar no `resume`, detectar reuso pelo `previous_hash` e revogar, ligar à sessão, montar o cookie `cs_remember` (`HttpOnly; SameSite=Strict; Path=/v1/auth; Max-Age`, `Secure` com `COOKIE_SECURE`) ou devolver no corpo com `"remember": "body"` (research R1; `data-model.md` → `remembered_devices.token_hash`, `remembered_devices.previous_hash`, `remembered_devices.expires_at`, `remembered_devices.revoked_at`)
- [X] T012 [P] `server/lib/src/http/cors.dart`: `Access-Control-Allow-Credentials: true` só para as origens permitidas; teste em `server/test/unit/middlewares_test.dart` (origem de fora não recebe o cabeçalho)
- [X] T013 [P] `server/lib/src/auth/session_service.dart`: validade por `SESSION_TTL_SECONDS`, `revokeAll(userId)` (sessões e lembretes) para a troca de senha
- [X] T014 [P] Teste de log em `server/test/unit/middlewares_test.dart`: `password`, `newPassword`, `code` e o lembrete nunca aparecem no log de requisições (research R10)

### Base no `core` e no app

- [X] T015 [P] Modelos em `packages/core/lib/src/models/`: `User` com `provider` e `emailConfirmed` (leitura tolerante a campo ausente, como a onda 1), `AuthResult` e `RememberedAccount` (`data-model.md`, "No app" → `RememberedAccount`); testes em `packages/core/test/models_forward_compat_test.dart`
- [X] T016 [P] `packages/core/lib/src/session/remember_vault.dart`: interface `RememberVault` (`read`, `write`, `clear`) e `CookieVault` (web, não guarda nada); exportar em `packages/core/lib/core.dart`
- [X] T017 [P] `packages/core/lib/src/api/http_api_client.dart`: na web, `BrowserClient()..withCredentials = true` (import condicional, sem pacote novo); teste em `packages/core/test/http_api_client_test.dart`
- [X] T018 `lib/app/secure_storage_vault.dart`: `RememberVault` nativo com `flutter_secure_storage`; `lib/app/app_dependencies.dart` escolhe `CookieVault` na web e este no Android/iOS
- [X] T019 `lib/app/post_login_router.dart`: fila de etapas `LoginStep` (research R8) — na 005 só a Home; documentar o encaixe para a 021-A (aceite) e a 014-A (endereço) em `docs/ARQUITETURA.md`; teste em `test/app/post_login_router_test.dart` (teste do `PostLoginRouter` feito em `test/scenes/onda2_scenes_test.dart`)
- [X] T020 [P] Simulador: alinhar a base do `packages/core/lib/src/api/mock_api_client.dart` e do `mock_database.dart` aos modelos 1.1.0 (campos novos do `User`, contas Bia e Caio)

**Checkpoint**: contrato 1.1.0 publicado, migração aplicada, bateria rodando (falhando nas
histórias), app compilando com o `PostLoginRouter`.

---

## Phase 3: User Story 1 - Entrar com e-mail ou nome de usuário (Priority: P1) 🎯 MVP

**Goal**: login por e-mail **ou** usuário, com a mensagem genérica "Usuário ou senha incorretos.".

**Independent Test**: quickstart, cenários 1 e 2 (primeira parte).

### Tests for User Story 1

- [X] T021 [P] [US1] Casos de login por `identifier` e pelo apelido `email` na bateria (regra 1 do contrato) em `packages/api_contract/lib/src/contract_suite.dart`
- [X] T022 [P] [US1] Testes da `LoginViewModel` (campo "E-mail ou usuário", validação local, mensagem genérica) em `test/scenes/login_view_model_test.dart`

### Implementation for User Story 1

- [X] T023 [US1] `server/lib/src/auth/auth_routes.dart`: login por `identifier` (com `@` → e-mail, senão usuário em minúsculas; `data-model.md` → `users.username`), bcrypt falso para conta inexistente, contador por conta do T010, mensagem "Usuário ou senha incorretos.", resposta `AuthResult` com o lembrete do T011
- [X] T024 [P] [US1] Mesmo comportamento no simulador `packages/core/lib/src/api/mock_api_client.dart`
- [X] T025 [US1] `packages/core/lib/src/repositories/repositories.dart`: `AuthRepository.login(identifier:, password:)` guardando o lembrete no `RememberVault` quando vier no corpo
- [X] T026 [US1] Cena `lib/scenes/login/`: rótulo "E-mail ou usuário", dica com as duas formas da conta de demonstração, ida pelo `PostLoginRouter`; layout do grupo 1 da prévia 04
- [X] T027 [US1] Trocar a frase do catálogo em `lib/app/inter_screens/error_catalog.dart` e `docs/INTER_TELAS.md` para "Usuário ou senha incorretos." (se ainda diferente)

**Checkpoint**: Ana entra por `ana@coffee.dev` e por `ana`.

---

## Phase 4: User Story 5 - Boas-vindas com a foto e entrada rápida (Priority: P1)

**Goal**: conta lembrada → boas-vindas; sessão válida → Home com 1 toque; vencida → tela de senha;
"Trocar de conta" e "Sair" esquecem o aparelho.

**Independent Test**: quickstart, cenários 3, 4, 5, 10 e 11.

### Tests for User Story 5

- [X] T028 [P] [US5] Bateria: `remembered`, `resume` (token novo, giro, reuso → `404`), `logout` que esquece e o cookie (regras 5 e 6 do contrato) em `packages/api_contract/lib/src/contract_suite.dart`
- [X] T029 [P] [US5] Integração com Postgres em `server/test/integration/remember_test.dart`: sessão vencida com lembrete válido → `401 session_expired`; lembrete vencido → `404`; reuso revoga o aparelho (feito em `server/test/integration/wave2_test.dart`, grupo "conta lembrada")
- [X] T030 [P] [US5] Testes das ViewModels `welcome` e `password` e da Launch em `test/scenes/welcome_view_model_test.dart`, `test/scenes/password_view_model_test.dart` e `test/widget_test.dart`

### Implementation for User Story 5

- [X] T031 [US5] Rotas `POST /auth/remembered`, `POST /auth/resume` e `POST /auth/logout` (esquece o aparelho e apaga o cookie) em `server/lib/src/auth/auth_routes.dart` e `server/lib/server.dart` (`data-model.md` → `remembered_devices.login_hint`, `remembered_devices.session_token_hash`)
- [X] T032 [P] [US5] Mesmas rotas no simulador `packages/core/lib/src/api/mock_api_client.dart`
- [X] T033 [US5] `AuthRepository.remembered()`, `resume()` e `logout()` que limpa o `RememberVault` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T034 [P] [US5] Componente `Avatar` (foto ou iniciais, tamanhos) em `packages/design_system/lib/src/components/avatar/` (três arquivos), exportado e no Sample App
- [X] T035 [US5] Cena nova `lib/scenes/welcome/` (5 papéis): foto ou iniciais, nome, "Entrar", "Trocar de conta"; loading "Entrando…"
- [X] T036 [US5] Cena nova `lib/scenes/password/` (5 papéis): mesma foto e nome, campo de senha, mesmas regras do login, "Esqueci minha senha" (abre a US6)
- [X] T037 [US5] `lib/scenes/launch/`: `remembered` → boas-vindas; `404` → Onboarding; fora do ar e sem internet seguem a 004
- [X] T038 [US5] `lib/app/session_expired.dart`: `401` no meio do uso abre a tela de senha **por cima** (ou a folha do provedor) e, ao entrar, fecha e a tela de baixo recarrega; sem conta lembrada → login completo; teste em `test/flows/sessao_expirada_test.dart`
- [X] T039 [US5] "Sair" no menu da Home chama o logout que esquece o aparelho, em `lib/scenes/home/`

**Checkpoint**: fechar e abrir a aba → boas-vindas → Home com 1 toque.

---

## Phase 5: User Story 2 - Criar conta com confirmação de e-mail simulada (Priority: P1)

**Goal**: cadastro com nome, usuário, e-mail, senha e foto opcional; confirmação automática.

**Independent Test**: quickstart, cenário 6.

### Tests for User Story 2

- [X] T040 [P] [US2] Bateria: `register` (`201`, `409 email_taken`, `409 username_taken`, `422` com `details.password`) e foto (regra 8: `413`, `415`, `nosniff`) em `packages/api_contract/lib/src/contract_suite.dart`
- [X] T041 [P] [US2] Testes da `RegisterViewModel` (requisitos de senha, campo em uso, foto que falha sem perder a conta) em `test/scenes/register_view_model_test.dart`

### Implementation for User Story 2

- [X] T042 [US2] `server/lib/src/auth/email_confirmer.dart` (`EmailConfirmer` + `AutoApproveConfirmer`, `data-model.md` → `users.email_confirmed_at`) e a rota `POST /auth/register` em `server/lib/src/auth/auth_routes.dart`, com o limite por IP `register` do T010
- [X] T043 [US2] `server/lib/src/avatars/avatar_routes.dart`: `PUT /me/avatar` (bytes mágicos, limite de 5 MB só nesta rota: o `PUT /me/avatar` fica fora dos filtros globais `bodyLimit` (64 KB) e `jsonOnly` da onda 1, com teste em `server/test/unit/middlewares_test.dart`), `DELETE /me/avatar` e `GET /avatars/{id}` com `nosniff` (`data-model.md` → `user_avatars.content_type`, `user_avatars.data`, `user_avatars.id`; `users.avatar_id`)
- [X] T044 [P] [US2] Cadastro e foto no simulador `packages/core/lib/src/api/mock_api_client.dart` (corpo binário no `ApiRequest`)
- [X] T045 [US2] `AuthRepository.register(...)`, `uploadAvatar(bytes, type)` e `removeAvatar()` em `packages/core/lib/src/repositories/repositories.dart`; `HttpApiClient` envia corpo binário
- [X] T046 [P] [US2] Componente `PasswordRules` (lista de requisitos com o que falta) em `packages/design_system/lib/src/components/password_rules/`, exportado e no Sample App
- [X] T047 [US2] Cena nova `lib/scenes/register/` (5 papéis): campos, foto com `image_picker` (galeria ou câmera, `maxWidth/maxHeight 1024`, `imageQuality 85`), etapas "Confirmando e-mail" → "E-mail confirmado" (≥ 600 ms cada), mensagens do catálogo da 004; layout do grupo 1 da prévia 04
- [X] T048 [US2] Link "Criar conta" no login, em `lib/scenes/login/`

**Checkpoint**: conta nova criada, logada e com as iniciais quando sem foto.

---

## Phase 6: User Story 3 - Entrar com Google ou Apple (simulado) (Priority: P2)

**Goal**: botões que simulam a autorização e entram com Bia Google / Caio Apple.

**Independent Test**: quickstart, cenário 7.

### Tests for User Story 3

- [X] T049 [P] [US3] Bateria: `external` com `demo-google` e `demo-apple` (`200`), comprovante desconhecido (`401 invalid_grant`) em `packages/api_contract/lib/src/contract_suite.dart`
- [X] T050 [P] [US3] Teste do cancelamento e da boas-vindas de conta externa com sessão vencida (repete a folha, sem tela de senha) em `test/scenes/welcome_view_model_test.dart`

### Implementation for User Story 3

- [X] T051 [US3] `server/lib/src/auth/external_identity.dart`: `ExternalIdentityProvider` + `SimulatedProvider` (escolha por `EXTERNAL_AUTH`) e a rota `POST /auth/external` (`data-model.md` → `external_identities.provider`, `external_identities.subject`)
- [X] T052 [P] [US3] Mesma rota no simulador `packages/core/lib/src/api/mock_api_client.dart`
- [X] T053 [P] [US3] Componente `ProviderButton` (Google e Apple) em `packages/design_system/lib/src/components/provider_button/`, exportado e no Sample App
- [X] T054 [US3] Folha de autorização simulada e os dois botões no login e na boas-vindas, em `lib/scenes/login/` e `lib/scenes/welcome/`; `AuthRepository.external(provider)`

**Checkpoint**: os quatro caminhos de login funcionam (SC-005).

---

## Phase 7: User Story 4 - Proteção contra tentativas repetidas (Priority: P2)

**Goal**: bloqueio por conta (somando e-mail e usuário) e o limite por IP.

**Independent Test**: quickstart, cenários 2 e 9.

### Tests for User Story 4

- [X] T055 [P] [US4] Bateria: e-mail e usuário somam no mesmo contador; a 21ª falha do mesmo IP em contas diferentes → `429 too_many_attempts` (regras 1 e 2 do contrato)
- [X] T056 [P] [US4] Integração em `server/test/integration/login_lockout_test.dart`: conta inexistente e existente com a mesma resposta e o tempo dentro de ±100 ms; bloqueio termina em 15 min (relógio injetado)

### Implementation for User Story 4

- [X] T057 [US4] Ligar o limite por IP no login e na tela de senha em `server/lib/src/auth/auth_routes.dart` (o que bater primeiro vale) e no simulador
- [X] T058 [US4] Mensagem do `429 too_many_attempts` igual à do `account_locked` em `lib/app/inter_screens/error_catalog.dart`, com teste em `test/app/inter_screens/error_catalog_test.dart`

**Checkpoint**: SC-003 conferido.

---

## Phase 8: User Story 6 - Recuperar a senha com código (Priority: P2)

**Goal**: "Esqueci minha senha" com código de 6 dígitos e caixa de demonstração.

**Independent Test**: quickstart, cenário 8.

### Tests for User Story 6

- [X] T059 [P] [US6] Bateria: `forgot` sempre `202` igual; `reset` com código errado, vencido, usado e esgotado → o mesmo `400 invalid_code`; depois do sucesso, token antigo `401` e `resume` `404`; código só na `/demo/inbox` (regras 3 e 4 do contrato)
- [X] T060 [P] [US6] Integração em `server/test/integration/password_recovery_test.dart`: 60 s entre pedidos, 15 min de validade, 5 tentativas, `MAILER=smtp` não grava na caixa (SC-008); conta da Bia Google recebe a orientação de entrar pelo Google
- [X] T061 [P] [US6] Testes da `PasswordRecoveryViewModel` (aviso da caixa só com a rota ligada, contagem de 60 s) em `test/scenes/password_recovery_view_model_test.dart`

### Implementation for User Story 6

- [X] T062 [US6] `server/lib/src/auth/mailer.dart` (`Mailer`, `DemoInboxMailer` com a linha no terminal, `SmtpMailer` esqueleto; `data-model.md` → `demo_inbox.to_address`, `demo_inbox.body`)
- [X] T063 [US6] `server/lib/src/auth/password_recovery.dart` e as rotas `POST /auth/password/forgot` e `/reset` (`data-model.md` → `password_resets.code_hash`, `password_resets.salt`, `password_resets.attempts`, `password_resets.expires_at`, `password_resets.used_at`), com o limite por IP `recovery` e `revokeAll` do T013; conta só de Google/Apple recebe no "e-mail" a orientação de entrar pelo provedor, com a mesma resposta `202` (FR-020)
- [X] T064 [US6] `GET /demo/inbox` só com `DEMO_MODE` em `server/lib/src/demo/demo_routes.dart`
- [X] T065 [P] [US6] Recuperação e caixa no simulador `packages/core/lib/src/api/mock_api_client.dart`
- [X] T066 [P] [US6] Componente `CodeInput` (6 dígitos) em `packages/design_system/lib/src/components/code_input/`, exportado e no Sample App
- [X] T067 [US6] Cena nova `lib/scenes/password_recovery/` (5 papéis): pedir código → código + senha nova; aviso "📬 Caixa de demonstração" que abre o "e-mail"; volta à tela de senha com "Senha alterada. Entre com a nova senha."; links no login e na tela de senha

**Checkpoint**: senha trocada pela caixa de demonstração em menos de 2 min (SC-007).

---

## Phase 9: Polish & Cross-Cutting Concerns

- [X] T068 [P] Textos maliciosos de R10 em todos os campos da 005, no servidor e no simulador, em `server/test/integration/malicious_text_test.dart` (entram na esteira da 009) (no simulador, os textos maliciosos rodam pela bateria do contrato)
- [X] T069 [P] `docs/SIMULACOES.md`: confirmação de e-mail, Google/Apple e carteiro — o que é simulado e como ligar o real (trocar o `AutoApproveConfirmer`, `EXTERNAL_AUTH` e `MAILER`)
- [X] T070 [P] `docs/API.md` e a tabela "Contrato da API" do README com as rotas 1.1.0
- [X] T071 README: Launch → boas-vindas (divergência aprovada na clarificação), contas de demonstração (Ana por e-mail e por usuário, Bia Google, Caio Apple), variáveis novas do `.env`, nota de que a senha `123456` é só da demonstração
- [X] T072 Teste de fluxo `test/flows/conta_test.dart`: cadastro → Home; sair → login completo; login → fechar → boas-vindas → Home; sessão vencida → tela de senha → Home; recuperação → nova senha
- [ ] T073 Rodar `flutter analyze`, `flutter test`, `cd packages/core && flutter test`, `cd packages/api_contract && dart test`, `cd server && dart test` e a bateria por HTTP; conferir o quickstart na tela com o dono
- [X] T074 Registrar a entrega na linha do tempo (`/linha-do-tempo adicionar: …`) e marcar as tarefas `[X]`

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (Fase 1) → Foundational (Fase 2) → histórias → Polish.
- A Fase 2 bloqueia todas as histórias (contrato, migração, limitador, lembrete, `PostLoginRouter`).

### User Story Dependencies

- **US1** (login): só da Fase 2. É o MVP.
- **US5** (boas-vindas): depende da US1 (o login cria o lembrete).
- **US2** (cadastro): da Fase 2; usa o `Avatar` da US5 para as iniciais (ou faz o componente antes).
- **US3** (Google/Apple): da US5 (boas-vindas de conta externa).
- **US4** (bloqueio): da US1.
- **US6** (recuperação): da US5 (tela de senha) e do T013 (`revokeAll`).

### Within Each User Story

- Bateria/testes primeiro (falhando) → servidor e simulador → repositório → DS → cena → checkpoint.

### Parallel Opportunities

- Fase 1: T002 e T003.
- Fase 2: T005, T009, T012–T017 e T020 em paralelo depois do T004/T007.
- Em cada história, os testes [P] e os componentes do DS [P] rodam juntos; servidor e simulador
  (arquivos diferentes) também.
- Depois da US1, US2 e US4 podem andar em paralelo com a US5.

## Parallel Example: User Story 1

```text
T021 bateria do login por identifier      (packages/api_contract)
T022 testes da LoginViewModel             (test/scenes)
T024 simulador                            (packages/core)
```

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Fases 1 e 2.
2. US1 → validar o cenário 1 do quickstart → parar e mostrar ao dono.

### Incremental Delivery

US1 → US5 (boas-vindas, a primeira tela que o cliente vê) → US2 → US4 → US3 → US6 → Polish.
Cada passo fecha com a bateria verde nos dois lados (simulador e servidor).

### Parallel Team Strategy

Uma pessoa no servidor (T023, T031, T042, T051, T063), outra no app (cenas e DS), com a bateria
de contrato como ponto de encontro.

## Notes

- Total: **74 tarefas** (Setup 3 · Foundational 17 · US1 7 · US5 12 · US2 9 · US3 6 · US4 4 ·
  US6 9 · Polish 7).
- Notas cruzadas fora desta spec: aceite dos termos e rodapé → 021-A; endereço no primeiro login →
  014-A (as duas encaixam no `PostLoginRouter` do T019); cupom → 022; ADM/entregador e 030 → onda 7.
- Nada de commit sem pedido do dono.
