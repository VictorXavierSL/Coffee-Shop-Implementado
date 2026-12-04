# Research: Tela de Detalhamento do Pedido (016, onda 5)

"R-x" = decisão técnica deste plano; "A-x" = **a confirmar com o dono** antes do implement.

## R1. Escopo da onda 5 e notas cruzadas (ONDAS.md, regras 3 e 7)

| Item | Onda | Motivo |
|---|---|---|
| 5 barras (3 na retirada), itens, resumo, porta, "Recebi meu café", confirmação dupla, prazos, fila de análise | 5 | dono da spec |
| (007 T039) "Acompanhar pedido" do resultado do pagamento → **detalhamento** (não mais o mapa) | 5 | nota cruzada adiada da onda 4 |
| (022-A T026) código do cupom no desconto | 5 | regra 3 |
| (023 T024) resumo da personalização em cada item | 5 | regra 3 (os dados já são gravados desde a 023) |
| FR-013 "Acompanhar pedido" → mapa da 008 | 5 | mesma onda |
| FR-030 cancelar (017), FR-031 comprovante e nota (018), FR-032 avaliar (019) | 5 | planejados nas próprias specs, logo depois; esta spec deixa o lugar na tela |
| FR-014 botão "Chat" | **7** (029) | na onda 5 fica o botão **"Chat (em breve)" desativado** com "O chat abre quando o pedido sair para entrega." (espaço reservado da versão original) |
| Marcações do entregador pelo Painel (028) e decisão do ADM na fila (025) | **7** | na onda 5 elas vêm das **operações de demonstração** do servidor (FR-022) |
| Taxa de cancelamento configurável pelo ADM (FR-027a, 025) | 7 | na onda 5, valor em `settings` (padrão 10%), lido pela mesma regra da 017 |
| Sons (buzininha, ronco) | 8 | regra 5; a linha do tempo nasce agora |
| Abertura pelo histórico do perfil (010, US6) | 6 | a tela já trata pedidos encerrados; o acesso pelo histórico chega com a 010 |
| Testes robustos | 7 | decisão do dono |

## R2. Estados do pedido: só acrescentar (MINOR)

- **Decision**: manter os valores existentes e acrescentar os novos, para a 1.4.0 continuar
  compatível:

| Valor | Etapa na tela | Novo? |
|---|---|---|
| `placed` | 1 Pedido confirmado | não |
| `preparing` | 2 Preparação | não |
| `awaiting_courier` | 3 Aguardando entregador | **sim** |
| `on_the_way` | 4 Saiu para entrega | não |
| `at_door` | 5 Estamos na porta | **sim** |
| `delivered` | encerrado para o cliente ("Pedido entregue"); falta a outra confirmação | não (muda o sentido: antes era o fim) |
| `completed` | concluído (os dois, ou por prazo) | **sim** |
| `ready_for_pickup` | 3 Pronto para retirada | **sim** |
| `picked_up` | "Pedido retirado" | **sim** |
| `cancelled` | cancelado (motivo em `cancellation`) | **sim** |
| `awaiting_payment`, `not_paid` | da 1.3.0 | não |

- O cliente nunca recebe um estado que revele a divergência (FR-025, SC-008): a fila de análise é
  interna (`delivery_reviews`), e o `status` do cliente continua `delivered`.
- Cadeia de avanço da demonstração (`POST /demo/orders/{id}/advance`): entrega `placed →
  preparing → awaiting_courier → on_the_way → at_door`; retirada `placed → preparing →
  ready_for_pickup → picked_up`. Depois de `at_door`, o avanço não faz nada (o encerramento é pelas
  confirmações ou prazos).
- **Alternatives considered**: renomear para `confirmed`/`out_for_delivery` (MAJOR, quebra o app
  e a bateria das ondas anteriores sem ganho).

## R3. Encerramento e prazos (FR-021 a FR-028)

- Colunas em `orders`: `customer_confirmed_at`, `courier_mark` (`delivered|absent|refused`),
  `courier_marked_at`, `at_door_at`, `closed_by` (`both|customer_timeout|courier_timeout|
  door_timeout|cancelled`), `door_seen_at`.
