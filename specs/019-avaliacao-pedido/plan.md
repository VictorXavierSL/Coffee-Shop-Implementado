# Implementation Plan: Avaliação do Pedido e dos Cafés (onda 5)

**Branch**: `dev` (diretório `specs/019-avaliacao-pedido`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/019-avaliacao-pedido/spec.md`

**Escopo**: sexta spec da **onda 5** (008 → 014-B → 016 → 017 → 018 → **019** → 020). Cena nova
`order_rating` ("Como foi o pedido?" e os cafés, um por vez), aberta pelo "Avaliar pedido" do
detalhamento (016) e pelo "Avaliar este café" dos detalhes do café (006). Só quem recebeu o café
avalia; uma avaliação por café e uma por pedido, editáveis. Moderação (026) na onda 7. Ver research
R1.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

O servidor decide quem pode avaliar (pedido recebido com o café, research R2), grava por *upsert*
(`PUT /me/reviews/products/{id}` e `PUT /orders/{id}/rating`, idempotentes), limpa e limita o
comentário pelo `TextRules.reviewComment` (250 caracteres como o cliente vê, sem controle nem
invisíveis, R4) e devolve o selo `verifiedPurchase`, `canReview`, `myReview` e o estado do convite
no pedido. O app mostra o `RatingForm` (estrelas do DS + contador "N/250"), mantém o rascunho
numa falha e exibe todo comentário como texto puro. Mesmo contrato **1.4.0** (fatia 019).

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27. **Dependencies**: nenhuma nova (no servidor, a contagem por graphemes depende de A-2).

**Storage**: migração `015_ratings.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "avaliações 1.4.0" ([contrato](contracts/ratings-1.4.0.md), regras 1–9)
contra o simulador e o servidor; `TextRules.reviewComment` e `ReviewText` com textos maliciosos
básicos; ViewModel da avaliação. Esteira completa (FR-014): onda 7.

**Target Platform**: web e Android/iOS. **Performance Goals**: enviar em < 1 s local.

**Constraints**: só quem comprou (FR-004); avaliação do pedido nunca no cardápio (FR-007); texto
não confiável (FR-014).

**Scale/Scope**: 1 cena nova (`order_rating`), 2 alteradas (`order_detail`, `product_detail`); 2
rotas; 1 tabela nova e 1 alterada; 1 componente novo no DS.

## Constitution Check

*GATE*: Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I–IV | OK. Regras no servidor; `order_rating` com os cinco papéis; `RatingForm` com VM + Factory + Component, estrelas do DS. |
| V | OK. `canReview`, média, selo e convite vêm do servidor. |
| VI | OK. Fatia 019 do 1.4.0 antes do código. |
| VII | OK. Nenhuma simulação nova. |
| VIII | OK. **Portão de texto (FR-014)**: research R4 — SQL parametrizado, limite e limpeza no servidor, exibição como texto puro, nome do autor do servidor, lista de testes maliciosos para a esteira. Portão de acesso: só o dono do pedido; só quem comprou. |
| IX | OK. `TextRules.reviewComment` e `ReviewText` puros. |
| X | A confirmar (A-2: pacote `characters` no servidor ou contagem por `runes`). |
| Moeda | não se aplica. |
| README | **Mudanças a refletir**: avaliação do pedido e dos cafés, "só quem comprou", 250 caracteres. Nenhuma divergência. |

**Resultado**: aprovado.

## Project Structure

```text
specs/019-avaliacao-pedido/  plan.md, research.md (R1–R6, A-1), data-model.md, quickstart.md, contracts/ratings-1.4.0.md, tasks.md

packages/api_contract/  openapi.yaml, contract_suite.dart
packages/core/lib/src/  models (MyReview, OrderRatingState, RatingRequest), review_text.dart, repositories
packages/design_system/lib/src/components/rating_form/
server/
├── migrations/015_ratings.sql
├── lib/src/validation/text_rules.dart      # reviewComment
├── lib/src/reviews/review_routes.dart       # PUT produto e pedido
└── lib/src/catalog/…                        # canReview, myReview, verifiedPurchase
lib/scenes/order_rating/                      # nova
lib/scenes/order_detail/ e product_detail/   # convites
```

## Ordem de implementação

1. Contrato (fatia 019) + docs + bateria falhando.
2. Servidor: migração, `TextRules.reviewComment`, rotas, campos novos do catálogo e do pedido;
   simulador; bateria verde.
3. `core`: modelos, `ReviewText`, repositórios.
4. DS: `RatingForm`.
5. App: cena `order_rating`, convites; testes.
6. Docs, README, linha do tempo.

## A confirmar com o dono — RESPONDIDO em 2026-12-03

Todos os itens abaixo foram aprovados pelo dono como propostos (ver linha do tempo, ponto 68).

- **A-1**: pedido "entregue" com divergência escondida (016) pode ser avaliado (o cliente vê
  "Pedido entregue").
- **A-2**: o servidor **não** tem o pacote `characters` (conferido na análise da onda). Opções:
  adicionar `characters` (BSD-3, do time do Dart) para contar como o app, ou contar por pontos de
  código (`runes`) no servidor, aceitando pequena diferença com emojis compostos.

## Complexity Tracking

Sem violações da constitution.
