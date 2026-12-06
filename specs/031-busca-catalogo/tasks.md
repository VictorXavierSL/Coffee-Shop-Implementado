# Tasks: Busca de Produtos e Catálogo Filtrado por Tipo (031, onda 3)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/search-1.2.0.md](contracts/search-1.2.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03): bateria do contrato,
testes de ViewModel e de unidade, analisador e suítes existentes. Integração, widgets de animação e
fluxos ficam para a onda 7.

**Pré-requisito**: [006](../006-catalogo-detalhes-produto/tasks.md) T001–T008 (Product 1.2.0,
notas calculadas, grãos no seed) e T028 (`ProductListTile`). A cena `favorites` (006 T029) entra
na barra de 5 abas.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Segunda fatia da 1.2.0 em `packages/api_contract/openapi.yaml` ([contracts/search-1.2.0.md](contracts/search-1.2.0.md)): `ProductPage`, `GET /catalog/products`, `GET /catalog/popular`; `docs/API_CHANGELOG.md` e `docs/API.md`

## Phase 2: Foundational

- [X] T002 Casos das regras 1–8 de [contracts/search-1.2.0.md](contracts/search-1.2.0.md) no grupo "busca 1.2.0" de `packages/api_contract/lib/src/contract_suite.dart` (falhando)
- [X] T003 [P] `SearchText.normalize` em `packages/core/lib/src/search/search_text.dart` e em `server/lib/src/catalog/search_text.dart` (`data-model.md`, "Normalização"), com a mesma tabela de casos (`Café`, `ÁÇÉ`, espaços repetidos, controle) em `packages/core/test/search_text_test.dart` e `server/test/unit/search_text_test.dart`
- [X] T004 `server/migrations/006_search.sql` (`data-model.md` → `products.search_name`, `products.search_text`, índice `(category_id, position, id)`); o seed (`server/lib/src/seed/seed_base.dart`) preenche as duas colunas; teste de que nenhum produto fica com `search_name` vazio
- [X] T005 [P] Modelo `ProductPage` em `packages/core/lib/src/models/models.dart` (`data-model.md` → `ProductPage.items`, `ProductPage.total`, `ProductPage.nextOffset`), com teste em `packages/core/test/models_forward_compat_test.dart`

**Checkpoint**: normalização e colunas prontas.

---

## Phase 3: User Story 1 - Abrir a busca com a barra subindo (Priority: P1) 🎯 MVP

**Goal**: tocar na barra da Home abre a tela de busca com a barra subindo em 380 ms; voltar
desce; "reduzir movimento" troca direto.

**Independent Test**: quickstart, cenários 1 a 3.

### Tests for User Story 1

- [X] ~~T006~~ (adiada para a onda 7, testes robustos) [P] [US1] Teste de widget da transição em `test/app/search_bar_rise_route_test.dart`: dura 380 ms (até 450, SC-001), o campo recebe o foco no fim, ao contrário no voltar, 0 ms com `disableAnimations` → **feita** na onda 9 (009): `test/app/search_bar_rise_route_test.dart`
- [X] T007 [P] [US1] Teste da linha do tempo `search_bar_rise` (marcos `lift` 0, `arrive` 380, `keyboard` 380) em `packages/design_system/test/animation_timeline_test.dart`

### Implementation for User Story 1

- [X] T008 [US1] `StateAnimationId.searchBarRise` com a `AnimationTimeline` em `packages/design_system/lib/src/animations/` (research R7) e a linha em `docs/ASSETS.md`, marcada como exceção à 013 (FR-002)
- [X] T009 [P] [US1] Componente `SearchBar` (`homeTrigger`, `active`; voltar, "×", limite de 50 caracteres) em `packages/design_system/lib/src/components/search_bar/`, exportado e no Sample App, com teste de widget
- [X] T010 [US1] `lib/app/transitions/search_bar_rise_route.dart` (`PageRouteBuilder` com a posição da barra medida na Home)
- [X] T011 [US1] Home: a barra vira `SearchBar.homeTrigger` que abre a busca pelo `HomeCoordinator`; a grade deixa de filtrar por texto (FR-015) em `lib/scenes/home/`; testes da `HomeViewModel` ajustados

**Checkpoint**: a barra abre e fecha a busca (a lista vem na US2).

---

## Phase 4: User Story 2 - Listagem de produtos (Priority: P1)

**Goal**: a busca lista os cafés do servidor na ordem certa, em páginas de 20, com histórico e
mais pedidos quando vazia.

**Independent Test**: quickstart, cenários 4 a 11 e 15.

### Tests for User Story 2