- Regras (função pura `DeliveryClosing.next(order, now, timeout)`, testada):
  - cliente confirma em `at_door` → `delivered`; entregador já tinha marcado `delivered` →
    `completed` (`both`).
  - entregador marca `delivered` em `at_door` → `delivered`; cliente já tinha confirmado →
    `completed`.
  - só o cliente confirmou e passou o prazo → `completed` (`customer_timeout`); só o entregador
    → `completed` (`courier_timeout`); ninguém em `at_door` por mais que o prazo → `delivered` e
    depois `completed` (`door_timeout`).
  - entregador marca `absent` **sem** confirmação do cliente → continua `at_door` com
    `courier_mark = absent` (cliente vê "O entregador não encontrou você no endereço. Ele vai
    tentar de novo em breve.") e entra na fila (prioridade 2).
  - entregador marca `absent` **com** confirmação do cliente → divergência (prioridade 1); o
    cliente continua vendo `delivered`.
  - entregador marca `refused` → `cancelled` (motivo `refused`), reembolso pela regra "depois do
    preparo" (R6) e fila (prioridade 2, só registro).
  - "aguardando confirmação" (prioridade 3): pedido `delivered` só com uma confirmação.
- Duas confirmações ao mesmo tempo: `SELECT … FOR UPDATE` no pedido; fica `completed` uma vez.
- **Prazo**: `DELIVERY_CONFIRM_TIMEOUT_MIN` (padrão **60**); no modo de demonstração pode ser
  encurtado (ex.: 2) para testar. Aplicado pelo `DeliverySweeper` a cada 30 s (como o
  `PixSettler`) e também na leitura do pedido.

## R4. Decisão do ADM na fila, antes da 025

- Operação de demonstração `POST /demo/orders/{id}/review` com `decision: retry | cancel |
  cancel_full_refund`: `retry` volta o pedido a `on_the_way` (nova tentativa, FR-026), `cancel`
  cancela com o motivo `absent` e o reembolso "depois do preparo", `cancel_full_refund` devolve
  tudo. A 025 (onda 7) troca a operação de demonstração pela tela do ADM, com as mesmas regras.

## R5. Atualização da tela (FR-005)

- **Decision**: consulta `GET /orders/{id}` a cada **5 s** com a tela aberta (e no retorno do
  mapa); para ao sair, ao encerrar o pedido ou com o app em segundo plano. Falha numa atualização
  com a tela aberta → mantém o último status e mostra "Não foi possível atualizar agora." (FR-018).
- **Alternatives considered**: WebSocket/SSE (dependência e complexidade sem necessidade com 10 s
  de folga).

## R6. Reembolso quando o entregador cancela (FR-027a)

- O cálculo é **o mesmo da 017** ("depois do preparo": produtos − taxa de cancelamento; taxa de
  entrega retida). Fica numa função pura `RefundPolicy.compute(order, stage, rates)` no servidor,
  criada aqui (primeiro uso) e usada pela 017. A taxa vem de `settings.cancellation_fee_percent`
  (padrão 10%) guardada no pedido no momento da compra (`orders.cancellation_fee_percent`),
  como pede a 017 FR-006a.
- O reembolso segue os **dois passos da 017** (`processing → available →` "Solicitar reembolso" `→
  refunded`): a 016 só grava o registro em `refunds` com `status = processing`; o estorno com valor
  parcial (`PaymentGateway.refund`) entra com a 017. Por isso as colunas novas de `refunds` estão na
  migração `012` (análise da onda).
- (022-A) Cupom de pedido cancelado: **volta para a carteira** se o cancelamento acontece antes de
  `on_the_way`? → ver A-1.

## A-1. Cupom em pedido cancelado depois do pagamento — a confirmar

- Hoje (022-A) o cupom é **consumido** na aprovação do pagamento; recusado, estornado ou Pix
  expirado o devolvem. A 022 FR-008 fala da devolução no cancelamento (nota adiada para esta
  onda). **Proposta**: cancelamento pelo cliente (017) ou pelo entregador/ADM devolve o cupom à
  carteira se ele ainda estiver no prazo; reembolso calculado sobre o valor **pago** dos produtos
  (já com o desconto).
- **Por que a confirmar**: regra de negócio com efeito no dinheiro devolvido.

## R7. Animação da porta (`delivery_at_door`)

- Nova entrada no registro de animações do DS, sobre o `coffee_pass`, com a motinha desenhada em
  `CustomPainter` andando sobre a onda. Linha do tempo (spec, 012 FR-014): `pass_starts` 0,
  `horn_1` 750, `horn_2` 950, `revealed` 1900 ms. Com "reduzir movimento", esmaecer até a mensagem.
- "Já vista" é do **servidor** (`POST /orders/{id}/door-seen`, idempotente): vale entre aparelhos
  e conta como vista se o cliente sair no meio (edge case). O app chama no início da animação.
- O painel lateral do carrinho fica escondido durante a animação (edge case).

## R8. Itens e resumo do momento da compra (FR-007, FR-008)

- O pedido já grava os itens com preço, `customization_summary` (023) e `extras_total`; o resumo
  ganha `summary.coupon` (022-A). Esta spec só acrescenta ao `OrderItem` do contrato: `sizeMl`,
  `imageUrl` e `customizationSummary` gravados na hora da compra (produto que saiu do cardápio
  continua listado, FR-008). Pedidos antigos sem esses campos: `sizeMl` pelo tamanho padrão e sem
  resumo.

## R9. Segurança (constitution 1.5.0 e 1.6.0)

- Entrada de texto nova: nenhuma (os botões mandam só o id). Os textos exibidos (nome, observação
  da 023, endereço) vêm do servidor e são mostrados **como texto puro** (`Text`), nunca como
  marcação.
- Acesso: `GET /orders/{id}`, `/received` e `/door-seen` só para o dono (`404 order_not_found`
  para os demais); as operações de demonstração só com o modo de demonstração ligado (como as
  da onda 1). A marcação do entregador escondida (FR-025) nunca sai na resposta do cliente.
- Testes maliciosos e de acesso negado: onda 7.

## R10. Por onde se chega à tela na onda 5

- Resultado do pagamento aprovado (cartão e Pix): "Acompanhar pedido" → detalhamento (007 T039).
- Notificações (020, mesma onda): tocar leva ao detalhamento.
- Histórico do perfil (010): onda 6.
- A cena `order_tracking` vira só o **mapa** (008), aberta pelo "Acompanhar pedido" do
  detalhamento.
