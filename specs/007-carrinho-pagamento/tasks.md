# Tasks: Carrinho Lateral, Carrinho Completo e Pagamento Simulado (007, onda 4)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/cart-payment-1.3.0.md](contracts/cart-payment-1.3.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03): bateria do contrato,
testes de unidade e de ViewModel, analisador e suítes existentes. Integração com Postgres, textos
maliciosos, acesso negado, widgets novos e ponta a ponta ficam para a onda 7 (marcados como
adiados).

**Pré-requisito**: onda 3 concluída (contrato 1.2.0). Primeira spec da onda 4: abre o contrato
**1.3.0**.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia da 007 em `packages/api_contract/openapi.yaml` ([contracts/cart-payment-1.3.0.md](contracts/cart-payment-1.3.0.md)): `CartLine`, `Cart`, `CartNotice`, `SavedCard`, `CardPayment`, `PaymentInfo`; `OrderStatus` + `awaiting_payment`, `not_paid`; `Order.payment`; `OrderRequest` com `items` opcional/obsoleto, `card` e `expectedTotal`; rotas `GET /me/cart`, `POST /me/cart/items`, `PATCH`/`DELETE /me/cart/items/{lineId}`, `GET /me/cards`; erros `cart_line_not_found`, `quantity_limit`, `cart_full`, `card_required`, `card_not_found`, `total_changed`; versão `1.3.0`; `docs/API.md` e `docs/API_CHANGELOG.md`
- [X] T002 [P] Variáveis `PAYMENT_APPROVAL_RATE`, `PAYMENT_SIMULATION`, `PAYMENT_DELAY_MS`, `PAYMENT_TIMEOUT_MS` em `server/.env.example` e `server/lib/src/config.dart` (faixas e padrões do data-model; fora da faixa o servidor não sobe e cita a variável), com caso em `server/test/unit/config_test.dart`

## Phase 2: Foundational

- [X] T003 Casos das regras 1–12 do contrato no grupo "carrinho 1.3.0" de `packages/api_contract/lib/src/contract_suite.dart` (falhando)
- [X] T004 `server/migrations/007_cart_payment.sql` (data-model: `carts`, `cart_lines` com `merge_key` e único, `payment_attempts`, `refunds`, `saved_cards`, `orders.status` + `awaiting_payment`/`not_paid`, `orders.payment_attempt_id`, `products.payment_scenario`)
- [X] T005 Seed e upgrade em `server/lib/src/seed/seed_base.dart`: cenários dos produtos (research R4), cartão Visa 4242 da `u_1`, tentativas `approved` dos pedidos antigos, `dataTables` com as tabelas novas, `upgradeIfOutdated` pela marca de `p_mocha_fusi`
- [X] T006 [P] Modelos `Cart`, `CartLine`, `CartNotice`, `SavedCard`, `PaymentInfo`, `Order.payment`, `OrderStatus.awaitingPayment`/`notPaid` em `packages/core/lib/src/models/models.dart` (desconhecido → `notPaid`), com casos em `packages/core/test/models_forward_compat_test.dart`
- [X] T007 [P] `PaymentScenario.decide(scenarios, random, approvalRate, mode)` puro em `server/lib/src/payments/payment_scenario.dart`, com teste em `server/test/unit/payment_scenario_test.dart` (ordem recusa > estorno > aprova; `random` ignora as marcas; 100 tentativas comuns com sorteio fixo entre 70% e 90%, SC-004)
- [X] T008 `PaymentGateway` + `SimulatedPaymentGateway` (espera injetada, limite, `refund`) em `server/lib/src/payments/payment_gateway.dart` (research R5)

**Checkpoint**: banco, seed, modelos e cenários prontos.

---

## Phase 3: User Story 2 - Carrinho lateral sempre à mão (Priority: P1) 🎯 MVP

**Goal**: o carrinho mora no servidor e o painel lateral abre de todas as telas de compra.

**Independent Test**: quickstart, cenários 1 a 5.

### Tests for User Story 2

- [X] T009 [P] [US2] Testes da `CartPanelViewModel` em `test/scenes/cart_panel_view_model_test.dart`: abre lendo o servidor, "+"/"−" chamam o servidor e trocam o store, "−" na última unidade remove, vazio, erro compacto com "Tentar novamente", "Ver carrinho completo" fecha e abre o pedido
- [X] T010 [P] [US2] Ajustar `test/scenes/home_view_model_test.dart`, `onda3_scenes_test.dart` e `inter_screens_scenes_test.dart`: "+" passa pelo `*Server` (fake) e o badge vem do `Cart.count`; aba Sacola continua no pedido e o ícone do topo abre o painel (D-C)

### Implementation for User Story 2

