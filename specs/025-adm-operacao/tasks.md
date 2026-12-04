# Tasks: 025 — Painel de ADM, operação (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/adm-operation-1.6.0.md](contracts/adm-operation-1.6.0.md). Depende da 024.

## Fase 1 — Contrato e servidor

- [X] T001 Fatia 025 no `openapi.yaml` (schemas e rotas da tabela); bateria "adm operação 1.6.0" (regras 1–10)
- [X] T002 Migração `020_admin_operation.sql` e seed (custos de demonstração, status, compatibilidades vazias)
- [X] T003 [P] `menu_admin_routes.dart` (produtos, tamanhos, categorias, adicionais, foto, arquivar) com auditoria
- [X] T004 [P] `coupon_admin_routes.dart` e `CouponService.eligible` com tipo, tamanho e produto; trava do cupom usado
- [X] T005 [P] `fee_admin_routes.dart` (senha a cada ação, faixas, base ≤ teto) com auditoria
- [X] T006 [P] `review_admin_routes.dart` (fila, detalhe, decisões da US4 sem as do ausente; primeira vale; estorno idempotente; notificação)
- [X] T007 Custo do momento da compra (`unit_cost`, `extras_cost`) ao criar o pedido

## Fase 2 — Core e simulador

- [X] T008 Modelos e `AdminOperationRepository`; simulador com as mesmas regras; bateria verde no simulador

## Fase 3 — Design System

- [ ] T009 [P] `AdminProductTile`, `PriceCostRow`, `ReviewQueueTile`, `CompatibilityPicker`; teste e Sample App

## Fase 4 — App

- [ ] T010 [US1] Cenas do cardápio (lista com status, formulário com tamanhos, preço e custo, foto, adicionais, categorias)
- [ ] T011 [US2] Cenas de promoções e cupons (compatibilidade, usos, travado)
- [ ] T012 [US3] Cena de taxas (3 valores da entrega e cancelamento; senha a cada salvamento; último a mudar)
- [ ] T013 [US4] Cenas da fila e do detalhe da revisão (decisões com nota; "já revisado por")
- [ ] T014 Textos das taxas para o cliente (aviso antes de "Fazer pedido", políticas da 017) com os valores configurados
- [ ] T015 [P] Testes das ViewModels

## Fase 5 — Fechamento

- [ ] T016 Docs (API, API_CHANGELOG, SIMULACOES, DESIGN_SYSTEM, README) e suítes verdes
