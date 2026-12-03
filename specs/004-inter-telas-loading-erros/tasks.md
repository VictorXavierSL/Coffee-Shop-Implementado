---

description: "Tarefas da 004 Inter Telas: Loading e Erros (onda 1)"
---

# Tasks: Inter Telas — Loading e Erros Previstos (onda 1)

**Input**: `specs/004-inter-telas-loading-erros/` — [plan.md](plan.md), [spec.md](spec.md),
[research.md](research.md), [data-model.md](data-model.md), [quickstart.md](quickstart.md).
Depende da **001 base**, **002 base** e **003** concluídas.

**Tests**: incluídos (constitution IX; SC-001, SC-006).

**Parada**: só começa depois da aprovação explícita do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Acrescentar à tabela da FR-005 de `specs/004-inter-telas-loading-erros/spec.md` as linhas de research B6 (`timeout`, `service_unavailable`, `internal_error`/`method_not_allowed`/`payload_too_large`/`unsupported_media_type`, `product_unavailable`, `invalid_payment_method`, `demo_disabled`), `idempotency_key_reused` e o nome `429 account_locked` na linha "Conta bloqueada por tentativas" — FR-006
- [X] T002 Conferir que a 002 entregou `SERVER_DEBUG_DELAY_MS` (002 T004 e T010) e usá-lo no quickstart do loading; a 004 não mexe no servidor (achado I3 da análise)

---

## Phase 2: Foundational

- [X] T003 `lib/app/inter_screens/inter_screen_texts.dart` com todos os textos da onda 1 (frases de loading de data-model.md: Catálogo da onda 1; títulos/mensagens da FR-005; regra da FR-015)
- [X] T004 `lib/app/inter_screens/inter_screen_priority.dart` e `error_catalog.dart`: `InterScreenSpec` (data-model.md: InterScreenSpec.code, kind, animationId, title, message, action, priority) e `ErrorCatalog.resolve(ApiException)` com as linhas da onda 1; código desconhecido → `unexpectedError` (`coffee_spilled`)
- [X] T005 `lib/app/inter_screens/loading_gate.dart` (data-model.md: LoadingRule.showAfterMs, LoadingRule.minVisibleMs) com relógio injetável
- [X] T006 Classificação de rede no `packages/core/lib/src/api/http_api_client.dart` (research B3): `ApiException.noInternet` × fora do ar; `packages/core/lib/src/api/network_status_web.dart` (`navigator.onLine` via `dart:js_interop` e aviso do evento `online` para o controller — research B3) com import condicional e stub para as outras plataformas
- [X] T007 `lib/app/inter_screens/inter_screen_controller.dart` (mixin): `runBlocking(flow, action)` e `runCompact(area, action)` com o `LoadingGate`; guarda a última ação; não dispara de novo uma ação em andamento (toque duplo); resolve erros pelo catálogo; uma inter tela por vez com a prioridade (FR-008, FR-009); `retry()` para a recuperação animada da 003 (`Future<bool>`); na tela sem internet, `GET /health` em 3 s, 6 s, 12 s e depois 15 s com ±20 % de variação (relógio e sorteio injetáveis), consulta imediata no evento `online` da web e no "Tentar novamente", e repetição automática só de leituras (research B3 e B8); descarta respostas que chegam depois do tempo limite, de ação substituída ou depois do `dispose` (research B8)
- [X] T008 `lib/app/inter_screens/inter_screen_host.dart`: mostra a inter tela atual pelo `StateViewFactory` (003) por cima do conteúdo da cena; erros de campo e mensagens ficam com a View da cena
- [X] T009 [P] Testes em `test/app/inter_screens/`: `loading_gate_test.dart` (299/301/600 ms, erro dentro do mínimo), `error_catalog_test.dart` (todo código de resposta do `packages/api_contract/openapi.yaml` tem entrada; nenhum texto com código HTTP), `controller_test.dart` (prioridade, não empilhar, retry, intervalos 3–6–12–15 s dentro de ±20 % com relógio e sorteio falsos, evento `online` antecipa a consulta, toque duplo não duplica a ação, resposta tardia descartada)

---

## Phase 3: User Story 1 — Loading padronizado (P1) 🎯 MVP

