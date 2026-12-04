# Implementation Plan: Cancelar Pedido (onda 5)

**Branch**: `dev` (diretório `specs/017-cancelar-pedido`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/017-cancelar-pedido/spec.md`

**Escopo**: quarta spec da **onda 5** (008 → 014-B → 016 → **017** → 018 → 019 → 020).
Acrescenta à cena `order_detail` (016) o "Cancelar pedido" com a janela de valores, a animação
`order_cancelled` e o reembolso em dois passos; acrescenta ao pedido (007) o aviso das regras e o
link das políticas (nota adiada da onda 4); e serve as políticas como documento legal (021-A). A
taxa configurável pelo ADM (025) fica para a onda 7, com o valor em `settings` agora. Ver
research R1.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

O servidor decide se o pedido pode ser cancelado pela etapa no momento da chamada e calcula os
valores pela `RefundPolicy` da 016 (100% dos produtos antes do preparo, 90% depois; taxa de
entrega nunca volta). A janela de confirmação mostra a **prévia** (`GET /orders/{id}/cancellation`)
e o "Sim, cancelar" chama `POST /orders/{id}/cancel` (idempotente pelo estado). O
`CancellationSettler` confirma com o banco simulado (`processing → available`) e o cliente toca em
"Solicitar reembolso de R$ X" (`POST /orders/{id}/refund` com `Idempotency-Key`), que usa o estorno
da 007 com valor parcial (cartão e Pix). As políticas viram o documento legal `cancellation`, com a
taxa configurada no texto. Mesmo contrato **1.4.0** (fatia 017).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27. **Dependencies**: nenhuma nova.

**Storage**: migração `013_cancellation.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "cancelamento 1.4.0" ([contrato](contracts/cancellation-1.4.0.md), regras
1–10) contra o simulador e o servidor; `RefundPolicy` (016) com a tabela inteira de FR-006;
ViewModels do detalhamento (cancelar, reembolso) e do pedido (aviso); linha do tempo de
`order_cancelled`. Robustos: onda 7.

**Target Platform**: web e Android/iOS. **Performance Goals**: cancelar em < 1 s local; banco
simulado em 1–3 s.

**Constraints**: o app nunca calcula o reembolso (FR-003); zero estornos duplicados (FR-008,
FR-014); cancelamento pelo cliente fora da fila de análise (FR-015).

**Scale/Scope**: 2 cenas alteradas (`order_detail`, `order`), 3 rotas + 1 de demonstração, 2
tabelas alteradas, 1 animação nova.

## Constitution Check

*GATE*: Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I–IV | OK. Regras e valores no servidor; a janela e a animação na cena `order_detail` (cinco papéis); `order_cancelled` no registro do DS. |
| V | OK. Prévia, cancelamento, reembolso e políticas vêm do servidor. |
| VI | OK. Fatia 017 do 1.4.0 antes do código. |
| VII | OK. Banco simulado no cancelamento e no reembolso documentado em `docs/SIMULACOES.md` (como trocar: o mesmo `PaymentGateway`). |
| VIII | OK. Portão de texto: nenhum texto novo do cliente (research R8). Portão de acesso: só o dono. |
| IX | OK. `RefundPolicy` pura; settler com relógio injetado. |
| X | OK. Nenhuma dependência nova. |
| Moeda | OK. Valores em R$. |
| README | **Mudanças a refletir**: cancelar pedido, regras e taxas, reembolso, políticas, aviso no pedido. Nenhuma divergência. |

**Resultado**: aprovado, sem exceções.

## Project Structure

```text
specs/017-cancelar-pedido/  plan.md, research.md (R1–R8), data-model.md, quickstart.md, contracts/cancellation-1.4.0.md, tasks.md

packages/api_contract/  openapi.yaml (CancellationQuote, Refund, Cart.cancellationFeePercent, rotas), contract_suite.dart
packages/core/lib/src/  models, repositories (cancel, quote, refund)
packages/design_system/lib/src/animations/  order_cancelled
server/
├── migrations/013_cancellation.sql
├── lib/src/orders/cancel_routes.dart          # cancellation, cancel, refund
├── lib/src/orders/cancellation_settler.dart   # processing → available
├── lib/src/payments/payment_gateway.dart      # refund com valor (parcial)
├── lib/src/payments/pix_gateway.dart          # refund do Pix
├── lib/src/legal/…                            # tipo cancellation, {{taxa}}
└── lib/src/seed/seed_base.dart                # texto das políticas
lib/scenes/order_detail/   # botão, janela, animação, reembolso
lib/scenes/order/          # aviso e link (FR-010)
```

## Ordem de implementação

1. Contrato (fatia 017) + docs + bateria falhando.
2. Servidor: migração, políticas no seed, rotas, settler, refund parcial (cartão e Pix);
   simulador; bateria verde.
3. `core`: modelos e repositório.
4. DS: `order_cancelled`.
5. App: detalhamento (cancelar e reembolso) e pedido (aviso); testes.
6. Docs, README, linha do tempo.

## A confirmar com o dono — RESPONDIDO em 2026-12-03

Todos os itens abaixo foram aprovados pelo dono como propostos (ver linha do tempo, ponto 68).

- A-1 da 016 (cupom volta à carteira no cancelamento; reembolso sobre o valor pago).

## Complexity Tracking

Sem violações da constitution.
