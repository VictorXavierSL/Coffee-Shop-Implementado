# Tasks: Catálogo, Detalhes do Grão, Avaliações, Favoritos e Indicação do Dia (006, onda 3)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/catalog-1.2.0.md](contracts/catalog-1.2.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03): bateria do contrato,
testes de ViewModel e de unidade, analisador e suítes existentes. Integração com Postgres, fluxos
de ponta a ponta e widgets novos ficam para a onda 7 (marcados como adiados).

**Pré-requisito**: onda 2 concluída (contrato 1.1.0, barreira dos termos, `PostLoginRouter`).
Escopo da onda 3 (research R1): US1, US2 **só leitura**, US3 e US4. Avaliar → 019 (onda 5);
destaque e bloqueio → 026 (onda 7); busca e catálogo → 031 (logo depois).

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia 1.2.0 da 006 em `packages/api_contract/openapi.yaml` ([contracts/catalog-1.2.0.md](contracts/catalog-1.2.0.md)): `Product.bean`, `Product.profile`, `ProductSize.ml`, `Bean`, `SensoryProfile`, `Review`, `ReviewPage`, `Recommendation` e as rotas `GET /products/{id}/reviews`, `GET`/`PUT`/`DELETE /me/favorites`, `GET /me/recommendation`; versão `1.2.0`; `docs/API_CHANGELOG.md` e `docs/API.md`
- [X] T002 [P] `RECOMMENDATION_CHANCE` em `server/.env.example` e `server/lib/src/config.dart` (`data-model.md` → `settings.RECOMMENDATION_CHANCE`: 0 a 1, padrão 0.25, fora da faixa o servidor não sobe e cita a variável), com teste em `server/test/unit/config_test.dart`

## Phase 2: Foundational

- [X] T003 Casos das regras 1–6 de [contracts/catalog-1.2.0.md](contracts/catalog-1.2.0.md) no grupo "catálogo 1.2.0" de `packages/api_contract/lib/src/contract_suite.dart` (falhando)
- [X] T004 `server/migrations/005_catalog.sql` (`data-model.md` → `beans.id`, `beans.name`, `beans.origin`, `beans.roast`, `beans.illustration`; `products.bean_id`, `products.bitterness`, `products.sweetness`, `products.acidity`, `products.body`, remoção de `products.rating` e `products.review_count`; `product_sizes.ml`; `favorites.user_id`, `favorites.product_id`, `favorites.created_at` e a PK dupla; `product_reviews.id`, `product_reviews.product_id`, `product_reviews.user_id`, `product_reviews.rating`, `product_reviews.comment`, `product_reviews.created_at`, `product_reviews.updated_at`, o único `(product_id, user_id)` e os índices)
- [X] T005 Seed em `server/lib/src/seed/seed_base.dart` (`data-model.md`, "Seed"): 5 grãos, grão e índices de cada café (Americano doçura 0, Iced Latte acidez nula), ml P/M/G, 5 clientes de demonstração que não entram (research R3), pedidos `ord_0901`–`ord_0906` e as avaliações; `dataTables` com `product_reviews`, `favorites` e `beans`; `upgradeIfOutdated` restaura quando há contas e nenhum grão (research R13)
- [X] T006 [P] Espelhar o seed em `packages/core/lib/src/api/mock_database.dart` (grãos, índices, ml, avaliações, pedidos dos clientes de demonstração)
- [X] T007 [P] Modelos `Bean`, `SensoryProfile`, `Review`, `ReviewPage`, `Recommendation`, `ProductSize.ml`, `Product.bean` e `Product.profile` (ausentes = `null`) em `packages/core/lib/src/models/models.dart`, com teste em `packages/core/test/models_forward_compat_test.dart` (`data-model.md`, "No app")
- [X] T008 Product 1.2.0 no servidor, em `server/lib/src/catalog/catalog_routes.dart`: grão, perfil, ml e `rating`/`reviewCount` calculados numa subconsulta única (`data-model.md`, "Média e total"); a mesma coisa no `packages/core/lib/src/api/mock_api_client.dart`

**Checkpoint**: banco, seed e Product 1.2.0 prontos; a bateria das regras 1 e 2 passa.

---

## Phase 3: User Story 1 - Detalhes do café com índices de grão (Priority: P1) 🎯 MVP

**Goal**: os detalhes mostram o grão com o saco, os 4 índices em grãos (com meio grão) e o ml do
tamanho escolhido.

**Independent Test**: quickstart, cenários 1 a 4.

### Tests for User Story 1

- [X] ~~T009~~ (adiada para a onda 7, testes robustos) [P] [US1] Testes de widget do DS em `packages/design_system/test/bean_scale_test.dart` e `bean_card_test.dart`: 0 → 5 grãos claros, 3,5 → 3 escuros e 1 pela metade, chave de arte desconhecida → arte padrão → **feita** na onda 9 (009): `packages/design_system/test/components/bean_scale_test.dart` e `bean_card_test.dart`
- [X] T010 [P] [US1] Testes da `ProductDetailViewModel` em `test/scenes/product_detail_view_model_test.dart`: grão e índices formatados ("3,5"), índice `null` oculto, troca de tamanho muda ml e preço sem chamada ao servidor (SC-002), rótulos P/M/G

