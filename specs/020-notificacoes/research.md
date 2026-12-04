# Research: Notificações no App (020, onda 5)

"R-x" = decisão técnica deste plano; "A-x" = **a confirmar com o dono**.

## R1. Escopo da onda 5 e notas cruzadas

| Item | Onda | Motivo |
|---|---|---|
| Sino/lista, aviso curto no topo, eventos de 007, 015, 016, 017, 018, 019 | 5 | dono da spec |
| (015 T026) aviso de Pix 2 minutos antes de expirar | 5 | nota cruzada da onda 4 |
| (006) sino na Home | 5 | ONDAS.md, regra 3 |
| Ausente com nova tentativa e recusado vindos do Painel do entregador (028) | 7 | na onda 5 vêm das operações de demonstração da 016; a notificação já nasce |
| Resultado da decisão do ADM (025) | 7 | idem (operação `review` da 016) |
| "Nova mensagem do entregador" (029) | 7 | o chat chega na onda 7; o tipo fica reservado no contrato |
| Som do aviso curto (012) | 8 | regra 5 |
| Testes robustos | 7 | decisão do dono |

## A-1. Sino na barra superior × aba "Notificações" da barra inferior (DIVERGÊNCIA, a confirmar)

- O **README** (tabela de telas, Home) e o ponto da onda 3 descrevem a **barra inferior com 5 abas**,
  entre elas **"Notificações"** (hoje mostra "Nenhuma notificação por enquanto."). A **spec 020**
  (FR-001) pede um **sino na barra superior da Home** com o contador. O ONDAS.md registra os dois
  ("o sino da 020 continua na onda 5").
- Opções para o dono:
  1. **A aba "Notificações" da barra inferior abre a lista e mostra o contador** (sem sino em cima);
     a spec 020 é ajustada. (Proposta: uma porta só, fiel ao README e à barra fixa.)
  2. Sino na barra superior **e** a aba, os dois abrindo a mesma lista, com o mesmo contador.
  3. Só o sino em cima; a aba sai da barra inferior (muda o README).
- **Por que a confirmar**: o README prevalece e a spec diverge; não se escolhe sozinho.
- Os artefatos abaixo chamam o ponto de entrada de **"porta das notificações"**, que funciona em
  qualquer opção.

## R2. Notificações criadas pelo servidor num só lugar

- `NotificationService.emit(userId, type, orderId, params)` chamado dentro da **mesma transação**
  do evento (aprovação, mudança de estado, cancelamento, reembolso, nota emitida, pedido recebido):
  se o evento não for gravado, a notificação também não é. Tipos:
  `order_confirmed, ready_for_pickup, out_for_delivery, at_door, delivered, payment_refunded,
  order_cancelled, courier_absent_retry, delivery_cancelled, refund_available, refund_completed,
  pix_expiring, invoice_issued, rate_order, chat_message` (o último reservado, 029).
- Título e texto montados **no servidor** a partir do tipo (tabela de FR-004), com valores em R$;
  `link: { screen: order_detail | pix | order_rating | chat, orderId }`.
- **Nunca** a partir da marcação escondida do entregador (FR-010): a emissão fica no
  `DeliveryClosing` (016), que só emite o que o cliente vê.
- "Conte como foi seu pedido" (019): emitida junto com "Pedido entregue" (no mesmo evento,
  depois dele).

## R3. Aviso do Pix (FR-009)

- O `PixSettler` (015), que já roda a cada 30 s, também procura Pix `pending` com `expires_at`
  entre agora e agora + 2 min e sem aviso (`pix_charges.expiring_notified_at` nulo), emite
  `pix_expiring` e marca. Pix pago ou expirado antes disso → sem aviso.

## R4. Atualização no app (FR-006)

- **Decision**: `GET /me/notifications/unread-count` a cada **5 s** com o app em primeiro plano e a
  sessão ativa (um `NotificationPoller` do app, criado no `AppDependencies`), mais na volta ao
  primeiro plano. Quando o número sobe, busca `GET /me/notifications?after=<último id>` para montar
  o aviso curto. Falha → mantém o último número, sem tela de erro (FR-013).
- **Alternatives considered**: SSE/WebSocket (sem necessidade com 10 s de folga); aproveitar a
  consulta do detalhamento (cobre só uma tela).

## R5. Aviso curto (FR-007)

- `NotificationBanner` do DS, mostrado pelo `AppNavigator` por cima da tela atual por 4 s, tocável.
  Não aparece: na Home (o contador já muda), na tela do mesmo assunto (o detalhamento do mesmo
  pedido; a tela do Pix do mesmo pedido) e durante animação em tela inteira (fila até o fim:
  `AppNavigator.fullScreenAnimationActive`). Várias juntas → só a mais recente com "+N".

## R6. Retenção e paginação

- Lista por cursor (`created_at DESC, id`), 20 por vez; `created_at > now() - 30 dias` na consulta;
  limpeza física das antigas pelo mesmo sweeper diário (sem pressa: elas já não aparecem).

## R7. Segurança

- Nenhum texto do cliente entra no título nem no texto (só valores e números do pedido); mesmo
  assim o app exibe sempre com `Text` (FR-014).
- Acesso: `user_id` do token em todas as consultas; marcar como lida só as próprias (`404
  notification_not_found` para as de outra conta).
