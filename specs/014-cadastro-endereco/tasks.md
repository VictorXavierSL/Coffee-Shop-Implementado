# Tasks: Cadastro de Endereço — parte A (014-A, onda 2)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/address-1.1.0.md](contracts/address-1.1.0.md),
[quickstart.md](quickstart.md)

**Tests**: incluídos (princípio IX, portão de texto 1.5.0, regra 6).

**Pré-requisito**: fases 1–2 da [005](../005-autenticacao-contas/tasks.md) e o `TermsStep` da
[021-A](../021-termos-privacidade/tasks.md) (T022). Só a **parte A**: US1 (primeiro login). US2
(carrinho) → com a 007; pino → 014-B; perfil → 014-C.

**Parada obrigatória**: só depois do `/speckit-analyze` e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Acrescentar à fatia 1.1.0 em `packages/api_contract/openapi.yaml` os modelos, rotas e códigos de [contracts/address-1.1.0.md](contracts/address-1.1.0.md); `docs/API_CHANGELOG.md`
- [X] T002 [P] Pacote `http` em `server/pubspec.yaml` (`dart pub get`) e `CEP_PROVIDER` em `server/.env.example` e `server/lib/src/config.dart`

## Phase 2: Foundational

- [X] T003 Casos das regras 1–5 de [contracts/address-1.1.0.md](contracts/address-1.1.0.md) na bateria `packages/api_contract/lib/src/contract_suite.dart` (falhando)
- [X] T004 `server/migrations/004_address.sql` com `addresses` e `cep_lookups` (`data-model.md` → `addresses.cep`, `addresses.street`, `addresses.district`, `addresses.block`, `addresses.lot`, `addresses.complement`, `addresses.reference`, `addresses.city`, `addresses.state`, `addresses.point_status`, `addresses.cep_source`, `addresses.user_id`, `addresses.latitude`, `addresses.longitude`, `addresses.updated_at`; `cep_lookups.cep`, `cep_lookups.found`, `cep_lookups.street`, `cep_lookups.district`, `cep_lookups.city`, `cep_lookups.state`, `cep_lookups.fetched_at`, `cep_lookups.expires_at`)
- [X] T005 [P] Validação dos campos da research R5 em `server/lib/src/validation/validator.dart` (`data-model.md` → `addresses.*`), com os textos maliciosos em `server/test/unit/validator_test.dart`
- [X] T006 [P] `server/lib/src/address/cep_provider.dart`: `CepProvider`, `ViaCepProvider` (URL montada só com os 8 dígitos, tempo limite de 5 s, `{"erro": true}` → não encontrado) e `SimulatedCepProvider` (base de demonstração + faixa de Palmas, com modo "fora" para testes); teste com servidor HTTP falso em `server/test/unit/cep_provider_test.dart`
- [X] T007 [P] Modelos `DeliveryAddress`, `CepResult`, `User.hasAddress` (ausente = `true`) e `User.deliveryAddress` (ausente = `null`) em `packages/core/lib/src/models/`, com teste em `packages/core/test/models_forward_compat_test.dart`
- [X] T008 Seed em `server/lib/src/seed/seed_base.dart`: endereços da Ana (Plano Diretor Norte), Bia (Taquaralto) e Caio (Plano Diretor Sul) e a conta **Davi Sem Endereço** com aceite dos termos (`data-model.md`, "Seed"); conferir os CEPs no ViaCEP e colocá-los na base do `SimulatedCepProvider`; espelhar no `packages/core/lib/src/api/mock_database.dart`

**Checkpoint**: tabelas, provedores e seed prontos.

---

## Phase 3: User Story 1 - Cadastrar o endereço no primeiro login (Priority: P1) 🎯 MVP

**Goal**: conta sem endereço cadastra um endereço válido de Palmas antes da Home, sem pular.

**Independent Test**: quickstart, cenários 1 a 7.

### Tests for User Story 1

- [X] T009 [P] [US1] Integração em `server/test/integration/address_test.dart`: CEP de Palmas, de outra cidade e inexistente; ViaCEP fora → plano B sem `503`; cache na segunda consulta; `PUT` ignora `city`/`state` do app
- [X] T010 [P] [US1] Testes da `AddressFormViewModel` (preenche pelo CEP, mensagens da FR-011 no campo certo, plano B pede rua e setor, sem "voltar", "Sair da conta") em `test/scenes/address_form_view_model_test.dart`
- [X] T011 [P] [US1] Teste de fluxo `test/flows/primeiro_login_endereco_test.dart`: Davi entra → (aceite) → endereço → Home; Ana (com endereço) vai direto à Home

### Implementation for User Story 1

