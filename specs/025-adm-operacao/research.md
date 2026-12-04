# Research — 025 (Painel de ADM, operação)

- **R1 — Arquivar em vez de excluir.** `products.status` (`active`, `unavailable`, `archived`);
  `is_available` vira derivado (`status = 'active'`). `DELETE` só quando o produto nunca foi
  vendido (sem `order_items`); senão `409 product_sold`, e o app oferece "Arquivar".
- **R2 — Preço vale para o novo.** Carrinho reprecifica na leitura (já era assim, 007); o pedido
  guarda `unit_price` e agora `unit_cost` e `extras_cost`.
- **R3 — Compatibilidade.** Tabelas `coupon_categories` e `coupon_sizes` ao lado da
  `coupon_products` (022). Um item participa se atende a cada grupo marcado; grupo vazio = sem
  restrição. `CouponService.eligible(line)` passa a usar os três grupos.
- **R4 — Cupom usado travado.** Se alguma `account_coupons` do cupom tem `uses > 0` (pedido aprovado): só
  `ends_at` (encurtar) e textos; o resto → `409 coupon_locked`.
- **R5 — Taxas.** `PUT /admin/fees` grava as chaves de `settings` numa transação, confere a senha
  (`X-Admin-Password`) e registra a auditoria com o antes e o depois. O cálculo da 008 já lê
  `settings` a cada cotação; o pedido já guarda a taxa cobrada e o percentual de cancelamento.
- **R6 — Primeira decisão vale.** `UPDATE delivery_reviews SET decided_at … WHERE order_id = @id
  AND decided_at IS NULL RETURNING`; vazio → `409 review_already_decided` com quem e quando.
- **R7 — Decisões.** divergência: `confirm_delivery` | `not_delivered` (estorno integral, com a
  taxa de entrega); recusado: `keep_cancellation` | `refund_all`; aguardando: `complete_now`. As do
  ausente (`wait_retry`, `confirm_delivery`, `cancel_refund`, `refund_all`) entram com a 028.
- **R8 — Notificações.** Cada decisão emite a notificação da 020 do resultado final; a marcação
  escondida do entregador nunca vai ao cliente (016 FR-025).
