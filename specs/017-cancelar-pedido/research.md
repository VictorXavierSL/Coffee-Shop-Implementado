# Research: Cancelar Pedido (017, onda 5)

"R-x" = decisão técnica deste plano; "A-x" = **a confirmar com o dono**.

## R1. Escopo da onda 5 e notas cruzadas

| Item | Onda | Motivo |
|---|---|---|
| Botão, janela de confirmação, `order_cancelled`, reembolso em dois passos, aviso no pedido, políticas | 5 | dono da spec |
| (007 T039) aviso de cancelamento e link de políticas acima de "Fazer pedido" | 5 | nota cruzada adiada da onda 4 (FR-010) |
| (016 FR-030) botão no detalhamento e link de "Pedido recusado" | 5 | mesma onda |
| (018 FR-017) nota cancelada e comprovante "CANCELADO" | 5 | planejado na 018, logo depois (evento `OrderCancelled` chama o emissor) |
| (022-A T026) devolução do cupom | 5 | **A-1 da 016** |
| FR-006a taxa configurável pelo ADM (025) | 7 | na onda 5, `settings.cancellation_fee_percent` (padrão 10%) gravado no pedido (016 data-model) |
| Status "Cancelado" no histórico do perfil (010) | 6 | o histórico chega na onda 6; o modelo já traz o estado |
| Som triste sincronizado (012) | 8 | regra 5; a linha do tempo nasce agora |
| Testes robustos (repetição concorrente, maliciosos, acesso negado) | 7 | decisão do dono |

## R2. Valores: uma prévia e o cancelamento, os dois do servidor

- `GET /orders/{id}/cancellation` devolve a **prévia** (`allowed`, `refundAmount`,
  `retainedDeliveryFee`, `retainedCancellationFee`, `feePercent`, `reason` se não permitido) para a
  janela de confirmação (FR-002, FR-003). Nada é gravado.
- `POST /orders/{id}/cancel` recalcula pela etapa **no momento do pedido** (`FOR UPDATE`) com a
  `RefundPolicy` da 016 e grava. Se a etapa mudou entre a prévia e o "Sim, cancelar" para uma que
  não permite → `409 cancel_not_allowed` com "Seu pedido já saiu para entrega e não pode mais ser
  cancelado." (FR-013). Se mudou de "Pedido confirmado" para "Preparação", vale o valor novo e a
  resposta traz o valor aplicado (o app mostra o valor final na tela do pedido).
- Base do cálculo: valor **pago** pelos produtos (subtotal − cupom, 022-A), conforme A-1 da 016.

## R3. Idempotência (FR-014, FR-008)

- `POST /orders/{id}/cancel`: o próprio estado garante (já cancelado pelo cliente → devolve o mesmo
  pedido, `200`). Toque duplo e rede instável não cancelam duas vezes.
- `POST /orders/{id}/refund` exige `Idempotency-Key` (como o `POST /orders`): mesma chave → mesma
  resposta; chave diferente com o reembolso já pedido → devolve o estado atual, sem segundo estorno
  (a tabela `refunds` tem um por tentativa de pagamento).

## R4. Dois passos do banco simulado

- Cancelar → `refund.status = processing` ("Processando o cancelamento…"); o `CancellationSettler`
  (mesmo desenho do `PixSettler`, espera de `PAYMENT_DELAY_MS`) confirma com o banco simulado e
  passa a `available` ("Solicitar reembolso de R$ X", FR-007).
- "Solicitar reembolso" → `requested`; o `PaymentGateway.refund(attemptId, amount)` (007, agora com
  valor parcial) → `refunded` ("Reembolsado: R$ X") ou `failed` (mostra "Tentar de novo").
- Pix: o `PixGateway` ganha o mesmo `refund` (devolução simulada para a mesma chave).
- A tabela `refunds` ganha `kind` (`payment_failure` da 007 ou `cancellation`) e `status`; o motivo
  `cancellation` entra no `CHECK`.

## R5. Políticas de cancelamento e reembolso (FR-011)

- Novo tipo de documento legal **`cancellation`** no sistema da 021-A (`/legal/{type}`, versão e
  data, texto puro com subtítulos e itens), com a etiqueta "Demonstração". **Não** exige aceite
  (não entra na barreira de termos).
- O texto mostra a taxa **configurada** (FR-006a): o servidor troca `{{taxa}}` pelo valor atual
  ao servir, e o texto lista a tabela de FR-006, a forma de reembolso e os cancelamentos pelo
  entregador (016).
- O app abre a cena `legal_document` existente.

## R6. Aviso no pedido (FR-010)

- `Cart` ganha `cancellationFeePercent` (número); a ViewModel do pedido monta o aviso: entrega →
  "Se cancelar, a taxa de entrega não é devolvida e, depois que o preparo começar, ficam retidos
  10% dos produtos."; retirada → só a segunda parte; mais o link "Políticas de cancelamento e
  reembolso".

## R7. Animação `order_cancelled`

- Nova entrada no registro de animações: xícara com carinha triste que tomba devagar e derrama
  (sem a queda do `coffee_spilled`). Linha do tempo proposta (012 FR-014, ajustável com o som):
  `appears` 0, `tips` 600, `spill_starts` 900, `puddle_full` 1800, `message` 2000 ms. Tela inteira
  com "Pedido cancelado com sucesso." e os botões "Ver pedido" e "Voltar ao cardápio" (este usa o
  `AppNavigator.backToMenu` da correção do ponto 66).

## R8. Segurança

- Nenhum texto novo do cliente (só ids e a chave de idempotência, validada como UUID).
- Acesso: só o dono cancela, consulta a prévia e pede o reembolso (`404 order_not_found`).
- Testes maliciosos e acesso negado: onda 7.
