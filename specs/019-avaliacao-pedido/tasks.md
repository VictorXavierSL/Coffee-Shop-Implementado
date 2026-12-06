# Tasks: Avaliação do Pedido e dos Cafés (019, onda 5)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/ratings-1.4.0.md](contracts/ratings-1.4.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou, mais o teste do `TextRules.reviewComment` (é a
proteção do FR-014). Esteira com maliciosos completos: onda 7.

**Pré-requisito**: 016 (estados recebidos, cena `order_detail`). **Antes do implement**: A-1 e A-2.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia 019 em `openapi.yaml` ([contrato](contracts/ratings-1.4.0.md)): `RatingRequest`, `MyReview`, `OrderRatingState`, `Review.verifiedPurchase`, `ProductDetail.myReview/canReview`, `Order.rating`, rotas `PUT /me/reviews/products/{productId}` e `PUT /orders/{id}/rating`, erros `403 review_not_allowed`, `409 order_not_received`; `docs/API.md`, `API_CHANGELOG.md`

## Phase 2: Foundational

- [X] T002 Regras 1–9 no grupo "avaliações 1.4.0" de `contract_suite.dart` (falhando)
- [X] T003 `server/migrations/015_ratings.sql` (data-model)
- [X] T004 [P] `TextRules.reviewComment` em `server/lib/src/validation/text_rules.dart` (research R4), com casos em `text_rules_test.dart` (`' OR '1'='1`, `<script>`, controle, invisíveis, bidi, quebras, 250/251 graphemes com emoji, só espaços)
- [X] T005 [P] Modelos e `ReviewText.count/clip` no `core`, com testes

---

## Phase 3: User Story 1 + 2 - Avaliar os cafés e a experiência do pedido (Priority: P1) 🎯 MVP

**Independent Test**: quickstart, cenários 2, 3, 6 e 9.

- [X] T006 [US1] `review_routes.dart`: `PUT /me/reviews/products/{productId}` (recebeu o café? → *upsert* com `order_id` mais recente) e `PUT /orders/{id}/rating` (dono, recebido, *upsert*); consultas parametrizadas; registro em `server.dart`
- [X] T007 [US1] Catálogo: `canReview`, `myReview` e `verifiedPurchase` (`/products/{id}`, `/products/{id}/reviews`); pedido: `Order.rating`
- [X] T008 [P] [US1] Simulador com as mesmas regras; bateria verde nos dois
- [X] T009 [P] [US1] DS: `RatingForm` (estrelas de entrada do `StarRating`, campo com contador "N/250", erro, botão com loading), no Sample App, com teste do contador
- [X] T010 [US1] Cena `lib/scenes/order_rating/` (cinco papéis): "Como foi o pedido?" e a lista dos cafés, um por vez; "Obrigado pela avaliação!", marcado e "Editar"; erros de FR-013; rascunho mantido numa falha (R5)
- [X] T011 [US1] `test/scenes/order_rating_view_model_test.dart` (sem nota, limite, enviar, editar, falha mantém o texto)

---

## Phase 4: User Story 3 - Editar uma avaliação (Priority: P2)

- [X] T012 [US3] Abrir a avaliação já feita com a nota e o comentário preenchidos; a do segundo pedido edita a mesma; casos no teste

---

## Phase 5: User Story 4 - Convite para avaliar (Priority: P3)

- [X] T013 [US4] Detalhamento (016): botão "Avaliar pedido" e cartão "Avalie seu pedido" enquanto `Order.rating` tiver pendências (só pedidos recebidos)
- [X] T014 [US4] Detalhes do café (006): avaliação com o selo "Comprou este café", link "Avaliar este café" (`canReview` e sem `myReview`), "Só quem comprou pode avaliar." e "Oculta pela moderação" (`hidden`); comentários sempre em `Text`; casos em `product_detail_view_model_test.dart`

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T015 [P] `docs/INTER_TELAS.md` (`review_not_allowed`, `order_not_received`), `docs/ARQUITETURA.md`, `docs/DESIGN_SYSTEM.md`
- [X] T016 README: avaliações, "só quem comprou", 250 caracteres, contrato 1.4.0
- [X] T017 `flutter analyze` e as suítes verdes
- [X] ~~T018~~ (adiada para a onda 7, 009) Esteira com os textos maliciosos de FR-014 e acesso negado → **feita** na onda 9 (009): portões `malicious_text_test.dart` e `access_denied_test.dart`
- [X] ~~T019~~ (adiada para a onda 7, 026) Moderação pelo ADM → **feita** na onda 7, 026 (conferida na 009 T003, 2026-12-06)
- [X] ~~T020~~ (adiada para a onda 6, 021-B) Conta excluída como "Cliente" → **feita** na onda 6, 021-B (conferida na 009 T003, 2026-12-06)
- [X] ~~T021~~ (adiada para a onda 8, 012) Sons das estrelas e do enviar → **feita** na onda 8, 012 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

- Setup → Foundational → US1/US2 → US3 → US4 → Polish.
