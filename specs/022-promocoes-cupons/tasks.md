# Tasks: Promoções e Cupons de Desconto — parte A (022-A, onda 4)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/coupons-1.3.0.md](contracts/coupons-1.3.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Robustos na onda 7.

**Pré-requisito**: 007, 015, 023 e 011-A implementadas (carrinho, `total_changed`, aprovação do
cartão e do Pix, preço com extras).

**Escopo**: só a parte A. "Meus cupons" no perfil (US3, FR-010) é da 022-B, na onda 6.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia dos cupons em `packages/api_contract/openapi.yaml` ([contracts/coupons-1.3.0.md](contracts/coupons-1.3.0.md)): `AppliedCoupon`, `AccountCoupon`, `ApplyCouponRequest`, `Promotion` 1.3.0, `PriceSummary.coupon`, `Cart.coupon`, aviso `coupon_removed`, rotas `/promotions` (alterada), `/promotions/{id}/products`, `/me/coupons`, `/me/coupons/{code}`, `/me/cart/coupon`; erros da FR-007 e `too_many_attempts`; `docs/API.md` e `API_CHANGELOG.md`

## Phase 2: Foundational

- [X] T002 Casos das regras 1–12 do contrato no grupo "cupons 1.3.0" de `contract_suite.dart` (falhando) — feito: a regra 9 aceita o outro pedido recusado com `coupon_already_used`, `empty_cart`, `total_changed` ou `pending_payment` (a trava do carrinho já serializa os dois; a corrida real fica na T025)
- [X] T003 `server/migrations/010_coupons.sql` (`coupons`, `coupon_products`, `account_coupons` com reserva, `coupon_attempts`; `promotions`, `carts.coupon_id`, `orders.coupon_code`/`coupon_discount`)
- [X] T004 Seed: cupons da tabela do data-model, promoções ativas ligadas a cupons, `BEMVINDO10` para Bia, Caio e Davi; espelho em `mock_database.dart`
- [X] T005 [P] `CouponPricing.apply` e `CouponCode.normalize` puros em `server/lib/src/coupons/coupon_pricing.dart`, com teste em `server/test/unit/coupon_pricing_test.dart` (percentual, fixo, participantes, piso de R$ 1,00, nunca a taxa, arredondamento, " cafe10 " → `CAFE10`)
- [X] T006 [P] Modelos `Promotion` 1.3.0, `AccountCoupon`, `AppliedCoupon` e `PriceSummary.coupon` em `packages/core/lib/src/models/models.dart`

---

## Phase 3: User Story 2 - Ver as promoções (Priority: P1) 🎯 MVP

**Independent Test**: quickstart, cenários 1 a 3 e 13.

- [X] T007 [US2] `GET /promotions` só ativas, `GET /promotions/{id}/products`, `PUT /me/coupons/{code}` em `server/lib/src/catalog/promotion_routes.dart` e `coupons/coupon_routes.dart`; simulador; bateria regra 12 verde
- [X] T008 [US2] `PromotionRepository` e `CouponRepository.save` no `core`
- [X] T009 [P] [US2] Componente `PromotionCard` (VM + Factory + Component) em `packages/design_system/lib/src/components/promotion_card/`; exportado e no Sample App
- [X] T010 [P] [US2] Testes das ViewModels de `promotions` (destaque do banner no topo, "Salvar cupom" → "Salvo", vazio com o café fumegante parado) e `promotion_products` em `test/scenes/promotions_view_model_test.dart`
- [X] T011 [US2] Cenas novas `lib/scenes/promotions/` e `lib/scenes/promotion_products/` (cinco papéis cada)
- [X] T012 [US2] Home: banner abre Promoções com o destaque; sem promoção ativa, sem banner (`home_view_model.dart`, `home_coordinator.dart`, teste da Home ajustado)

---

## Phase 4: User Story 1 - Aplicar um cupom no pagamento (Priority: P1)

**Independent Test**: quickstart, cenários 4 a 12.

