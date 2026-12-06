# Tasks: Personalizar a Bebida (023, onda 4)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/customization-1.3.0.md](contracts/customization-1.3.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Robustos na onda 7.

**Pré-requisito**: 007 e 015 implementadas (carrinho no servidor com `merge_key`).

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia da personalização em `packages/api_contract/openapi.yaml` ([contracts/customization-1.3.0.md](contracts/customization-1.3.0.md)): `OptionItem`, `OptionGroup`, `ExtraOption`, `CustomizationOptions`, `Customization`; `Product.customization` (detalhe), `CartLine.customization`/`customizationSummary`, `POST /me/cart/items` com `customization`, `PUT /me/cart/items/{lineId}`, `422 invalid_customization`, aviso `customization_removed`; `docs/API.md` e `API_CHANGELOG.md`

## Phase 2: Foundational

- [X] T002 Casos das regras 1–9 do contrato no grupo "personalização 1.3.0" de `contract_suite.dart` (falhando) — feito: regras 1–8 na bateria; a 9 (mexe no banco) em `server/test/integration/customization_test.dart` e em `packages/core/test/customization_core_test.dart`
- [X] T003 `server/migrations/009_customization.sql` (`customization_options` com `summary_label`, `extras` com `short_*`, `product_extras`, `products.has_milk`, `cart_lines.customization`, `order_items.customization`/`customization_summary`/`extras_total`)
- [X] T004 Seed em `seed_base.dart`: opções, extras com preços e limites da spec, cafés com e sem leite, conjuntos de extras (data-model); espelho em `mock_database.dart`
- [X] T005 [P] Funções puras em `server/lib/src/cart/customization.dart`: `canonicalize`, `validate` (regras `not_offered`, `unavailable`, `max_quantity`, `too_long`, `not_allowed`), `cleanNote`, `price`, `summary`, `mergeKey`; teste em `server/test/unit/customization_test.dart`
- [X] T006 [P] Modelos `CustomizationOptions`, `OptionGroup`, `ExtraOption`, `Customization` e `CartLine` + campos em `packages/core/lib/src/models/models.dart`

---

## Phase 3: User Story 1 - Escolher açúcar e leite (Priority: P1) 🎯 MVP

**Independent Test**: quickstart, cenários 1 a 3.

- [X] T007 [P] [US1] Testes da `ProductDetailViewModel` (padrões Normal/Integral, leite oculto em café sem leite, "+ R$ 2,00" e prévia de preço) em `test/scenes/product_detail_view_model_test.dart`
- [X] T008 [US1] `Product.customization` no detalhe em `server/lib/src/catalog/catalog_routes.dart` e no simulador; bateria regra 1 verde
- [X] T009 [US1] Seções Açúcar e Leite (`SelectableChip` em escolha única, legenda de preço) em `lib/scenes/product_detail/`

---

## Phase 4: User Story 2 - Adicionais (Priority: P1)

**Independent Test**: quickstart, cenários 4 e 5.

- [X] T010 [P] [US2] Componente `ExtraStepperRow` (VM + Factory + Component; nome, "+ R$ 3,00", `QuantityStepper`, "Máximo 2" com "+" desativado) em `packages/design_system/lib/src/components/extra_stepper_row/`; exportado e no Sample App
- [X] T011 [US2] Seção Adicionais nos detalhes; troca de tamanho mantém as escolhas e recalcula a prévia
- [X] T012 [US2] `POST /me/cart/items` com `customization` (validar, canônica, preço, `merge_key`) em `cart_routes.dart`/`cart_service.dart` e no simulador; bateria regras 2–5 verde
- [X] T013 [US2] "Adicionar" envia a personalização; casos de limite e prévia = servidor nos testes da ViewModel

---

## Phase 5: User Story 3 - Observação e itens personalizados no carrinho (Priority: P2)

**Independent Test**: quickstart, cenários 6 a 10.

- [X] T014 [US3] Observação com `AppTextField` (contador "N/100", `maxLength`) nos detalhes — feito: `AppTextField` ganhou `maxLength` (contador do próprio campo)
- [X] T015 [US3] `PUT /me/cart/items/{lineId}` (juntar com linha igual), limpeza da observação, resumo, remoção de extra indisponível com `customization_removed`; no servidor e no simulador; bateria regras 6–9 verde
- [X] T016 [P] [US3] `CartItemTile` com a linha de resumo e "Editar" em `packages/design_system/lib/src/components/cart_item_tile/`; Sample App
- [X] T017 [US3] "Editar" no painel e na tela do pedido abre os detalhes em modo edição ("Salvar alterações" → `PUT`, volta ao carrinho); `CartRepository.update` no `core`
- [X] T018 [US3] O pedido pago grava `customization`, `customization_summary` e `extras_total` em `order_items` (`order_routes.dart`), para a onda 5 exibir
- [X] T019 [US3] Casos de observação, modo edição e resumo nos testes de `product_detail`, `order` e `cart_panel`

---

## Phase 6: Polish

- [X] T020 [P] `docs/DESIGN_SYSTEM.md`, `docs/INTER_TELAS.md` (`invalid_customization`, aviso de extra removido), `docs/ARQUITETURA.md` (modo edição dos detalhes)
- [X] T021 README: personalização nos detalhes e no carrinho, preços de demonstração
- [X] T022 Suítes e analisador verdes
- [X] ~~T023~~ (adiada para a onda 7) Textos maliciosos na observação e ids com SQL (research R8); preço igual do detalhe ao pedido pago em todos os cafés do seed (SC-001) por integração → **feita** na onda 9 (009): `server/test/integration/price_consistency_test.dart` e `malicious_text_test.dart`
- [X] ~~T024~~ (adiada para a onda 5) Resumo no detalhamento (016), comprovante e NFC-e (018), FR-009 → **feita** na onda 5 (conferida na 009 T003, 2026-12-06)
- [X] ~~T025~~ (adiada para a onda 7) Opções e extras editados pelo ADM (025) → **feita** na onda 7, 025 (conferida na 009 T003, 2026-12-06)

## Dependencies & Execution Order

Setup → Foundational → US1 → US2 → US3 → Polish. US2 e US3 usam o estado de escolhas de US1.
