---

description: "Tarefas da 003 Telas de Estado e Animações (onda 1)"
---

# Tasks: Telas de Estado e Animações Substituíveis (onda 1)

**Input**: `specs/003-telas-estado-animacoes/` — [plan.md](plan.md), [spec.md](spec.md),
[research.md](research.md), [data-model.md](data-model.md), [quickstart.md](quickstart.md).
Referência visual: `.claude/skills/visual-nao-implementado-04/index.html` (keyframes listadas em
research A1). Tempos: `specs/012-sons-interface/spec.md` FR-014.

**Tests**: incluídos (constitution IX; edge cases da spec).

**Parada**: só começa depois da aprovação explícita do dono.

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Criar `packages/design_system/lib/src/animations/` e `packages/design_system/test/` (se não existir) e a página `packages/design_system/example/lib/pages/state_screens_page.dart` ligada ao menu do Sample App
- [X] T002 Levantar na prévia 04 as cores usadas nas animações (café, espuma, leite, fumaça vermelha, letreiro, Wi-Fi) e mapear cada uma para um papel de `AppColorTokens`; acrescentar em `packages/design_system/lib/src/foundations/app_color_tokens.dart` (claro e escuro) só os papéis que faltarem

---

## Phase 2: Foundational

- [X] T003 `animation_timeline.dart`: `AnimationTimeline` (data-model.md: AnimationTimeline.id, durationMs, marks, loops) com `intervalBetween(markA, markB)` para gerar `Interval`s a partir dos marcos
- [X] T004 `state_animation_id.dart` com o enum do data-model.md (StateAnimationId) e as linhas do tempo de cada id copiadas da 012 FR-014 (research A2)
- [X] T005 `state_animation_registry.dart`: mapa `id → builder`, `register(id, builder)` para troca, e fallback estático (quadro final) e depois ícone do Material (research A3)
- [X] T006 `state_animation_view.dart`: widget que toca uma vez e para no quadro final (laço só se `loops`), quadro final direto com `MediaQuery.disableAnimationsOf` (FR-006), callback `onMark(name)` (para a 012 na onda 8) e `onCompleted`
- [X] T007 [P] Pintores comuns em `animations/common/`: xícara (inclui pires e rosto opcional), líquido com frente ondulada que balança e borda de trás ondulada com gotas (base de `fillUp`/`passUp`/`slosh`/`drip` da prévia), vapor (`steam`) e gotas (`dropFly`) — todos recebendo cores dos tokens
- [X] T008 [P] Testes em `packages/design_system/test/animations/timeline_test.dart`: marcos ordenados e dentro da duração para todos os ids; tempos iguais aos da 012 FR-014; registro devolve estático para id sem builder
- [X] T009 [P] `animations/coffee_pass/…` e componente `components/coffee_pass/` (ViewModel, Factory, Component): cobre a tela atual e revela o destino de baixo para cima, frente e borda de trás onduladas com gotas (1900 ms; 800 ms na saída do pagamento)

---

## Phase 3: User Story 1 — Erro e "não encontrado" (P1) 🎯 MVP

**Independent Test**: [quickstart.md](quickstart.md) cenários 1, 5 e 9.

- [X] T010 [P] [US1] `animations/coffee_spilled/coffee_spilled.dart` (prévia: `fall`, `spillGrow`, `dropFly`; marcos 1152/1440/1620/1728/2592)
- [X] T011 [P] [US1] `animations/coffee_spilled_recover/…` (prévia `spillBack` + café passando a partir de 1000) e `animations/coffee_spilled_retry_fail/…` (prévia `spillFail`/`cupRetryFail`; 560/800/992/1200/1600)
- [X] T012 [P] [US1] `animations/cup_empty/…` (estática; quadro da prévia) e `animations/cup_empty_recover/…` (prévia `cupFill`; café passando a partir de 900)
- [X] T013 [US1] Estender `components/state_view/`: `StateViewKind` com `notFound`, `unavailable`, `serverDown`, `noInternet` e campos de data-model.md (StateViewViewModel.animationId, secondaryAction, compact, onRetry, onRecovered); `StateViewFactory` com uma variante por tipo; `StateViewComponent` usando `StateAnimationView`
- [X] T014 [US1] Recuperação animada no `StateViewComponent` (research A6): `onRetry` → recuperação ou falha; toques ignorados durante a animação; `onRecovered` depois do café passar
- [X] T015 [P] [US1] Testes em `packages/design_system/test/components/state_view_test.dart`: cada kind nos dois temas, ação principal presente, recuperação com sucesso/falha, toques repetidos ignorados, reduzir movimento mostra o quadro final