- [X] T013 [US1] `CouponService` (validar na ordem da research R4, tentativas e bloqueio R5, revalidar em toda resposta `Cart` R6, reservar/consumir/liberar R7) em `server/lib/src/coupons/coupon_service.dart` — feito: `summary.coupon` só aparece quando há cupom (as respostas 1.0.0 continuam iguais)
- [X] T014 [US1] `PUT`/`DELETE /me/cart/coupon` e `GET /me/coupons`; cupom no `Cart` e no `PriceSummary`; simulador; bateria regras 1–7 e 10 verde
- [X] T015 [US1] Reserva na criação do pedido e `409 total_changed` quando o cupom saiu (`order_routes.dart`); consumo/liberação no resultado do cartão e no `PixSettler`; pedido grava `coupon_code` e `coupon_discount`; bateria regras 8–9 verde
- [X] T016 [US1] `CouponRepository` (`wallet`, `apply`, `remove`) no `core`
- [X] T017 [P] [US1] Componente `CouponSheet` (campo do código + "Seus cupons" com "Usar") em `packages/design_system/lib/src/components/coupon_sheet/`; Sample App
- [X] T018 [US1] Tela do pedido: "Adicionar cupom" (folha), linha "Desconto (CAFE10) − R$ 2,98", "Remover", troca com confirmação, avisos `coupon_removed`, mensagens da FR-007 e do bloqueio; painel lateral mostra o desconto sem o campo — feito: a folha é o `CouponSheet` do DS, refeita pelo coordinator a cada mudança; o painel lateral ganhou `couponLabel`
- [X] T019 [US1] Casos de aplicar, remover, trocar, recusas, aviso e bloqueio em `test/scenes/order_view_model_test.dart`

---

## Phase 5: Boas-vindas (FR-009)

- [X] T020 `CouponIssuer.welcome` na mesma transação da criação da conta (cadastro, Google, Apple) em `server/lib/src/auth/` e no simulador; regra `first_order_only`; bateria regra 11 verde

---

## Phase 6: Polish e fechamento da onda 4

- [X] T021 [P] `docs/INTER_TELAS.md` (recusas de cupom, bloqueio, vazio de Promoções), `docs/DESIGN_SYSTEM.md`, `docs/ARQUITETURA.md` (cenas novas, reserva do cupom)
- [X] T022 README: banner abre Promoções, tabela de cupons de demonstração (FR-013), boas-vindas; histórico da onda 4 e tabela do contrato 1.3.0 completa
- [X] T023 Linha do tempo (`/linha-do-tempo adicionar: ...`) com as decisões da onda 4 (carrinho no servidor, pacote `qr`, constitution 2.2.0, cartão salvo, atalho de cupons)
- [X] T024 Suítes e analisador verdes (app, `core`, `design_system`, `api_contract` contra simulador e servidor, `server`)
- [X] ~~T025~~ (adiada para a onda 7) Textos maliciosos no código (research R10), acesso negado (R11), corrida de pedidos simultâneos por integração com Postgres (SC-004) → **feita** na onda 9 (009): `server/test/integration/coupon_race_test.dart` e os portões
- [X] ~~T026~~ (adiada para a onda 5) Código e desconto no detalhamento, comprovante, NFC-e e devolução no cancelamento (FR-011, FR-008, 016–018) → **feita** na onda 5 (conferida na 009 T003, 2026-12-06)
- [ ] ~~T027~~ (parte B, onda 6) "Meus cupons" no perfil (US3, FR-010)
- [X] ~~T028~~ (adiada para a onda 7) Promoções e cupons pelo ADM (FR-013a, 025) → **feita** na onda 7, 025 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

Setup → Foundational → US2 → US1 → boas-vindas → Polish. US1 usa os cupons salvos de US2 na lista
"Seus cupons".

---

# Tasks: Parte B — "Meus cupons" no perfil (022-B, onda 6)

**Input**: [plan.md](plan.md) (parte B), [contracts/coupons-1.5.0.md](contracts/coupons-1.5.0.md).
**Pré-requisito**: 010 implementada. Substitui o ~~T027~~ acima.

- [X] T029 Fatia 022-B no `openapi.yaml` (`AccountCoupon.expiresToday`, `history`, `CouponHistoryItem`); docs da API; regras 1–5 na bateria
- [X] T030 [P] Servidor: `GET /me/coupons` com `history` (usados e vencidos nos últimos 90 dias) e `expiresToday`
- [X] T031 [P] Core: modelos e simulador com as mesmas regras
- [X] T032 [P] DS: `CouponTile` (código, regra, validade, "Vence hoje", "Usar"); teste e Sample App
- [X] T033 [US3] Cena `lib/scenes/my_coupons/`: seções Disponíveis e Usados e expirados; "Usar" aplica no carrinho e abre o pedido, ou mostra o motivo; atalho no perfil; teste da ViewModel
- [X] T034 Docs (API, INTER_TELAS, README) e suítes verdes

Total da parte B: **6 tarefas**.
