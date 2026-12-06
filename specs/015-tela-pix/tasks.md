# Tasks: Tela do Pix com QR Code e Chave Copia e Cola (015, onda 4)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/pix-1.3.0.md](contracts/pix-1.3.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Robustos na onda 7.

**Pré-requisito**: 007 implementada (checkout, cenários, `payment_result`, contrato 1.3.0 aberto).

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia do Pix em `packages/api_contract/openapi.yaml` ([contracts/pix-1.3.0.md](contracts/pix-1.3.0.md)): `QrMatrix`, `PixCharge`, `PendingPayment`, `PaymentInfo.status` + `expired`/`cancelled`, `Order.pix`, `Cart.pendingPayment`, rotas `/orders/{id}/pix`, `/renew`, `/cancel`, `/demo/orders/{id}/pix/settle`, erros `pending_payment`, `pix_not_found`, `pix_already_paid`, `pix_not_renewable`, `pix_not_awaiting`; `docs/API.md` e `API_CHANGELOG.md`
- [X] T002 Dependência `qr` em `server/pubspec.yaml` (emenda 2.2.0) e `PIX_EXPIRY_SECONDS`, `PIX_SETTLE_SECONDS` em `server/.env.example` e `server/lib/src/config.dart`, com caso em `config_test.dart`

## Phase 2: Foundational

- [X] T003 Casos das regras 1–9 do contrato no grupo "pix 1.3.0" de `contract_suite.dart` (falhando)
- [X] T004 `server/migrations/008_pix.sql` (`pix_charges`, índice único parcial, `payment_attempts.status` + `expired`/`cancelled`) — feito: também `outcome` (paid, declined, refunded) e `cart_line_ids` (linhas que saem do carrinho quando pago)
- [X] T005 [P] `BrCode.build(amountCents, txid)` e CRC16-CCITT puros em `server/lib/src/payments/br_code.dart`, com teste em `server/test/unit/br_code_test.dart` (vetor "123456789" → `29B1`, campos e tamanhos, chave `pix@coffeeshop.invalid`)
- [X] T006 [P] Modelos `PixCharge`, `QrMatrix` (`isDark`), `PendingPayment` em `packages/core/lib/src/models/models.dart`

---

## Phase 3: User Story 1 - Pagar com Pix pelo QR Code ou pela chave (Priority: P1) 🎯 MVP

**Independent Test**: quickstart, cenários 1 a 5 e 10.

### Tests for User Story 1

- [X] T007 [P] [US1] Testes da `PixPaymentViewModel` em `test/scenes/pix_payment_view_model_test.dart` (consulta e relógio falsos): mostra valor, código e "Demonstração"; contagem reiniciada pelo `secondsLeft`; `paid` → resultado aprovado; `declined` → recusado; "Copiar código" → "Código copiado!" por 2 s e de novo; falha ao copiar → mensagem e código selecionável

### Implementation for User Story 1

- [X] T008 [US1] `PixGateway` + `SimulatedPixGateway` (código, matriz pelo `qr`, sorteio do resultado e do momento) em `server/lib/src/payments/pix_gateway.dart`
- [X] T009 [US1] `POST /orders` com Pix (pedido `awaiting_payment`, cobrança, `409 pending_payment`) em `order_routes.dart`; `GET /orders/{id}/pix` e `POST /demo/orders/{id}/pix/settle` em `server/lib/src/payments/pix_routes.dart`
- [X] T010 [US1] `PixSettler` (`Timer.periodic` de 1 s, `FOR UPDATE SKIP LOCKED`; pago → `placed` + carrinho vazio; negado → `not_paid`) em `server/lib/src/payments/pix_settler.dart`, iniciado e parado com o servidor; bateria regras 1–5 verde
- [X] T011 [P] [US1] Simulador com Pix e relógio injetado em `packages/core/lib/src/api/mock_api_client.dart`
- [X] T012 [US1] `OrderRepository.pix`, `settleDemo` no `core`
- [X] T013 [P] [US1] Componente `PixQrCode` (VM + Factory + Component, `CustomPainter`, quiet zone, preto e branco nos dois temas) em `packages/design_system/lib/src/components/pix_qr_code/`; exportado e no Sample App — feito; o simulador em memória usa uma matriz só de forma (o `qr` fica no servidor)
- [X] T014 [US1] Cena nova `lib/scenes/pix_payment/` (cinco papéis): consulta a cada 2 s, `AppLifecycleListener.onResume`, `Clipboard`, atalho "Simular pagamento agora" (só com o servidor em modo de demonstração), saída sozinha para `payment_result` — feito; sem flag de demo no `/health`, o atalho aparece e some ao receber `403 demo_disabled`
- [X] T015 [US1] Tela do pedido: com Pix, "Fazer pedido" abre `pix_payment` em vez do loading de tela inteira (FR-012)

---

## Phase 4: User Story 2 - Pix expirado ou cancelado (Priority: P2)

**Independent Test**: quickstart, cenários 6 e 7.

- [X] T016 [US2] Expiração no `PixSettler`; `POST /orders/{id}/pix/renew` e `/cancel` em `pix_routes.dart` e no simulador; bateria regras 6–7 verde
- [X] T017 [US2] Resultado "O Pix expirou. Nenhum valor foi cobrado." com "Gerar novo Pix" + "Voltar ao carrinho" na `payment_result`; "Escolher outra forma de pagamento" com confirmação na `pix_payment`
- [X] T018 [US2] Casos de expirar, gerar novo e desistir em `pix_payment_view_model_test.dart` e `payment_result_view_model_test.dart`

---

## Phase 5: User Story 3 - Voltar ao Pix depois de sair do app (Priority: P2)

**Independent Test**: quickstart, cenários 8 e 9.

- [X] T019 [US3] `Cart.pendingPayment` no servidor e no simulador; bateria regras 8–9 verde
- [X] T020 [US3] Painel e tela do pedido: "Você tem um Pix aguardando pagamento" com "Ver Pix" e "Fazer pedido" desativado enquanto ele valer
- [X] T021 [US3] Casos de retomada (volta ao primeiro plano, reabrir com `pendingPayment`) nos testes das ViewModels

---

## Phase 6: Polish

- [X] T022 [P] `docs/SIMULACOES.md` (Pix: chave `.invalid`, tempo, prazo, atalho, como trocar por um Pix real), `docs/INTER_TELAS.md`, `docs/DESIGN_SYSTEM.md`, `docs/ARQUITETURA.md` (`PixSettler`)
- [X] T023 README: Pix com QR e prazo, variáveis `PIX_*`, dependência `qr` do servidor (constitution 2.2.0)
- [X] T024 Suítes e analisador verdes
- [X] ~~T025~~ (adiada para a onda 7) Integração com Postgres (último segundo: nunca as duas telas; 0 Pix ativos duplicados, SC-004), caminho malicioso e acesso negado (research R7, R8), leitura do QR por um decodificador (SC-001) → **feita** na onda 9 (009): `server/test/integration/pix_race_test.dart` (QR pela decisão A-3) e os portões
- [X] ~~T026~~ (adiada para a onda 5) Notificação "Seu Pix expira em 2 minutos" (FR-014, 020) → **feita** na onda 5, 020 (conferida na 009 T003, 2026-12-06)
- [X] ~~T027~~ (adiada para a onda 8) Sons do "Copiar código" e da ida ao resultado (012) → **feita** na onda 8, 012 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

Setup → Foundational → US1 → US2 → US3 → Polish. US2 e US3 usam a cena e as rotas de US1.
