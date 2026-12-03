# Implementation Plan: Telas de Estado e Animações Substituíveis (onda 1)

**Branch**: `dev` (diretório `specs/003-telas-estado-animacoes`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/003-telas-estado-animacoes/spec.md`

**Escopo (onda 1)**: todas as telas e animações da 003, **menos** as de notas cruzadas de ondas
mais tarde (`order_cancelled` e `delivery_at_door` na onda 5; `account_review` e
`account_blocked` na onda 7), que reutilizam a base daqui. As telas de pagamento ficam prontas
como componentes e são ligadas ao pagamento real na 007 (onda 4).

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes
do implement.

## Summary

Estender o `StateView` do Design System e criar `PaymentResultView` e `CoffeePassTransition`,
com 14 animações em **Flutter puro** (`CustomPainter` + `AnimationController`), desenhadas a
partir do visual testado na prévia `/visual-nao-implementado-04` (decisão do dono), com cores
dos tokens, temas claro/escuro, marcos em ms iguais à 012 FR-014, versão estática para reduzir
movimento e um registro por identificador que permite trocar qualquer animação sem tocar em
cenas.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27

**Primary Dependencies**: só o Flutter (sem pacote novo); `google_fonts` já existente no DS.

**Storage**: N/A

**Testing**: `flutter test` em `packages/design_system` (widget tests) e no app.

**Target Platform**: Android, iOS e web.

**Project Type**: app móvel (Design System + app).

**Performance Goals**: 60 fps nas animações nos aparelhos de teste (SC-004); nada de
`setState` por quadro fora do `CustomPainter` (`repaint: animation`).

**Constraints**: princípio III (sem cor hexadecimal nos componentes); princípio IV (ViewModel +
Factory + Component, Sample App); princípio X (sem pacote).

**Scale/Scope**: 14 animações, 3 componentes (StateView estendido, PaymentResultView,
CoffeePassTransition), 1 registro, `docs/ASSETS.md`.

## Constitution Check

*GATE* — constitution 1.7.1

| Princípio | Situação | Como |
|---|---|---|
| I Camadas | ✅ | Tudo no Design System; nada de modelo de domínio (recebe textos prontos). |
| II Cenas MVVM | ✅ | Telas de estado acionadas pela ViewModel (textos e `onRetry` vêm dela). |
| III Tokens | ✅ | Cores da prévia viram papéis de `context.colors`; se faltar um papel (ex.: vermelho da fumaça, branco do leite), ele é **acrescentado aos tokens** nos dois temas, nunca hexadecimal no componente. |
| IV Componentes | ✅ | `StateView` estendido, `PaymentResultView` e `CoffeePassTransition` com ViewModel + Factory + Component, exportados e no Sample App. |
| V–VII | ✅ N/A | Sem dados de negócio; pagamento só ligado na 007. |
| VIII Segurança | ✅ | Textos exibidos sempre como texto (`Text`), sem interpretação. Portão 1.5.0: **nenhum campo de entrada** nesta spec. |
| IX Testabilidade | ✅ | Widget tests do DS; ViewModels das cenas seguem testáveis com fakes. |
| X Dependências | ✅ | Nenhuma dependência nova; animações e imagens em local separado e identificado (`lib/src/animations/<id>/`, catálogo em `docs/ASSETS.md`). |

**Portão de acesso (1.6.0)**: N/A (sem rotas).

**Re-check pós-design**: ✅.

## Project Structure

### Documentation (this feature)

```text
specs/003-telas-estado-animacoes/
├── plan.md · research.md · data-model.md · quickstart.md
└── tasks.md
```

(Sem `contracts/`: a interface pública é a dos componentes, descrita no data-model.)

### Source Code

```text
packages/design_system/lib/src/
├── foundations/app_color_tokens.dart     # papéis novos se preciso (fumaça, leite, letreiro)
├── animations/
│   ├── animation_timeline.dart           # AnimationTimeline + marcos (012 FR-014)
│   ├── state_animation_id.dart
│   ├── state_animation_registry.dart     # id → builder; fallback estático
│   ├── state_animation_view.dart         # toca uma vez / laço / reduzir movimento
│   ├── common/                           # pintores reutilizados: xícara, líquido ondulado, gotas, vapor
│   └── <id>/<id>.dart                    # um arquivo por animação (14)
└── components/
    ├── state_view/                       # estendido (kinds, animationId, compact, onRetry)
    ├── payment_result/                   # NOVO (view_model, factory, component)
    └── coffee_pass/                      # NOVO (view_model, factory, component)
packages/design_system/example/lib/pages/state_screens_page.dart   # Sample App
packages/design_system/test/              # widget tests
docs/ASSETS.md                            # NOVO — catálogo e como trocar
docs/DESIGN_SYSTEM.md                     # componentes novos
```

**Structure Decision**: tudo no `packages/design_system`, no padrão de componentes existente;
animações num diretório próprio por identificador.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Registro de animações por id | Trocar animação sem mexer em cenas (US5, SC-002) | Instanciar a animação direto no componente obrigaria editar componentes/cenas a cada troca. |
