# Implementation Plan: Notificações no App (onda 5)

**Branch**: `dev` (diretório `specs/020-notificacoes`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/020-notificacoes/spec.md`

**Escopo**: última spec da **onda 5** (008 → 014-B → 016 → 017 → 018 → 019 → **020**). O servidor
cria e guarda as notificações dos eventos de 007, 015, 016, 017, 018 e 019; o app mostra a lista,
o contador e o aviso curto no topo, só dentro do app. Traz a nota da 015 (aviso do Pix). Eventos
do Painel do entregador (028), da decisão do ADM (025) e do chat (029) usam as operações de
demonstração até a onda 7. Ver research R1.

**DIVERGÊNCIA com o README (A-1)**: a spec pede um **sino na barra superior**; o README tem a aba
**"Notificações" na barra inferior**. O plano não escolhe: a cena e o contador servem às duas
opções, e a ligação final só é feita depois da resposta do dono.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

`NotificationService.emit` grava a notificação na mesma transação do evento, com título e texto
montados pelo servidor e o destino (`order_detail`, `pix`, `order_rating`, `chat`); nunca a partir
da marcação escondida do entregador. O `PixSettler` emite o aviso de 2 minutos. O app consulta o
contador a cada 5 s (`NotificationPoller`), mostra a lista (20 por vez, 30 dias, "Marcar todas
como lidas") e o `NotificationBanner` por 4 s fora da Home e da tela do assunto, esperando as
animações em tela inteira. Mesmo contrato **1.4.0** (fatia 020), que fecha a versão.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27. **Dependencies**: nenhuma nova (FR-012, sem
notificação do sistema).

**Storage**: migração `016_notifications.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "notificações 1.4.0" ([contrato](contracts/notifications-1.4.0.md), regras
1–11) contra o simulador e o servidor; ViewModel da lista; `NotificationPoller` e a regra "mostrar
o aviso curto?" (pura) com relógio falso. Robustos: onda 7.

**Target Platform**: web e Android/iOS. **Performance Goals**: aviso em até 10 s (consulta a cada
5 s); contador barato (índice parcial das não lidas).

**Constraints**: só dentro do app (FR-012); só as próprias (FR-010); nada da marcação escondida
(SC da 016); texto puro (FR-014).

**Scale/Scope**: 1 cena nova (`notifications`), Home alterada (porta e contador, A-1), 5 rotas (1 de
demonstração), 1 tabela nova, 3 componentes no DS.

## Constitution Check

*GATE*: Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I–IV | OK. Notificações no servidor; cena `notifications` com os cinco papéis; `NotificationTile`, `NotificationBanner` e `BadgeCount` com VM + Factory + Component. |
| V | OK. Criadas e guardadas pelo servidor (FR-005). |
| VI | OK. Fatia 020 do 1.4.0 antes do código. |
| VII | OK. Eventos do entregador, ADM e chat vindos das operações de demonstração, documentados. |
| VIII | OK. Portão de texto: nenhum texto do cliente nas notificações; exibição com `Text` (R7). Portão de acesso: só as da própria conta. |
| IX | OK. Regra do aviso curto pura; poller com relógio injetado. |
| X | OK. Nenhuma dependência nova. |
| Moeda | OK. Valores em R$ nos textos. |
| README | **Divergência (A-1)**: sino na barra superior (spec) × aba "Notificações" da barra inferior (README). **Perguntar ao dono** antes do implement. Depois: refletir a decisão, a lista e o aviso curto no README. |

**Resultado**: aprovado, **condicionado à resposta de A-1**.

## Project Structure

```text
specs/020-notificacoes/  plan.md, research.md (R1–R7, A-1), data-model.md, quickstart.md, contracts/notifications-1.4.0.md, tasks.md

packages/api_contract/  openapi.yaml, contract_suite.dart
packages/core/lib/src/  models (AppNotification), repositories (NotificationRepository)
packages/design_system/lib/src/components/  notification_tile/, notification_banner/, badge_count/
server/
├── migrations/016_notifications.sql
├── lib/src/notifications/notification_service.dart   # emit + textos
├── lib/src/notifications/notification_routes.dart
└── (chamadas em order_routes, pix_service/PixSettler, delivery_closing, cancel_routes, fiscal, review)
lib/app/notification_poller.dart
lib/app/app_navigator.dart                            # aviso curto por cima da tela
lib/scenes/notifications/                             # nova
lib/scenes/home/                                      # porta e contador (A-1)
```

## Ordem de implementação

1. Contrato (fatia 020) + docs + bateria falhando.
2. Servidor: migração, `NotificationService`, chamadas nos eventos, Pix de 2 min, rotas; simulador;
   bateria verde.
3. `core`: modelos e repositório.
4. DS: três componentes.
5. App: poller, cena da lista, aviso curto, porta na Home (depois de A-1); testes.
6. Docs, README, linha do tempo.

## A confirmar com o dono — RESPONDIDO em 2026-12-03

Todos os itens abaixo foram aprovados pelo dono como propostos (ver linha do tempo, ponto 68).

- **A-1**: sino na barra superior × aba "Notificações" da barra inferior (research A-1, três
  opções; proposta: a aba da barra inferior abre a lista e mostra o contador).

## Complexity Tracking

Sem violações da constitution.
