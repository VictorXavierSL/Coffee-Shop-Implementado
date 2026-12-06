# Tasks: Tela de Detalhamento do Pedido (016, onda 5)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/order-detail-1.4.0.md](contracts/order-detail-1.4.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Concorrência com
Postgres, textos maliciosos, acesso negado e ponta a ponta: onda 7.

**Pré-requisito**: 008 (contrato 1.4.0 aberto). **Antes do implement**: resposta do dono para A-1.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia 016 em `packages/api_contract/openapi.yaml` ([contrato](contracts/order-detail-1.4.0.md)): estados novos, `OrderItem.sizeMl/imageUrl/customizationSummary`, `DeliveryProgress`, `Cancellation`, `Order.delivery/cancellation`, `POST /orders/{id}/received`, `/door-seen`, demonstração `courier`, `review`, `deliveries/sweep`, erro `409 invalid_order_state`; `docs/API.md`, `API_CHANGELOG.md`
- [X] T002 [P] `DELIVERY_CONFIRM_TIMEOUT_MIN` e `DELIVERY_SWEEP_SECONDS` em `server/.env.example` e `config.dart`, com caso no `config_test.dart`

## Phase 2: Foundational

- [X] T003 Regras 1–11 no grupo "detalhamento 1.4.0" de `contract_suite.dart` (falhando); ajustar as regras antigas que esperavam `on_the_way → delivered` pelo `advance`
- [X] T004 `server/migrations/012_order_detail.sql` (data-model) e seed/upgrade (pedidos antigos `delivered` → `completed`; `size_ml` dos itens antigos pelo tamanho)
- [X] T005 [P] `server/lib/src/orders/order_status.dart`: cadeias de entrega e retirada (research R2), com o teste de unidade existente ajustado
- [X] T006 [P] `DeliveryClosing.next` puro em `server/lib/src/orders/delivery_closing.dart`, com `server/test/unit/delivery_closing_test.dart` (6 caminhos da US5, os 3 prazos, concorrência lógica "conclui uma vez", divergência nunca visível ao cliente)
- [X] T007 [P] `RefundPolicy.compute` puro em `server/lib/src/orders/refund_policy.dart` (tabela da 017 FR-006; taxa do pedido), com `refund_policy_test.dart`
- [X] T008 [P] Modelos no `core`: `OrderStatus` novos, `DeliveryProgress`, `Cancellation`, campos novos do `OrderItem` (leitura tolerante), casos em `models_forward_compat_test.dart`
- [X] T009 [P] `OrderStages.of(order)` puro em `packages/core/lib/src/orders/order_stages.dart` (5/3 etapas, estados, rótulo final), com `order_stages_test.dart`

**Checkpoint**: regras puras testadas; banco pronto.

---

## Phase 3: User Story 1 + 2 - Barras e itens do pedido (Priority: P1) 🎯 MVP

**Goal**: o detalhamento com as barras, os itens do momento da compra e o resumo.

**Independent Test**: quickstart, cenários 1, 2, 9 e 10.

- [X] T010 [US1] `GET /orders/{id}` 1.4.0 (`delivery`, `cancellation`, itens com `sizeMl`, `imageUrl`, `customizationSummary`; marcação escondida nunca sai) e gravação de `size_ml`/`image_url` no `POST /orders` (`order_routes.dart`)
- [X] T011 [US1] `advance` com as cadeias novas e `at_door_at`/`out_for_delivery_at` (`demo_routes.dart`)
- [X] T012 [P] [US1] Simulador: estados, `delivery`, `cancellation`, `advance` novo; bateria (regras 1, 2, 10, 11) verde nos dois
- [X] T013 [P] [US1] DS: `ProgressSteps` (3/5 barras, cheia/atual/vazia, enche em sequência) e `OrderItemTile` (foto, ml, quantidade, preço, personalização), no Sample App, com teste do `ProgressSteps`
- [X] T014 [US1] Cena `lib/scenes/order_detail/` (cinco papéis): carrega com "Carregando seu pedido…", consulta a cada 5 s (para ao sair, ao encerrar e em segundo plano), aviso "Não foi possível atualizar agora." numa falha com a tela aberta, barras do `OrderStages`, itens, resumo com o cupom (022-A) e "Visa •••• 4242", status final no lugar das barras (FR-015, FR-029)
- [X] T015 [US1] (007 T039) "Acompanhar pedido" do `payment_result` e do Pix aprovado → `order_detail`
- [X] T016 [US1] `test/scenes/order_detail_view_model_test.dart`: etapas, avanço, falha na atualização, encerrados, cartão mascarado