### Implementation for User Story 1

- [X] T011 [P] [US1] Ilustrações em `packages/design_system/lib/src/illustrations/`: `BeanGlyph` (cheio, meio, vazio) e `BeanBagArt` + `BeanBagRegistry` (`bag_classic`, `bag_light`, `bag_dark`, padrão), research R9
- [X] T012 [US1] Componentes `BeanScale` e `BeanCard` (ViewModel + Factory + Component) em `packages/design_system/lib/src/components/`, exportados e no Sample App
- [X] T013 [P] [US1] `SelectableChip.size` com a legenda do volume ("250 ml") em `packages/design_system/lib/src/components/selectable_chip/`
- [X] T014 [US1] `lib/scenes/product_detail/`: cartão do grão, os 4 índices (ocultando os ausentes), chips de tamanho com ml; café sem grão oculta o cartão

**Checkpoint**: US1 testável sozinha (cenários 1 a 4).

---

## Phase 4: User Story 2 - Avaliações só de leitura (Priority: P2)

**Goal**: o fim dos detalhes mostra média, total e as avaliações mais recentes, com "Ver mais";
sem "Avaliar" (D-B).

**Independent Test**: quickstart, cenários 5 a 7.

### Tests for User Story 2

- [X] ~~T015~~ (adiada para a onda 7, testes robustos) [P] [US2] Integração em `server/test/integration/reviews_test.dart`: média e total batem com a lista, paginação sem repetir, Iced Latte sem avaliações, `limit`/`offset` inválidos → `400`, inexistente → `404`, nome exibido "Carla M." e nenhum id de autor na resposta → **feita** na onda 9 (009): `server/test/integration/reviews_test.dart`
- [X] ~~T016~~ (adiada para a onda 7, testes robustos) [P] [US2] Testes de widget de `RatingSummary` e `ReviewTile` em `packages/design_system/test/`: `<script>alert(1)</script>` e quebras de linha aparecem literalmente; "Ainda sem avaliações" → **feita** na onda 9 (009): `packages/design_system/test/components/rating_review_test.dart`
- [X] T017 [P] [US2] Testes da `ProductDetailViewModel`: avaliações carregam à parte com loading compacto; falha só nelas mantém o resto e mostra "Tentar novamente"; "Ver mais" pede a próxima página e some quando `nextOffset` é `null`

### Implementation for User Story 2

- [X] T018 [US2] `GET /products/{id}/reviews` em `server/lib/src/catalog/catalog_routes.dart` (research R8, `Validator.pathId`, `limit` 1–20 e `offset` 0–10000; `data-model.md` → `product_reviews.comment` volta como texto ou `null`), e no `mock_api_client.dart`
- [X] T019 [US2] `ReviewRepository.page(productId, offset)` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T020 [P] [US2] Componentes `RatingSummary` e `ReviewTile` no DS, exportados e no Sample App
- [X] T021 [US2] Seção de avaliações em `lib/scenes/product_detail/` com o loading e o erro compactos da 004 na seção

**Checkpoint**: US2 testável sozinha.

---

## Phase 5: User Story 3 - Favoritos na conta (Priority: P2)

**Goal**: favoritos gravados no servidor, otimistas no app, numa caixa de favoritos própria.

**Independent Test**: quickstart, cenários 8 e 9.

### Tests for User Story 3

- [X] ~~T022~~ (adiada para a onda 7, testes robustos) [P] [US3] Integração em `server/test/integration/favorites_test.dart`: `PUT` duas vezes → um item; `DELETE` duas vezes → `204`; sobrevive a outro login; a conta B não vê a A; inexistente no `PUT` → `404`; `productId` malicioso → `400` → **feita** na onda 9 (009): `server/test/integration/favorites_test.dart`
- [X] T023 [P] [US3] Testes do `FavoritesStore` em `packages/core/test/favorites_store_test.dart`: carrega do servidor, atualização otimista, volta o coração na falha, limpa no logout
- [X] T024 [P] [US3] Testes da `FavoritesViewModel` em `test/scenes/favorites_view_model_test.dart`: lista, desfavoritar some da lista, estado vazio com "Ver cardápio"
- [X] ~~T025~~ (adiada para a onda 7, testes robustos) [P] [US3] Teste de fluxo `test/flows/favoritos_entre_sessoes_test.dart`: favoritar 2 → sair → entrar → a caixa mostra os 2 (SC-003) → **feita** na onda 9 (009): `test/e2e/catalogo_e2e_test.dart` (favoritos entre sessões)

### Implementation for User Story 3