- [X] T011 [US2] Servidor: `server/lib/src/cart/cart_service.dart` (ler, somar pela `merge_key`, preço do banco, `isAvailable`, limite de 30 linhas e de 20 unidades) e `cart_routes.dart` (`GET /me/cart`, `POST /me/cart/items`, `PATCH`/`DELETE /me/cart/items/{lineId}`), registradas em `server/lib/server.dart`; bateria regras 1–4 verde
- [X] T012 [P] [US2] Simulador: as mesmas rotas e regras em `packages/core/lib/src/api/mock_api_client.dart` (+ `mock_database.dart`)
- [X] T013 [US2] `CartRepository` (`get`, `add`, `setQuantity`, `remove`) em `packages/core/lib/src/repositories/repositories.dart`; `CartStore` vira espelho (`replace(Cart)`, `clear()`, `count`, `lines`, `summary`) em `packages/core/lib/src/cart/cart_store.dart`; registro em `lib/app/app_dependencies.dart`; logout limpa o store — feito: o `CartRepository` tem `get`, `add`, `update` e `remove`; o `CartStore` espelha com `apply(Cart)`, `refresh`, `add`, `setQuantity`, `increment`, `decrement`, `remove` e `clear` (sem repositório, funciona em memória para os testes antigos)
- [X] T014 [P] [US2] Componente `CartPanel` (VM + Factory + Component) em `packages/design_system/lib/src/components/cart_panel/`: linhas com `CartItemTile`, stepper, subtotal, vazio, aviso de endereço, botão "Ver carrinho completo"; exportado e no Sample App
- [X] T015 [US2] `AppNavigator.showCartPanel(Widget)` (desliza da direita sobre véu, `showGeneralDialog`, sem animação com "reduzir movimento") em `lib/app/app_navigator.dart`
- [X] T016 [US2] Cena `lib/scenes/cart_panel/` (cinco papéis): lê o carrinho, muda quantidades, "Ver carrinho completo" → `order`
- [X] T017 [US2] "+" e "Adicionar" pelo servidor (atualizando o `CartStore`) em `home`, `catalog`, `search`, `favorites` e `product_detail` (`*_server.dart` e `*_view_model.dart`), com a mensagem curta de erro e `product_unavailable` (research R11) — feito pelo `CartStore` (que chama o `CartRepository`); a lista de Favoritos não tem "+" (o `ProductListTile` dela só tem o coração), então lá só entrou a sacola do topo
- [X] T018 [US2] Ícone de sacola com badge no topo da Home (`lib/scenes/home/home_view_model.dart`/`home_coordinator.dart`) abre o painel; a aba Sacola continua no pedido (D-C); ícone de sacola com badge no topo de Detalhes, Catálogo (fora da aba), Favoritos (fora da aba) e Busca, abrindo o painel

**Checkpoint**: US2 testável sozinha.

---

## Phase 4: User Story 1 - Pagar e receber a confirmação do banco (Priority: P1)

**Goal**: "Fazer pedido" espera o banco simulado e mostra a tela de resultado.

**Independent Test**: quickstart, cenários 7 a 9 e 12.

### Tests for User Story 1

- [X] T019 [P] [US1] Testes da `OrderViewModel` em `test/scenes/order_view_model_test.dart`: itens e resumo do `Cart`, troca de entrega relê o servidor, "Fazer pedido" com a mesma chave em repetição, `expectedTotal` enviado, `total_changed` mostra o aviso e o total novo, `pending` consulta até sair, resultado aprovado/recusado/estornado vai ao coordinator
- [X] T020 [P] [US1] Testes da `PaymentResultViewModel` em `test/scenes/payment_result_view_model_test.dart`: textos e botões de cada estado (aprovado: "Acompanhar pedido" + "Voltar ao cardápio"; recusado: "Tentar outra forma" + "Voltar ao cardápio"; estornado: "Voltar ao carrinho" + "Voltar ao cardápio")

### Implementation for User Story 1

- [X] T021 [US1] Checkout em 3 passos em `server/lib/src/orders/order_routes.dart` (research R2): sem `items` usa o carrinho; `expectedTotal` → `409 total_changed`; transação curta cria pedido `awaiting_payment` + tentativa `pending` + chave; gateway fora da transação com limite; transação curta aplica (aprovado: `placed`, carrinho vazio; recusado/estornado: `not_paid`, `refunds`); repetição devolve o estado atual; `orderJson` com `payment`; bateria regras 5–8, 10 e 12 verde
- [X] T022 [P] [US1] Simulador: o mesmo checkout (cenários, estorno, `total_changed`, idempotência) em `packages/core/lib/src/api/mock_api_client.dart`
- [X] T023 [US1] `OrderRepository.place` 1.3.0 (sem `items`, com `card` e `expectedTotal`) e `OrderRepository.get` em `packages/core/lib/src/repositories/repositories.dart`
- [X] T024 [US1] Cena `lib/scenes/order/`: itens e resumo do `CartStore`, quantidades pelo servidor, "Fazer pedido" com loading `coffee_steaming` "Processando pagamento…", consulta em `pending`, `total_changed` (research R11); tempo limite de 20 s só neste envio, repetindo com a mesma chave ao estourar (research R12, aprovado)
- [X] T025 [US1] Cena nova `lib/scenes/payment_result/` (cinco papéis) com o `PaymentResult` do DS em tela inteira e a saída contínua (003); "Acompanhar pedido" → `order_tracking` (o detalhamento da 016 entra na onda 5); "Voltar ao cardápio" → Home; "Tentar outra forma"/"Voltar ao carrinho" → pedido
- [X] T026 [US1] Textos novos em `lib/app/inter_screens/inter_screen_texts.dart` e erros em `error_catalog.dart` (`total_changed`, `card_required`, `card_not_found`, `cart_full`, `quantity_limit`, `cart_line_not_found`)