---

## Phase 4: User Story 3 - "Seu café está na porta!" (Priority: P2)

**Independent Test**: quickstart, cenário 5.

- [X] T017 [P] [US3] DS: animação `delivery_at_door` (sobre o `coffee_pass`, motinha em `CustomPainter`, linha do tempo 0/750/950/1900 ms; "reduzir movimento" = esmaecer), registrada e no Sample App, com teste da linha do tempo; `docs/ASSETS.md`
- [X] T018 [US3] `POST /orders/{id}/door-seen` (servidor e simulador) e a ViewModel: toca uma vez (na mudança com a tela aberta ou na primeira abertura depois), chama `door-seen` no início, esconde o painel lateral durante a animação; casos no teste da ViewModel

---

## Phase 5: User Story 4 - Mapa e espaço do chat (Priority: P2)

- [X] T019 [US4] "Acompanhar pedido" (só entrega em andamento) → mapa da 008 (`order_tracking`), voltando ao detalhamento com as barras relidas; "Chat (em breve)" desativado com a dica "O chat abre quando o pedido sair para entrega." (research R1)

---

## Phase 6: User Story 5 - Confirmar a entrega (Priority: P2)

**Independent Test**: quickstart, cenários 6 e 7.

- [X] T020 [US5] `POST /orders/{id}/received` (idempotente, `FOR UPDATE`, `DeliveryClosing.next`) e as operações de demonstração `courier`, `review` (research R4) e `deliveries/sweep`; `DeliverySweeper` ligado no `bin/server.dart`; reembolso do recusado calculado pela `RefundPolicy` e gravado em `refunds` com `status = processing` (o estorno no banco simulado acontece no "Solicitar reembolso" da 017, mesmo fluxo do cancelamento pelo cliente); fila `delivery_reviews`
- [X] T021 [P] [US5] Simulador com as mesmas regras; bateria (regras 3–9) verde nos dois
- [X] T022 [US5] App: "Recebi meu café" em `at_door` ("Pedido entregue. Bom café!"), "Pedido entregue" quando o entregador confirmou, aviso `absent_retry`, "Pedido recusado. Consulte nossas políticas de reembolso." (o link chega com a 017); casos no teste da ViewModel

---

## Phase 7: User Story 6 - Pedidos encerrados (Priority: P3)

- [X] T023 [US6] Entregue/retirado/concluído sem "Acompanhar pedido"; recusado, estornado e cancelados com o motivo no lugar das barras (já coberto pelo `OrderStages`); casos no teste
- [ ] ~~T024~~ (onda 6, 010) Abrir pelo histórico do perfil

---

## Phase 8: Polish & Cross-Cutting Concerns

- [X] T025 [P] `docs/SIMULACOES.md` (operações do entregador, decisão do ADM, prazos e varredura, como serão trocadas pela 028 e 025), `docs/INTER_TELAS.md`, `docs/ARQUITETURA.md` (cena nova, encerramento), `docs/DESIGN_SYSTEM.md`
- [X] T026 README: tela de detalhamento, fluxo pagamento → detalhamento → mapa, operações de demonstração, `DELIVERY_*`, tabela do contrato 1.4.0
- [X] T027 `flutter analyze` e as suítes verdes
- [X] ~~T028~~ (adiada para a onda 7) Concorrência das duas confirmações com Postgres, acesso negado e maliciosos → **feita** na onda 9 (009): `server/test/integration/order_concurrency_test.dart` e os portões
- [X] ~~T029~~ (adiada para a onda 7, 029) Botão "Chat" ativo → **feita** na onda 7, 029 (conferida na 009 T003, 2026-12-06)
- [X] ~~T030~~ (adiada para a onda 7, 025/028) Marcações pelo Painel do entregador e decisão pela tela do ADM → **feita** na onda 7, 025/028 (conferida na 009 T003, 2026-12-06)
- [X] ~~T031~~ (adiada para a onda 8) Buzininha e ronco sincronizados (012) → **feita** na onda 8, 012 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

- Setup → Foundational → US1/US2 → US3 → US4 → US5 → US6 → Polish.
- A 017 usa `RefundPolicy` e `Cancellation` daqui; a 018 e a 019 acrescentam botões nesta cena;
  a 020 abre esta cena pelas notificações.
