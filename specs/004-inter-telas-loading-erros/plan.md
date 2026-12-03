# Implementation Plan: Inter Telas — Loading e Erros Previstos (onda 1)

**Branch**: `dev` (diretório `specs/004-inter-telas-loading-erros`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/004-inter-telas-loading-erros/spec.md`

**Escopo (onda 1)**: o mecanismo completo (loading com 300/600 ms e 10 s, catálogo,
prioridade, não empilhar, recuperação animada, sem internet × fora do ar) e as linhas da onda 1
(fluxos atuais e códigos do contrato 1.0.0). As linhas (005)…(030) do catálogo entram nas
ondas delas, só acrescentando entradas.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze`, pedir aprovação antes
do implement.

## Summary

Centralizar no app (`lib/app/inter_screens/`) o "onde e quando" das inter telas: textos num só
lugar, catálogo código → inter tela, um mixin para os ViewModels que aplica os tempos do loading,
a prioridade e a repetição da última ação, e a classificação sem internet × fora do ar **sem
pacote** (decisão do dono), com a volta da rede detectada pelo `GET /health` em intervalos espaçados com variação (3 s, 6 s,
12 s, depois 15 s; ±20 % — research B3 e B8). As seis
cenas atuais passam a usar o café fumegante e as telas de estado da 003, substituindo o estado
simples "Servidor fora do ar" deixado pela 002.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27

**Primary Dependencies**: nenhuma nova (usa `core` da 001/002 e o Design System da 003;
`dart:js_interop` do SDK para `navigator.onLine` na web).

**Storage**: N/A

**Testing**: `flutter test` na raiz (`test/app/inter_screens/` e `test/scenes/`), relógio falso.

**Target Platform**: Android, iOS, web.

**Project Type**: app móvel.

**Performance Goals**: loading nunca pisca (< 300 ms sem loading); aviso de fora do ar ≤ 10 s
(002 SC-005); volta da rede percebida em ≤ 3 s nos primeiros segundos e em até ~18 s depois de uma queda longa
(ou na hora, no web, pelo evento `online`, e no "Tentar novamente"); ~~≤ 3 s sempre~~ (research B3).

**Constraints**: princípio II (texto vem da ViewModel); princípio X (sem pacote de
conectividade).

**Scale/Scope**: 6 cenas, 8 fluxos de loading, ~20 códigos/situações na onda 1.

## Constitution Check

*GATE* — constitution 1.7.1

| Princípio | Situação | Como |
|---|---|---|
| I Camadas | ✅ | Catálogo e textos no app; classificação de rede no `core`; visual no DS. |
| II Cenas MVVM | ✅ | ViewModels expõem o estado de inter tela; Views só desenham pelo `StateViewFactory`; Coordinators navegam (ir ao login, ao início, ao cardápio). |
| III/IV | ✅ | Só componentes da 003 via Factory. |
| V Servidor | ✅ | Nenhum dado de negócio no app; erros vêm do contrato. |
| VI Contrato | ✅ | Toda entrada do catálogo usa códigos do `openapi.yaml`; teste confere que nenhum código ficou de fora (FR-006). |
| VIII Segurança | ✅ | Nenhum texto técnico ao cliente (FR-007); `message` do servidor não é exibida crua nas telas inteiras (usa o catálogo). Portão 1.5.0: **nenhum campo de entrada novo**. |
| IX Testabilidade | ✅ | `LoadingGate`, catálogo e mixin testáveis com relógio falso e fakes. |
| X Dependências | ✅ | Sem `connectivity_plus` (decisão do dono); limitação registrada (research B3). |

**Portão de acesso (1.6.0)**: N/A (sem rota nova; o `401` só leva ao login).

**Re-check pós-design**: ✅.

## Project Structure

```text
specs/004-inter-telas-loading-erros/
├── plan.md · research.md · data-model.md · quickstart.md
└── tasks.md

lib/app/inter_screens/
├── inter_screen_texts.dart      # todos os textos (FR-012)
├── error_catalog.dart           # código → InterScreenSpec (FR-005, FR-006)
├── loading_gate.dart            # 300/600 ms (FR-003)
├── inter_screen_priority.dart   # FR-008
├── inter_screen_controller.dart # mixin dos ViewModels: runBlocking, retry, prioridade, health polling
└── inter_screen_host.dart       # widget que mostra a inter tela atual pelo StateViewFactory
packages/core/lib/src/api/
├── http_api_client.dart         # classifica sem internet × fora do ar (B3)
└── network_status_web.dart      # navigator.onLine (web, dart:js_interop) + stub nas outras
lib/scenes/{launch,login,home,product_detail,order,order_tracking}/   # passam a usar o mixin
test/app/inter_screens/          # testes do mecanismo
docs/INTER_TELAS.md              # catálogo documentado (FR-013), citado no README e no docs/API.md
```

**Structure Decision**: mecanismo no app (`lib/app/inter_screens/`), por ser "onde e quando"
(decisão de divisão 003/004), reaproveitado por todas as cenas.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Mixin compartilhado pelos ViewModels | Mesmas regras de loading/erro/prioridade em todas as cenas (SC-002, SC-006) | Repetir em cada ViewModel gera divergência, que é o problema que a spec quer resolver. |
| Arquivo condicional `network_status_web.dart` | Saber se o navegador está offline sem pacote | `connectivity_plus` foi recusado pelo dono (princípio X). |