**Independent Test**: [quickstart.md](quickstart.md) cenários 1 e 2.

- [X] T010 [US1] Usar `runBlocking` com as frases da onda 1 em `lib/scenes/launch/launch_view_model.dart` ("Preparando seu café…") e `lib/scenes/login/login_view_model.dart` ("Entrando…"), e o host nas Views correspondentes
- [X] T011 [US1] `lib/scenes/home/home_view_model.dart`: primeira carga "Preparando seu cardápio…" (tela inteira) e categoria/busca compacto na grade; View com o host e o loading compacto
- [X] T012 [P] [US1] `lib/scenes/product_detail/product_detail_view_model.dart`: "Moendo os grãos…"; View com o host
- [X] T013 [P] [US1] `lib/scenes/order/order_view_model.dart`: recalcular resumo compacto e enviar "Enviando seu pedido…"; a chave de idempotência do envio é criada ao tocar em "Fazer pedido", reutilizada no "Tentar novamente" e trocada só quando o carrinho, o endereço ou a forma de pagamento mudam (001 research R11 L1); `lib/scenes/order_tracking/order_tracking_view_model.dart`: "Localizando seu pedido…"; Views com o host
- [X] T014 [P] [US1] Testes de ViewModel em `test/scenes/` (fakes em `test/helpers/fakes.dart` com atrasos controlados): loading aparece/não aparece e frase certa em cada cena

---

## Phase 4: User Story 2 — Cada erro previsto tem sua inter tela (P1)

**Independent Test**: [quickstart.md](quickstart.md) cenários 3, 4 e 5.

- [X] T015 [US2] Ligar os erros das seis cenas ao catálogo: telas inteiras pelo host; `invalid_credentials`, `account_locked` (com os minutos de `details.retryAfterSeconds`) e `validation_error` no formulário do login; `empty_cart`, `invalid_item`/`invalid_size`, `address_required` e `invalid_payment_method` no pedido; `product_not_found`/`product_unavailable` no detalhe (copo vazio, "Voltar ao cardápio"); `order_not_found` no acompanhamento
- [X] T016 [US2] Substituir o estado simples "Servidor fora do ar. Tente novamente." deixado pela 002 (T035 de lá) pelas telas `serverDown`/`noInternet` da 003, com a recuperação animada
- [X] T017 [P] [US2] Testes de ViewModel: cada código da onda 1 produz a inter tela, o texto e a ação do catálogo; nenhum texto técnico

---

## Phase 5: User Story 3 — Prioridade e recuperação (P2)

**Independent Test**: [quickstart.md](quickstart.md) cenários 6 e 7.

- [X] T018 [US3] `401 unauthorized` → "Sessão expirada. Entre novamente." e ida ao login pelo Coordinator, limpando só a sessão (o carrinho fica) — research B5
- [X] T019 [US3] Recuperação: ação do catálogo repete a operação ou vai ao destino seguro sem descartar o carrinho (FR-010); toques repetidos não duplicam a tela (FR-009)
- [X] T020 [P] [US3] Testes: fora do ar + sessão expirada → só fora do ar; depois login; várias tentativas → uma tela; carrinho preservado

---

## Phase 6: Polish

- [X] T021 Criar `docs/INTER_TELAS.md` (loading e catálogo da onda 1, prioridade, sem internet × fora do ar e a limitação) e citá-lo no README e na coluna "inter tela" da tabela de erros do `docs/API.md` (FR-013)
- [ ] T022 `flutter analyze` e `flutter test` na raiz e nos pacotes; validar o [quickstart.md](quickstart.md)

---

## Dependencies & Execution Order

- 001 base → 002 base → 003 → **004**.
- Setup → Foundational (T003–T009) → US1 → US2 → US3 → Polish.
- T006 antes de T007; T007 e T008 antes de qualquer cena.

## Parallel Opportunities

- T012 e T013 (cenas diferentes); T014, T017 e T020 (testes).

## Implementation Strategy

MVP = Foundational + US1 (loading padronizado). Depois US2 (catálogo) e US3 (prioridade).
Ao fim da 004, a **onda 1 está completa**; a onda 2 (005, 021-A, 014-A) acrescenta linhas ao
catálogo e o login por usuário.
