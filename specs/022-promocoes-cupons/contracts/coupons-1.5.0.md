# Contrato 1.5.0 — fatia da 022-B (Meus cupons)

```yaml
AccountCoupon:           # alterado (aditivo)
  expiresToday: boolean  # vence em menos de 24 h
GET /me/coupons → 200:  # alterado (aditivo)
  items: AccountCoupon[]  # disponíveis, como na 1.3.0
  history: CouponHistoryItem[]
CouponHistoryItem:
  required: [code, rule, status, date]
  status: enum [used, expired]
  date: date-time        # usado em / venceu em
  orderId: string|null   # pedido em que foi usado
```

## Regras

1. Conta nova → `BEMVINDO10` em `items` com validade de 30 dias e `expiresToday: false`.
2. Cupom usado num pedido aprovado → sai de `items` e aparece em `history` como `used` com o pedido.
3. Cupom vencido nos últimos 90 dias → `history` como `expired`; mais antigo que 90 dias não aparece.
4. Pedido cancelado (017) com cupom na validade → volta a `items` (regra da parte A).
5. `expiresToday` é `true` só quando faltam menos de 24 h.
