# Data Model: Cancelar Pedido (017, onda 5)

## Servidor — migração `013_cancellation.sql`

As colunas novas de `refunds` (kind, status, taxas retidas, chave) vêm da `012` (016), porque o
"recusado" da 016 já estorna; a `013` só acrescenta o tipo legal.

```sql
-- Políticas como documento legal (R5).
ALTER TABLE legal_documents DROP CONSTRAINT legal_documents_type_check;
ALTER TABLE legal_documents ADD CONSTRAINT legal_documents_type_check
  CHECK (type IN ('terms','privacy','credits','cancellation'));
```

O nome exato da restrição é conferido na migração (`\d legal_documents`).
`orders.cancel_reason` e `orders.cancellation_fee_percent` vêm da `012` (016).

## Contrato (1.4.0, fatia 017) — ver [contracts/cancellation-1.4.0.md](contracts/cancellation-1.4.0.md)

- `CancellationQuote { allowed, reason, refundAmount, retainedDeliveryFee, retainedCancellationFee,
  feePercent }`.
- `Refund` (schema da 016; a 017 usa os estados `available`, `requested`, `refunded`, `failed`).
- `Cancellation.refund: Refund` (o schema nasce na 016).
- `Cart.cancellationFeePercent: number`.
- `LegalType` + `cancellation`.

## Estados do reembolso

```text
processing → available → requested → refunded
                                   ↘ failed → requested (tentar de novo, mesma chave)
```

## Core

- `CancellationQuote`, `Refund`; `OrderRepository.cancellationQuote(id)`, `cancel(id)`,
  `requestRefund(id, key)`; `Cart.cancellationFeePercent`.

## Design System

- `order_cancelled` no registro de animações (research R7) e a tela inteira com os dois botões
  (reaproveita a base do `PaymentResult`).
- `ConfirmDialog` existente (`AppNavigator.confirm`) para a janela; a janela ganha as linhas de
  valores (`SummaryRow`).
