# Implementation Plan: Tela de Detalhamento do Pedido (onda 5)

**Branch**: `dev` (diretório `specs/016-detalhe-pedido`) | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/016-detalhe-pedido/spec.md`

**Escopo**: terceira spec da **onda 5** (008 → 014-B → **016** → 017 → 018 → 019 → 020). Cena
nova `order_detail` com as 5 barras (3 na retirada), itens do momento da compra (com cupom e
personalização), a animação da porta, "Recebi meu café", a confirmação dupla com prazos e a fila de
análise interna. As marcações do entregador e a decisão do ADM vêm de **operações de
demonstração** até a 028 e a 025 (onda 7). O botão "Chat" fica como "Chat (em breve)" até a 029
(onda 7). Ver research R1.

**Parada obrigatória**: depois de `/speckit-tasks` e `/speckit-analyze` da onda, pedir aprovação
antes de qualquer `/speckit-implement`.

## Summary

O contrato **1.4.0** acrescenta os estados `awaiting_courier`, `at_door`, `completed`,
`ready_for_pickup`, `picked_up` e `cancelled` (só acrescenta, MINOR, research R2), o
`DeliveryProgress` e o `Cancellation` no pedido, e as rotas `POST /orders/{id}/received` e
`/door-seen`. O servidor encerra o pedido pela função pura `DeliveryClosing.next` (confirmação
dupla, divergência, ausente com nova tentativa, recusado) e pelo `DeliverySweeper` (prazos de 1 h,
encurtáveis na demonstração), mantém a fila `delivery_reviews` sem nunca mostrá-la ao cliente, e
calcula o reembolso do recusado pela `RefundPolicy` (a mesma da 017). O app abre o detalhamento
pelo resultado do pagamento (nota da 007), consulta o pedido a cada 5 s, desenha as etapas pelo
`OrderStages.of` (pura) com o componente `ProgressSteps`, toca `delivery_at_door` uma vez por
pedido e leva ao mapa da 008.

## Technical Context

**Language/Version**: Dart ≥ 3.6 / Flutter ≥ 3.27.

**Primary Dependencies**: nenhuma nova.

**Storage**: migração `012_order_detail.sql` ([data-model.md](data-model.md)).

**Testing**: bateria "detalhamento 1.4.0" ([contrato](contracts/order-detail-1.4.0.md), regras
1–11) contra o simulador e o servidor; unidade de `DeliveryClosing.next` (todos os caminhos da
US5 e prazos, SC-007/SC-008) e `RefundPolicy`; `OrderStages.of` e a ViewModel com fakes; linha do
tempo de `delivery_at_door` no DS. Integração com Postgres (concorrência das duas confirmações),
maliciosos e acesso negado: onda 7.

**Target Platform**: web e Android/iOS.

**Performance Goals**: atualização em até 10 s (consulta a cada 5 s, SC-002); abrir em < 1 s
local.

**Constraints**: status só do servidor (FR-003); a marcação escondida nunca sai na resposta do
cliente (SC-008); itens e valores do momento da compra (FR-008); só bandeira e 4 dígitos (SC-006).

**Scale/Scope**: 1 cena nova (`order_detail`), 1 alterada (`payment_result`/Pix: destino do
"Acompanhar pedido"); 2 rotas novas + 4 de demonstração; 1 tabela nova e 2 alteradas; 2
componentes e 1 animação novos no DS.

## Constitution Check

*GATE: checado antes da pesquisa e de novo depois do desenho.* Constitution **2.2.0**.

| Princípio | Situação |
|---|---|
| I. Camadas | OK. Encerramento, prazos, fila e reembolso no servidor; `core` com os modelos e `OrderStages`; o DS recebe rótulos e estados prontos. |
| II. Cenas MVVM | OK. `order_detail` com os cinco papéis; textos na ViewModel (FR-019). |
| III. DS fiel à prévia 04 | OK. Grupo 4 (acompanhamento): barras, cartão da etapa, `coffee_pass` com a motinha. A lista de itens usa os tokens do DS (a prévia não a mostra). |
| IV. Componentes | OK. `ProgressSteps`, `OrderItemTile` com VM + Factory + Component; `delivery_at_door` no registro de animações (003 FR-005). |
| V. Servidor como única fonte | OK. Status, confirmações, prazos e "porta vista" no servidor. |
| VI. Contrato primeiro | OK. Fatia 016 do 1.4.0 antes do código; só acrescenta estados (R2). |
| VII. Simulações documentadas | OK. Marcações do entregador, decisão do ADM e varredura dos prazos como **operações de demonstração**, documentadas em `docs/SIMULACOES.md` com como serão trocadas (028, 025). |
| VIII. Segurança | OK. Portão de texto: research R9 (nenhuma entrada de texto nova; exibição como texto puro). Portão de acesso: só o dono; demonstração só com o modo ligado; marcação escondida nunca exposta. |
| IX. Testabilidade | OK. `DeliveryClosing.next`, `RefundPolicy` e `OrderStages.of` puras; relógio injetado no sweeper. |
| X. Dependências mínimas | OK. Nenhuma nova. |
| Moeda, Palmas | OK. Valores em R$. |
| README prevalece | **Mudanças a refletir no README**: tela de detalhamento (lista de telas), "Acompanhar pedido" leva ao detalhamento e dele ao mapa, operações de demonstração do entregador, prazo encurtável. Nenhuma divergência. |

**Resultado**: aprovado, sem exceções.

## Project Structure

### Documentation (this feature)

```text
specs/016-detalhe-pedido/
├── spec.md
├── plan.md
├── research.md          # R1–R10, A-1
├── data-model.md        # migração 012_order_detail, estados, modelos
├── quickstart.md
├── contracts/
│   └── order-detail-1.4.0.md
└── tasks.md
```

### Source Code (repository root)

```text
packages/api_contract/  openapi.yaml (estados, DeliveryProgress, Cancellation, rotas), contract_suite.dart
packages/core/lib/src/  models (OrderStatus, DeliveryProgress, Cancellation, OrderItem), order_stages.dart, repositories
packages/design_system/lib/src/  components/progress_steps/, components/order_item_tile/, animations (delivery_at_door)
server/
├── migrations/012_order_detail.sql
├── lib/src/orders/order_status.dart        # cadeias novas (R2)
├── lib/src/orders/delivery_closing.dart    # DeliveryClosing.next (pura)
├── lib/src/orders/delivery_sweeper.dart    # prazos (como o PixSettler)
├── lib/src/orders/refund_policy.dart       # RefundPolicy.compute (pura, usada pela 017)
├── lib/src/orders/order_routes.dart        # GET 1.4.0, received, door-seen, itens com ml/foto
└── lib/src/demo/demo_routes.dart           # courier, review, sweep, advance novo
lib/scenes/order_detail/                     # nova
lib/scenes/payment_result/ e pix_payment/    # "Acompanhar pedido" → order_detail
lib/scenes/order_tracking/                   # vira o mapa (008), aberto pelo detalhamento
```

## Ordem de implementação (para o `/speckit-tasks`)

1. Contrato (fatia 016) + docs + bateria falhando.
2. Servidor: migração, estados, `DeliveryClosing`, `RefundPolicy`, sweeper, rotas, demonstração;
   simulador; bateria verde nos dois.
3. `core`: modelos, `OrderStages`, repositório.
4. DS: `ProgressSteps`, `OrderItemTile`, `delivery_at_door`, Sample App.
5. App: cena `order_detail`, destinos do "Acompanhar pedido", testes.
6. Docs, README, linha do tempo.

## A confirmar com o dono — RESPONDIDO em 2026-12-03

Todos os itens abaixo foram aprovados pelo dono como propostos (ver linha do tempo, ponto 68).

- **A-1**: cupom de pedido cancelado depois do pagamento volta para a carteira (se ainda no prazo),
  e o reembolso é calculado sobre o valor **pago** dos produtos (já com o desconto).

## Complexity Tracking

Sem violações da constitution.
