# Tasks: Cadastro de Cartões de Demonstração — parte A (011-A, onda 4)

**Input**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/cards-1.3.0.md](contracts/cards-1.3.0.md),
[quickstart.md](quickstart.md)

**Tests**: só os que mostram que nada quebrou (decisão do dono, 2026-12-03). Robustos na onda 7.

**Pré-requisito**: 007 implementada (`saved_cards`, `GET /me/cards`, cartão salvo + CVV no
pagamento).

**Escopo**: só a parte A. A parte B (US3, "Meus cartões" no perfil, `DELETE /me/cards/{id}`) entra
na onda 6.

**Parada obrigatória**: só depois do `/speckit-analyze` da onda e da aprovação do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Fatia dos cartões em `packages/api_contract/openapi.yaml` ([contracts/cards-1.3.0.md](contracts/cards-1.3.0.md)): `CardCreateRequest`, `POST /me/cards`, `409 card_duplicate`, `422 card_limit`; `docs/API.md` e `API_CHANGELOG.md`

## Phase 2: Foundational

- [X] T002 Casos das regras 1–8 do contrato no grupo "cartões 1.3.0" de `contract_suite.dart` (falhando)
- [X] T003 [P] `CardBrand` (limpeza, Luhn, bandeira pela lista fechada, validade com relógio injetado) puro em `server/lib/src/payments/card_brand.dart`, com teste em `server/test/unit/card_brand_test.dart`
- [X] T004 [P] `CardFormat` no `core` (`packages/core/lib/src/utils/card_format.dart`) com os **mesmos casos** do T003 em `packages/core/test/card_format_test.dart` (agrupar de 4 em 4, mensagem por campo)

---

## Phase 3: User Story 1 - Cadastrar um cartão de exemplo (Priority: P1) 🎯 MVP

**Independent Test**: quickstart, cenários 3 a 6.

- [X] T005 [US1] `CardVault` + `SimulatedCardVault` (grava só o mascarado) e `POST /me/cards` em `server/lib/src/payments/card_routes.dart` (ordem de validação do data-model, limite com trava, repetido pelo índice único); simulador; bateria verde — feito: o repetido é conferido com a conta travada (`SELECT ... FOR UPDATE` em `users`), sem índice único novo (a 007 não criou o índice e a migração 010 é da 022)
- [X] T006 [US1] `CardRepository.create` no `core`
- [X] T007 [P] [US1] Testes da `CardFormViewModel` em `test/scenes/card_form_view_model_test.dart`: erro no campo certo (Luhn, validade, CVV), `card_duplicate` e `card_limit` com as mensagens, sucesso devolve o `SavedCard`, CVV e número nunca saem da ViewModel
- [X] T008 [US1] Cena nova `lib/scenes/card_form/` (cinco papéis), com `AppTextField` (número numérico com agrupamento, nome, validade `MM/AA`, CVV oculto) e "Salvar cartão" — feito: `AppTextField` ganhou os tipos `cardNumber`, `cardExpiry` e `cardCvv`

---

## Phase 4: User Story 2 - Ver o cartão tomando forma (Priority: P2)

**Independent Test**: quickstart, cenários 1 e 2.

- [X] T009 [P] [US2] Componente `CardPreview` (VM + Factory + Component; bandeira, número agrupado com "•", nome, validade, cores por bandeira em tokens, dois temas) em `packages/design_system/lib/src/components/card_preview/`; exportado e no Sample App
- [X] T010 [US2] Imagem no topo do `card_form`, atualizada a cada tecla; casos de bandeira na ViewModel

---

## Phase 5: User Story 4 - Usar um cartão salvo no pagamento (Priority: P2)

**Independent Test**: quickstart, cenários 3, 6 e 9.

- [X] T011 [US4] Tela do pedido: "Adicionar cartão" com crédito/débito abre `card_form` (`Future<SavedCard?>`) e volta com o cartão escolhido; no limite, o botão fica desativado com a explicação
- [X] T012 [US4] Sair com dados preenchidos → "Descartar o cadastro do cartão?" ("Descartar" / "Continuar editando")
- [X] T013 [US4] Casos de volta com o cartão escolhido e de limite em `test/scenes/order_view_model_test.dart`

---

## Phase 6: Polish

- [X] T014 [P] `docs/SIMULACOES.md` (cartões de teste, sem confirmação, lista de prefixos Elo, como trocar por tokenização real), `docs/DESIGN_SYSTEM.md`, `docs/INTER_TELAS.md`
- [X] T015 README: cadastro de cartão de demonstração e os números de teste
- [X] T016 Suítes e analisador verdes
- [X] ~~T017~~ (adiada para a onda 7) Textos maliciosos (research R5) e busca do número completo/CVV no banco e nos logs (SC-002); acesso sem token → **feita** na onda 9 (009): `malicious_text_test.dart` (número completo e CVV fora do banco e dos logs) e `access_denied_test.dart`
- [ ] ~~T018~~ (parte B, onda 6) "Meus cartões" no perfil — ver a parte B abaixo (T019–T024)

## Dependencies & Execution Order

Setup → Foundational → US1 → US2 → US4 → Polish. US2 desenha sobre o formulário de US1; US4 liga a
cena ao pedido.

---

# Tasks: Parte B — "Meus cartões" no perfil (011-B, onda 6)

**Input**: [plan.md](plan.md) (parte B), [contracts/cards-1.5.0.md](contracts/cards-1.5.0.md).
**Pré-requisito**: 010 implementada (atalhos do perfil).

- [X] T019 Fatia 011-B no `openapi.yaml` (`DELETE /me/cards/{id}`); `docs/API.md`, `API_CHANGELOG.md`; regras 1–3 na bateria e contagem de operações
- [X] T020 [P] Servidor: `DELETE /me/cards/{id}` (só do dono; senão `404 card_not_found`)
- [X] T021 [P] Core: `CardRepository.remove` e o simulador
- [X] T022 [P] DS: `SavedCardTile` (mini cartão da bandeira, `•••• 4242`, nome, validade, lixeira); teste e Sample App
- [X] T023 [US3] Cena `lib/scenes/my_cards/`: lista, vazio com "Adicionar cartão", adicionar pela `card_form` e voltar atualizado, remover com confirmação, falha mantém o cartão; atalho no perfil; teste da ViewModel
- [X] T024 Docs (API, INTER_TELAS, README) e suítes verdes

Total da parte B: **6 tarefas**.
