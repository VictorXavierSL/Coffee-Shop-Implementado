# Tasks: Notificações no App (020, onda 5)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/notifications-1.4.0.md](contracts/notifications-1.4.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou. Robustos: onda 7.

**Pré-requisito**: 016, 017, 018 e 019 (eventos). **Antes do implement**: resposta do dono para
A-1 (porta das notificações).

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia 020 em `openapi.yaml` ([contrato](contracts/notifications-1.4.0.md)): `NotificationType`, `NotificationLink`, `Notification`, `NotificationPage`, `UnreadCount`, as 4 rotas de `/me/notifications`, demonstração `/demo/pix/{orderId}/expiring`, erro `404 notification_not_found`; `docs/API.md`, `API_CHANGELOG.md` (fecha a 1.4.0)

## Phase 2: Foundational

- [X] T002 Regras 1–11 no grupo "notificações 1.4.0" de `contract_suite.dart` (falhando)
- [X] T003 `server/migrations/016_notifications.sql` (data-model)
- [X] T004 [P] `NotificationService` (`emit` na transação recebida, textos de FR-004 em R$, destino) em `server/lib/src/notifications/notification_service.dart`, com teste de unidade dos textos
- [X] T005 [P] Modelos e `NotificationRepository` no `core`, com casos em `models_forward_compat_test.dart`

---

## Phase 3: User Story 3 - Avisos de pagamento e de Pix (Priority: P2, feita primeiro porque gera os dados)

- [X] T006 [US3] Chamadas do `emit` nos eventos: aprovação (cartão e Pix), estorno (007), estados da 016 (só o que o cliente vê, dentro do `DeliveryClosing`), cancelamento e reembolso (017), nota emitida (018), "Conte como foi seu pedido" depois de "Pedido entregue" (019)
- [X] T007 [US3] (015 T026) Aviso de Pix de 2 minutos no `PixSettler` com `expiring_notified_at`, e a demonstração `/demo/pix/{orderId}/expiring`
- [X] T008 [US3] `notification_routes.dart` (lista por cursor, 30 dias, contador, lida, todas lidas; só a própria conta); registro em `server.dart`
- [X] T009 [P] [US3] Simulador com os mesmos eventos e rotas; bateria verde nos dois

---

## Phase 4: User Story 1 - Ver as notificações (Priority: P1) 🎯 MVP

- [X] T010 [P] [US1] DS: `NotificationTile` e `BadgeCount` ("9+"), no Sample App
- [X] T011 [US1] `lib/app/notification_poller.dart` (contador a cada 5 s em primeiro plano, novas desde o último id, para no "Sair"/sessão expirada, falha mantém o número); no `AppDependencies`; teste com relógio falso
- [X] T012 [US1] Cena `lib/scenes/notifications/` (cinco papéis): lista 20 por vez, não lidas destacadas, "há 5 min", "Marcar todas como lidas", tocar marca e abre o destino (detalhamento, Pix, avaliação); vazia: "Nenhuma notificação por enquanto."; erros da 004
- [X] T013 [US1] **(depois de A-1)** Porta das notificações na Home com o contador: aba da barra inferior, sino na barra superior, ou os dois, conforme o dono
- [X] T014 [US1] `test/scenes/notifications_view_model_test.dart`

---

## Phase 5: User Story 2 - Aviso com o app aberto em outra tela (Priority: P1)

- [X] T015 [P] [US2] DS: `NotificationBanner` (topo, 4 s, tocável, "+N"), no Sample App
- [X] T016 [US2] Regra pura `shouldShowBanner(currentScreen, notification, fullScreenAnimationActive)` e a exibição pelo `AppNavigator` (fila durante animação em tela inteira; nunca na Home nem na tela do mesmo assunto); teste da regra

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T017 [P] `docs/SIMULACOES.md` (eventos vindos das operações de demonstração), `docs/INTER_TELAS.md`, `docs/ARQUITETURA.md` (poller, aviso curto), `docs/DESIGN_SYSTEM.md`
- [X] T018 README: notificações (porta decidida em A-1), aviso curto, lista dos eventos, contrato 1.4.0 fechado
- [X] T019 `flutter analyze` e as suítes verdes
- [X] ~~T020~~ (adiada para a onda 7, 028/025/029) Eventos do Painel do entregador, da tela do ADM e "Nova mensagem do entregador" → **feita** na onda 7, 028/029 (conferida na 009 T003, 2026-12-06)
- [X] ~~T021~~ (adiada para a onda 8, 012) Som macio do aviso curto → **feita** na onda 8, 012 (conferida na 009 T003, 2026-12-06)
- [X] ~~T022~~ (adiada para a onda 7) Acesso negado e concorrência → **feita** na onda 9 (009): `server/test/integration/order_concurrency_test.dart` e os portões

## Dependencies & Execution Order

- Setup → Foundational → US3 (eventos) → US1 → US2 → Polish. T013 espera A-1.
