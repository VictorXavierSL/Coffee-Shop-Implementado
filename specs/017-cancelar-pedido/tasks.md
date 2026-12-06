# Tasks: Cancelar Pedido (017, onda 5)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/cancellation-1.4.0.md](contracts/cancellation-1.4.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Robustos: onda 7.

**Pré-requisito**: 016 (estados, `Cancellation`, `RefundPolicy`, cena `order_detail`).

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia 017 em `openapi.yaml` ([contrato](contracts/cancellation-1.4.0.md)): `CancellationQuote`, `Refund`, `Cancellation.refund`, `Cart.cancellationFeePercent`, `LegalType.cancellation`, rotas `GET /orders/{id}/cancellation`, `POST /orders/{id}/cancel`, `POST /orders/{id}/refund`, demonstração `cancellation/settle`, erros `409 cancel_not_allowed`, `409 refund_not_available`; `docs/API.md`, `API_CHANGELOG.md`

## Phase 2: Foundational

- [X] T002 Regras 1–10 no grupo "cancelamento 1.4.0" de `contract_suite.dart` (falhando)
- [X] T003 `server/migrations/013_cancellation.sql` (data-model) e o texto das políticas no seed (tipo `cancellation`, versão 1.0, tabela de FR-006, reembolso, cancelamentos pelo entregador, "Demonstração", `{{taxa}}`)
- [X] T004 [P] `PaymentGateway.refund(attemptId, amount, reason)` com valor parcial e o mesmo no `PixGateway` (research R4), com os testes existentes ajustados
- [X] T005 [P] Modelos `CancellationQuote`, `Refund`, `Cart.cancellationFeePercent` no `core`, com casos em `models_forward_compat_test.dart`

---

## Phase 3: User Story 1 - Cancelar um pedido que ainda não saiu (Priority: P1) 🎯 MVP

**Independent Test**: quickstart, cenários 2, 3, 5, 6 e 7.

- [X] T006 [US1] `GET /orders/{id}/cancellation` e `POST /orders/{id}/cancel` em `server/lib/src/orders/cancel_routes.dart` (`FOR UPDATE`, etapa do momento, `RefundPolicy`, idempotente pelo estado, fora da fila de análise, FR-015); registro em `server.dart`
- [X] T007 [P] [US1] Simulador com as mesmas regras; bateria (regras 1–5, 10) verde nos dois
- [X] T008 [P] [US1] DS: animação `order_cancelled` (linha do tempo de research R7; "reduzir movimento" = esmaecer) e a tela inteira com "Ver pedido" e "Voltar ao cardápio"; Sample App; teste da linha do tempo; `docs/ASSETS.md`
- [X] T009 [US1] Detalhamento: "Cancelar pedido" só nas etapas permitidas (FR-001), janela com a prévia (valores, link das políticas, "Sim, cancelar"/"Manter pedido"), animação, "Cancelado por você", `409 cancel_not_allowed` com a mensagem de FR-013
- [X] T010 [US1] Casos em `test/scenes/order_detail_view_model_test.dart` (etapas com e sem botão, manter, cancelar, já saiu)

---

## Phase 4: User Story 2 - Solicitar o reembolso dos produtos (Priority: P1)

**Independent Test**: quickstart, cenário 4.

- [X] T011 [US2] `CancellationSettler` (`processing → available`, espera de `PAYMENT_DELAY_MS`), `POST /orders/{id}/refund` (`Idempotency-Key`, `requested → refunded|failed`) e a demonstração `cancellation/settle`; settler ligado no `bin/server.dart`
- [X] T012 [P] [US2] Simulador; bateria (regras 6 e 7) verde nos dois
- [X] T013 [US2] Detalhamento: "Processando o cancelamento…", "Solicitar reembolso de R$ X" (chave guardada para repetir), "Reembolso solicitado", "Reembolsado: R$ X", falha com "Tentar de novo" (mesma chave); casos no teste

---

## Phase 5: User Story 3 + 4 - Aviso no pedido e políticas (Priority: P2/P3)

**Independent Test**: quickstart, cenários 1 e 8.

- [X] T014 [US3] `Cart.cancellationFeePercent` no servidor e no simulador; bateria (regras 8 e 9) verde
- [X] T015 [US3] (007 T039) Tela do pedido: aviso acima de "Fazer pedido" (entrega × retirada) e link "Políticas de cancelamento e reembolso"; casos em `order_view_model_test.dart`
- [X] T016 [US4] Os três links (pedido, janela, "Pedido recusado" da 016) abrem a cena `legal_document` com o tipo `cancellation`; `LegalRepository` aceita o tipo novo

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T017 [P] `docs/SIMULACOES.md` (banco simulado no cancelamento e no reembolso, taxa em `settings`), `docs/INTER_TELAS.md` (`cancel_not_allowed`, `refund_not_available`), `docs/ARQUITETURA.md`
- [X] T018 README: cancelar pedido, tabela de reembolso, políticas, aviso no pedido, contrato 1.4.0
- [X] T019 `flutter analyze` e as suítes verdes
- [X] ~~T020~~ (adiada para a onda 7) Repetição concorrente do cancelamento e do reembolso com Postgres, acesso negado → **feita** na onda 9 (009): `server/test/integration/order_concurrency_test.dart` e os portões
- [X] ~~T021~~ (adiada para a onda 7, 025) Taxa configurável pelo ADM (FR-006a) → **feita** na onda 7, 025 (conferida na 009 T003, 2026-12-06)
- [X] ~~T022~~ (adiada para a onda 6, 010) "Cancelado" no histórico do perfil → **feita** na onda 6, 010 (conferida na 009 T003, 2026-12-06)
- [X] ~~T023~~ (adiada para a onda 8) Som triste sincronizado (012) → **feita** na onda 8, 012 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

- Setup → Foundational → US1 → US2 → US3/US4 → Polish.
- A 018 escuta o cancelamento para cancelar a nota (FR-017 desta spec); a 020 cria as
  notificações "Pedido cancelado" e "Reembolso disponível/concluído".