- [X] T012 [US1] `server/lib/src/address/address_routes.dart`: `GET /cep/{cep}` (cache de `cep_lookups`, limite de 30 por minuto por conta) e `PUT /me/address` (valida tudo de novo, salva um por conta, atualiza `users.address_title`/`address_line` derivados — `data-model.md` → `addresses.user_id`, `addresses.updated_at`, `addresses.cep_source`; cache em `data-model.md` → `cep_lookups.expires_at`), registradas em `server/lib/server.dart`; `GET /me` com `hasAddress` e `deliveryAddress` (o `address` da 1.0.0 fica igual)
- [X] T013 [P] [US1] Mesmas rotas no simulador `packages/core/lib/src/api/mock_api_client.dart`, com o provedor simulado
- [X] T014 [US1] `AddressRepository` (`lookupCep`, `save`) em `packages/core/lib/src/repositories/repositories.dart`
- [X] T015 [US1] Cena nova `lib/scenes/address_form/` (5 papéis), modo obrigatório: CEP com máscara, rua e setor preenchidos e editáveis, quadra, lote, complemento, referência, "Palmas - TO" fixo, loading compacto na consulta do CEP, mensagens da FR-011, "Sair da conta" (logout da 005)
- [X] T016 [US1] `AddressStep` no `lib/app/post_login_router.dart`, depois do `TermsStep` da 021-A, com teste em `test/app/post_login_router_test.dart` (teste do `PostLoginRouter` feito em `test/scenes/onda2_scenes_test.dart`)
- [X] T017 [US1] Linhas novas do catálogo da 004 (`invalid_cep`, `cep_not_found`, `outside_service_area`) em `lib/app/inter_screens/error_catalog.dart`, `docs/INTER_TELAS.md` e na FR-005 da 004, se faltar alguma

**Checkpoint**: SC-001 (100% das contas novas cadastram o endereço antes da Home) e SC-005.

---

## Phase 4: Polish & Cross-Cutting Concerns

- [X] T018 [P] `docs/SIMULACOES.md`: ViaCEP (política de uso, cache), faixa de CEPs de Palmas, plano B e como trocar de serviço (ex.: BrasilAPI) — FR-015
- [X] T019 [P] README: ViaCEP e plano B, `CEP_PROVIDER`, conta Davi Sem Endereço; `docs/API.md` com as rotas
- [ ] T020 Rodar todos os testes e o quickstart na tela com o dono
- [X] T021 Registrar na linha do tempo e marcar as tarefas `[X]`

---

## Dependencies & Execution Order

- Depende da 005 (fases 1–2, logout) e da 021-A (`TermsStep`).
- Setup → Foundational → US1 → Polish.

### Parallel Opportunities

- T005, T006 e T007; T009, T010 e T011; T013 em paralelo ao T012.

## Notes

- Total: **21 tarefas** (Setup 2 · Foundational 6 · US1 9 · Polish 4).
- Onda 2 inteira: 005 (74) + 021-A (32) + 014-A (21) = **127 tarefas**.

---

# Tasks: Parte B — Confirmação do ponto no mapa (014-B, onda 5)

**Pré-requisito**: 008 (fases 1–3: contrato 1.4.0 aberto, `MapProvider`, `PalmasArea`, `SimpleMap`).
**Antes do implement**: A-1 e A-2 da 008 respondidos.

## Phase B1: Contrato e servidor

- [X] T022 Fatia 014-B em `packages/api_contract/openapi.yaml` ([contrato](contracts/address-1.4.0.md)): `AddressRequest.point`, `DeliveryAddress.point`, `AddressLocation`, `RoutePreview`, `POST /me/address/locate`, `POST /me/address/preview`, erro `422 no_route`; `docs/API.md` e `API_CHANGELOG.md`
- [X] T023 Regras da bateria "endereço 1.4.0" em `contract_suite.dart` (falhando)
- [X] T024 `locate`, `preview` e o `PUT` com ponto em `server/lib/src/address/address_routes.dart` (research R-B1 a R-B3; centro do setor; limite por IP); bateria verde contra o servidor (`MAP_PROVIDER=simulated`)
- [X] T025 [P] Simulador: as mesmas rotas no `MockApiClient`; bateria verde contra o simulador

## Phase B2: App (US2 da 008 / FR-007 da 014)

- [X] T026 [P] `core`: `AddressLocation`, `RoutePreview`, `DeliveryAddress.point`; `AddressRepository.locate`, `preview`, `save(point)`
- [X] T027 Passo do mapa na cena `lib/scenes/address_form/`: pino arrastável no mapa real, `preview` ao soltar (respostas tardias descartadas), `MapSummary` com distância e taxa, "Confirmar endereço"; mapa fora → `SimpleMap`, aviso e salvar pendente; CEP no plano B → pino obrigatório quando o mapa responde
- [X] T028 Tela do pedido: endereço com ponto pendente mostra "Confirme o ponto no mapa", que abre o passo do mapa e volta ao pedido
- [X] T029 Casos em `test/scenes/address_form_view_model_test.dart` (achado, não achado, fora de Palmas, sem trajeto, mapa fora) e no `order_view_model_test.dart` (ponto pendente)

## Phase B3: Polish

- [X] T030 [P] `docs/SIMULACOES.md` (ponto do endereço, centro do setor, plano B), `docs/INTER_TELAS.md`, `docs/API.md`; README (passo do mapa no cadastro)
- [X] T031 `flutter analyze` e as suítes verdes
- [X] ~~T032~~ (adiada para a onda 7) Textos maliciosos e acesso negado das rotas novas → **feita** na onda 9 (009): portões `malicious_text_test.dart` e `access_denied_test.dart`

Total da parte B: **10 tarefas**.

---

# Tasks: Parte C — Endereço pelo perfil (014-C, onda 6)

**Input**: [plan.md](plan.md) (parte C). **Pré-requisito**: 010 (edição de perfil). Sem contrato novo.

- [X] T033 [US3] `address_form` no modo edição: preenche com o endereço atual e o pino salvo; origem "perfil" no coordinator (volta à edição do perfil); desistir não muda nada
- [X] T034 Regra na bateria "endereço": pedido antigo mantém o endereço depois do `PUT /me/address`
- [X] T035 Teste da ViewModel no modo edição; README ("Endereço" também pelo perfil); suítes verdes

Total da parte C: **3 tarefas**.