**Checkpoint**: US1 e US2 funcionando juntas.

---

## Phase 5: User Story 3 - Formas de pagamento diversas (Priority: P2)

**Goal**: Pix, crédito e débito (sem dinheiro); cartão salvo + CVV.

**Independent Test**: quickstart, cenários 6 e 10.

- [X] T027 [P] [US3] `GET /me/cards` em `server/lib/src/payments/card_routes.dart` e no simulador; `CardRepository.list` no `core`; bateria regra 9 e 11 verde — feito: `CardRoutes` ficou em `server/lib/src/cart/cart_routes.dart`, junto do carrinho
- [X] T028 [P] [US3] Componente `PaymentMethodTile` (VM + Factory + Component) em `packages/design_system/lib/src/components/payment_method_tile/` (ícone, título, detalhe "Visa •••• 4242", selecionado); exportado e no Sample App
- [X] T029 [US3] Tela do pedido: escolha entre Pix, Cartão de crédito e Cartão de débito; com cartão, lista dos salvos e pedido do CVV (só dígitos, 3–4, erro no campo antes de enviar); o CVV vive só na ViewModel e é limpo depois do envio
- [X] T030 [US3] Casos de forma de pagamento e CVV em `test/scenes/order_view_model_test.dart`

---

## Phase 6: User Story 4 - Cenários de demonstração previsíveis (Priority: P2)

**Independent Test**: seguir `docs/SIMULACOES.md`.

- [X] T031 [US4] `docs/SIMULACOES.md`: seção de pagamento (produtos de cada cenário, chance, tempo, limite, estorno, `PAYMENT_SIMULATION=random` e como trocar o `SimulatedPaymentGateway` por um real), SC-005

---

## Phase 7: Endereço obrigatório (FR-013, nota da 014)

- [X] T032 Painel e tela do pedido leem o endereço (`GET /me/address`); sem endereço: aviso, "Cadastrar endereço" → `address_form` (014-A) voltando à origem, "Fazer pedido" desativado; ao voltar, relê o carrinho — feito: o endereço vem do usuário da sessão (`GET /me`, campo `address`), porque não existe `GET /me/address` no contrato
- [X] T033 Casos sem endereço em `test/scenes/order_view_model_test.dart` e `cart_panel_view_model_test.dart`

---

## Phase 8: Polish & Cross-Cutting Concerns

- [X] T034 [P] `docs/DESIGN_SYSTEM.md` (`CartPanel`, `PaymentMethodTile`), `docs/ARQUITETURA.md` (cenas `cart_panel` e `payment_result`, checkout em 3 passos, `CartStore` espelho), `docs/INTER_TELAS.md` (tabela da 007)
- [X] T035 README: ícone de sacola abre o painel lateral (aba Sacola segue no pedido), carrinho guardado na conta, formas de pagamento, produtos de demonstração do pagamento, tabela do contrato 1.3.0 (rotas da 007), variáveis `PAYMENT_*`
- [X] T036 `flutter analyze` e as suítes (app, `core`, `design_system`, `api_contract` contra simulador e servidor, `server`) verdes
- [X] ~~T037~~ (adiada para a onda 7, testes robustos) Integração com Postgres: 100 reenvios da mesma chave (SC-002), estorno em 100% das aprovações seguidas de falha (SC-003), concorrência no carrinho → **feita** na onda 9 (009): `server/test/integration/idempotency_test.dart`
- [X] ~~T038~~ (adiada para a onda 7) Textos maliciosos de research R9 e acesso negado de research R10 → **feita** na onda 9 (009): portões `malicious_text_test.dart` e `access_denied_test.dart`
- [X] ~~T039~~ (adiada para a onda 5) Aviso de cancelamento e link de políticas (FR-014, 017) e "Acompanhar pedido" → detalhamento (016) → **feita** na onda 5 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

- Setup (T001–T002) → Foundational (T003–T008) → US2 (T009–T018) → US1 (T019–T026) → US3
  (T027–T030) → US4 (T031) → endereço (T032–T033) → Polish.
- US1 depende do carrinho no servidor (US2); US3 usa o checkout de US1.
- [P] dentro de cada fase: arquivos diferentes.