- [X] ~~T012~~ (adiada para a onda 7, testes robustos) [P] [US2] Integração em `server/test/integration/search_test.dart`: resultados da tabela do `data-model.md` ("Seed"), `Café` igual a `cafe`, paginação de `leite`, mais pedidos com Caffe Mocha primeiro, `q` de 1 e 51 caracteres → `400` → **feita** na onda 9 (009): `server/test/integration/search_test.dart`
- [X] T013 [P] [US2] Testes da `SearchViewModel` em `test/scenes/search_view_model_test.dart` com relógio falso: debounce de 300 ms, menos de 2 caracteres não busca, só espaços mostra o histórico, resposta antiga descartada, próxima página só com `nextOffset`, vazio → "Nenhum café encontrado" com "Ver catálogo", erro de rede → catálogo da 004 e repetição na volta
- [X] T014 [P] [US2] Testes do histórico em `packages/core/test/search_history_test.dart` (`data-model.md` → `SearchHistoryStore.add`: sem repetir pela forma normalizada, mais nova primeiro, no máximo 5; `clear`) e teste de widget de `SearchHistoryList` com `<script>` literal

### Implementation for User Story 2

- [X] T015 [US2] `server/lib/src/catalog/search_routes.dart`: `GET /catalog/products` (validação de research R4, consulta parametrizada com `escapeLike`, ordem de research R3, `total` e `nextOffset`) e `GET /catalog/popular` (research R5), registradas em `server/lib/server.dart`
- [X] T016 [P] [US2] As mesmas rotas no simulador `packages/core/lib/src/api/mock_api_client.dart`, passando a bateria
- [X] T017 [US2] `CatalogRepository.page({q, categoryId, offset})` e `CatalogRepository.popular()` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T018 [US2] `SearchHistoryStore` + `MemorySearchHistory` em `packages/core/lib/src/search/search_history_store.dart`; `SecureSearchHistory` em `lib/app/secure_search_history.dart` (chave `coffee.search_history`); escolha por plataforma e limpeza no logout em `lib/app/app_dependencies.dart` (research R6)
- [X] T019 [P] [US2] Componente `SearchHistoryList` (lista e "Limpar") no DS, exportado e no Sample App
- [X] T020 [US2] Cena nova `lib/scenes/search/` (5 papéis): campo ativo, histórico ou mais pedidos, lista com `ProductListTile` (indisponível sem "+"), loading compacto no topo e no fim, vazio com "Ver catálogo", "+" põe no carrinho, toque abre os detalhes

**Checkpoint**: busca completa (US1 + US2).

---

## Phase 5: User Story 3 - Catálogo filtrado por tipo (Priority: P2)

**Goal**: tela de catálogo com "Todos" e uma categoria por chip, total e os quatro caminhos.

**Independent Test**: quickstart, cenários 12 a 14.

### Tests for User Story 3

- [X] T021 [P] [US3] Testes da `CatalogViewModel` em `test/scenes/catalog_view_model_test.dart`: carrega "Todos" com "7 cafés", filtra Latte com "3 cafés", "Todos" desfaz, categoria vazia → "Nenhum café deste tipo no momento" com "Ver todos", abre já filtrado pela categoria recebida, categoria que sumiu volta a "Todos"
- [X] T022 [P] [US3] Testes da `HomeViewModel`: filtro e "Ver todos" abrem o catálogo (com a categoria escolhida), a mensagem "Filtros avançados chegam na próxima versão" não existe mais, aba "Catálogo" na barra de 5

### Implementation for User Story 3

- [X] T023 [US3] Cena nova `lib/scenes/catalog/` (5 papéis): chips de categoria do servidor, total, lista paginada com `ProductListTile`, loading compacto, catálogo de erros da 004
- [X] T024 [US3] `BottomNavBar.coffeeShop` com 5 abas (Início, Catálogo, Favoritos, Sacola, Notificações) em `packages/design_system/lib/src/components/`, e a Home ligando filtro, "Ver todos" e a aba ao catálogo; "Ver catálogo" da busca também

**Checkpoint**: os quatro caminhos abrem o catálogo.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] ~~T025~~ (adiada para a onda 7, testes robustos) [P] Textos maliciosos (research R11) em `server/test/integration/malicious_text_test.dart` e acesso negado (research R12) → **feita** na onda 9 (009): portões `malicious_text_test.dart` e `access_denied_test.dart`
- [X] T026 [P] `docs/DESIGN_SYSTEM.md` (`SearchBar`, `SearchHistoryList`, barra de 5 abas), `docs/ARQUITETURA.md` (cenas `search` e `catalog`, histórico), `docs/INTER_TELAS.md` (loadings da busca e do catálogo), `docs/SIMULACOES.md` (mais pedidos)
- [X] T027 [P] README: busca, catálogo, aba "Catálogo", histórico no aparelho (D-A), constitution 2.1.1
- [X] T028 Rodar o analisador e as suítes; a conferência do quickstart na tela fica com o dono
- [X] T029 Registrar na linha do tempo (onda 3) e marcar as tarefas `[X]`

---

## Dependencies & Execution Order

- 006 (T001–T008, T028) → Setup → Foundational → US1 → US2 → US3 → Polish.
- US2 usa a tela da US1; US3 é independente da busca, mas o botão "Ver catálogo" da US2 só
  funciona depois dela.

### Parallel Opportunities

- T003 e T005; T006 e T007; T012, T013 e T014; T016 e T019 ao lado de T015.

## Notes

- Total: **29 tarefas** (Setup 1 · Foundational 4 · US1 6 · US2 9 · US3 4 · Polish 5).
- Onda 3 inteira: 006 (41) + 031 (29) = **70 tarefas**.