---

## Phase 4: User Story 2 — Fora do ar e sem internet (P1)

**Independent Test**: [quickstart.md](quickstart.md) cenários 5 e 6.

- [X] T016 [P] [US2] `animations/server_down/…` (prévia `cupDrop`/`fall`/`zap`; 1000 bate, piscadas 1350–1970, 2010 apaga), `server_down_recover/…` (`cupUp`/`cupBack`/`signOn`; 700/750/850/920/1000, café passando a partir de 1300) e `server_down_retry_fail/…` (`signFail`/`zap`; 300/400/600/700/760/900)
- [X] T017 [P] [US2] `animations/no_internet/…` (prévia `arcOut`; 1000/1600/2200, arcos ficam apagados) e `animations/no_internet_return/…` (`arcIn`; 0/200/400/900, café passando a partir de 1250)
- [X] T018 [US2] Variante `noInternet` do `StateViewComponent` com `onNetworkBack` (dispara `no_internet_return` e depois `onRecovered`) e "Tentar novamente" disponível enquanto isso; textos nunca dizem que o servidor está "desligado" (004 FR-015)

---

## Phase 5: User Story 3 — Resultado do pagamento (P1)

**Independent Test**: [quickstart.md](quickstart.md) cenário 4.

- [X] T019 [P] [US3] `animations/payment_success/…` (prévia `fillUp` + `draw` do "certo" de leite; 1500 cheia, 1750 começa o "certo") e `animations/payment_failure/…` (prévia `smoke`; 1750 e 1950 traços do X)
- [X] T020 [US3] Componente `components/payment_result/` (ViewModel, Factory, Component) com os campos e regras de data-model.md (PaymentResultViewModel.outcome, title, message, primary, secondary, onExitTo): tela inteira, símbolo e texto só depois de coberta, sem avançar sozinha, saída contínua antes de chamar o destino
- [X] T021 [P] [US3] Testes em `packages/design_system/test/components/payment_result_test.dart`: três desfechos com os textos e botões certos, nada clicável antes do fim da entrada, não avança sozinho, destino chamado só depois da saída

---

## Phase 6: User Story 4 — Transição do login (P2)

- [X] T022 [P] [US4] `animations/coffee_steaming/…` (prévia `steam`; laço de 2800) e versão compacta para loading parcial (004)
- [X] T023 [US4] Mostrar no Sample App o loading de entrada/login em tela inteira e compacto (o uso nas cenas Launch e Login é da 004, T010 — achado A1 da análise)

---

## Phase 7: User Story 5 — Trocar animação sem mexer nas telas (P3)

**Independent Test**: [quickstart.md](quickstart.md) cenário 8.

- [X] T024 [US5] Criar `docs/ASSETS.md`: tabela de ids (arquivo, marcos, duração, quadro estático, onde é usada) e o passo a passo para trocar uma animação pelo registro (inclusive por um arquivo de animação profissional no futuro)
- [X] T025 [P] [US5] Teste em `packages/design_system/test/animations/registry_swap_test.dart`: registrar outro builder para `coffee_spilled` muda o que o `StateViewComponent` mostra sem mudar o componente

---

## Phase 8: Polish

- [X] T026 Sample App: `state_screens_page.dart` com todas as variantes, botão "Repetir", simular sucesso/falha da recuperação, simular volta da rede e alternar tema
- [X] T027 [P] Exportar os componentes e o registro em `packages/design_system/lib/design_system.dart` e documentar em `docs/DESIGN_SYSTEM.md`
- [X] T028 `flutter analyze` e `flutter test` em `packages/design_system` e na raiz; validar o [quickstart.md](quickstart.md), incluindo o cenário de desempenho (SC-004)

---

## Dependencies & Execution Order

- Setup → Foundational (T003–T009) → US1 (MVP) → US2 → US3 → US4 → US5 → Polish.
- O café passando (T009) é base: as recuperações (T011, T012, T014, T016) e a volta da internet
  (T017) usam ele; por isso fica no Foundational (achado I1 da análise).
- US2 e US3 dependem do Foundational e do `StateView` estendido (T013).
- A **004** (mesma onda) liga estes componentes às cenas e aos erros.

## Parallel Opportunities

- Cada arquivo de animação (T010–T012, T016, T017, T019, T022) é independente.
- Testes T015, T021, T025 em paralelo com a animação seguinte.

## Implementation Strategy

MVP = Foundational + US1 (erro e não encontrado). Depois US2 (fora do ar/sem internet, usados
pela 002/004), US3 (pagamento, pronto para a 007), US4 e US5.