- [X] T026 [US3] `server/lib/src/catalog/favorites_routes.dart`: `GET /me/favorites`, `PUT` e `DELETE /me/favorites/{productId}` idempotentes, conta só da sessão (`data-model.md` → `favorites.user_id`, `favorites.product_id`, `favorites.created_at`), registradas em `server/lib/server.dart`; as mesmas no simulador
- [X] T027 [US3] `FavoritesRepository` em `packages/core/lib/src/repositories/repositories.dart` e `FavoritesStore` em `packages/core/lib/src/favorites/favorites_store.dart` (servidor, otimista, mensagem "Não foi possível salvar o favorito.", limpo no logout)
- [X] T028 [P] [US3] Componente `ProductListTile` (`make`, `unavailable`) no DS, com ações opcionais à direita (coração para Favoritos; "+" para a busca e o catálogo da 031; indisponível sem "+"), foto ou `CoffeeArt`, nome, subtítulo, nota e "a partir de R$ X,XX"; exportado e no Sample App
- [X] T029 [US3] Cena nova `lib/scenes/favorites/` (5 papéis), com loading de tela inteira "Buscando seus favoritos…" e catálogo de erros da 004; a aba "Favoritos" da Home e o coração dos detalhes usam o store novo

**Checkpoint**: US3 testável sozinha.

---

## Phase 6: User Story 4 - Popup da indicação do dia (Priority: P3)

**Goal**: ao abrir o app, com 25% de chance, o popup sugere um café pelos pedidos ou o mais
consumido.

**Independent Test**: quickstart, cenários 10 a 12.

### Tests for User Story 4

- [X] T030 [P] [US4] Testes de unidade de `Recommender.pick` em `server/test/unit/recommender_test.dart`: sem pedidos → mais consumido; mesma categoria antes do mesmo grão; ainda não pedido primeiro; todos pedidos → relacionado mais consumido; nenhum disponível → nada; determinística
- [X] ~~T031~~ (adiada para a onda 7, testes robustos) [P] [US4] Integração em `server/test/integration/recommendation_test.dart`: Ana → Caffe Panna (`category`, base Americano); Davi → Caffe Mocha (`most_ordered`); `chance` igual à configurada; indisponível nunca indicado → **feita** na onda 9 (009): `server/test/integration/recommendation_test.dart`
- [X] T032 [P] [US4] Testes da `HomeViewModel` com `Random` injetado em `test/scenes/home_view_model_test.dart`: abaixo da chance mostra, acima não; uma vez por abertura; nunca com a Home em erro, com falha ou `204` da indicação

### Implementation for User Story 4

- [X] T033 [US4] `server/lib/src/catalog/recommender.dart` (`Recommender.pick`, função pura) e `server/lib/src/catalog/recommendation_routes.dart` (`GET /me/recommendation`, `204` sem candidato), registradas; a mesma regra no simulador
- [X] T034 [US4] `RecommendationRepository` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T035 [P] [US4] Componente `RecommendationDialog` no DS ("INDICAÇÃO DO DIA", café, motivo, "Ver café", "Agora não"), exportado e no Sample App
- [X] T036 [US4] Home: pede a indicação depois de carregar sem erro, sorteia com o `Random` do `AppDependencies` e o marcador "já sorteado nesta abertura"; o `HomeCoordinator` abre o popup e "Ver café" leva aos detalhes

**Checkpoint**: US4 testável sozinha.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [X] ~~T037~~ (adiada para a onda 7, testes robustos) [P] Textos maliciosos das rotas novas (research R11) em `server/test/integration/malicious_text_test.dart` e acesso negado (research R12): sem token → `401`, termos pendentes → `403` → **feita** na onda 9 (009): portões `malicious_text_test.dart` e `access_denied_test.dart`
- [X] T038 [P] `docs/ASSETS.md` (ilustrações e chaves), `docs/SIMULACOES.md` (clientes de demonstração, regra da indicação, `RECOMMENDATION_CHANCE`), `docs/DESIGN_SYSTEM.md` (6 componentes), `docs/ARQUITETURA.md` (cena `favorites`, fluxo do popup), `docs/INTER_TELAS.md` (loadings e erros novos)
- [X] T039 [P] README: detalhes do grão, favoritos na conta, popup de 25%, contrato 1.2.0, `RECOMMENDATION_CHANCE`, notas calculadas (substitui "4,8 com 230")
- [X] T040 Rodar o analisador e as suítes (app, core, design_system, api_contract, server); reiniciar o servidor. A conferência do quickstart na tela fica com o dono
- [X] T041 Registrar na linha do tempo e marcar as tarefas `[X]`

---

## Dependencies & Execution Order

- Setup → Foundational → US1 → US2, US3, US4 (independentes entre si) → Polish.
- A 031 depende de T001–T008 (Product 1.2.0 e notas calculadas) e de T028 (`ProductListTile`).

### Parallel Opportunities

- T002 com T001; T006 e T007 depois de T004/T005.
- Os testes de cada história entre si; T011 e T013; T020, T028 e T035 (componentes em pastas
  diferentes).

## Notes

- Total: **41 tarefas** (Setup 2 · Foundational 6 · US1 6 · US2 7 · US3 8 · US4 7 · Polish 5).
