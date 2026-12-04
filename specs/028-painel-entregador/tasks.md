# Tasks: 028 — Painel do entregador (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/courier-1.6.0.md](contracts/courier-1.6.0.md). Depende da 024, 025 e 026.

- [ ] T001 Fatia 028 no `openapi.yaml`; bateria "entregador 1.6.0" (regras 1–11)
- [ ] T002 Migração `023_courier.sql` e seed (conta `entregador`, pedidos aguardando entregador)
- [ ] T003 [P] `courier_routes.dart` (disponíveis, pegar, devolver, iniciar, entregas, histórico, marcações idempotentes)
- [ ] T004 [P] `position_guard.dart` e posição; mapa do cliente com `gps | simulated`; limpeza de 24 h
- [ ] T005 [P] Designar e redesignar pelo ADM (detalhe do pedido da 024) com auditoria
- [ ] T006 Login só com senha para entregador (`staff_password_only`); "Cliente ausente" no lugar de "Não entregue"/"não atendeu" (016)
- [ ] T007 Core: modelos, `CourierRepository`, simulador com as mesmas regras
- [ ] T008 Pacotes `geolocator` e `url_launcher` (exceção 1.7.0) atrás de `LocationSource` e `NavigationLauncher`; permissões Android/iOS
- [ ] T009 [P] DS: `DeliveryCard`, `BigActionButton`, `OutcomeSheet`; teste e Sample App
- [ ] T010 [US1] Cena `courier_home` (Disponíveis, Minhas entregas, Iniciar viagem, Devolver; celular com GPS e navegador com posição simulada)
- [ ] T011 [US2–US3] Cena `courier_delivery` (mapa com GPS, navegação, Cheguei, três opções com confirmação, Tentar de novo)
- [ ] T012 Fila local das marcações sem internet (`pending_marks.dart`), envio com a hora real
- [ ] T013 [US4] ADM: designar e redesignar no `admin_order_detail`
- [ ] T014 [P] Testes das ViewModels (GPS negado, sem rede, limite, ausente)
- [ ] T016 Revisão do ADM (025): decisões do "Cliente ausente" (`wait_retry`, `confirm_delivery`, `cancel_refund`, `refund_all`) na fila, no detalhe e na bateria da 025 (regra nova)
- [ ] T015 Docs (API, SIMULACOES: GPS real e plano B, README, Política 3.0 (E-1) com o seed aceito) e suítes verdes
