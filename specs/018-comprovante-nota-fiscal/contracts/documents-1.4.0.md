# Contrato 1.4.0 — fatia da 018 (comprovante e NFC-e simulada)

Quinta fatia da **onda 5**. Rotas com token e barreira de termos; só o dono do pedido.

## Schemas novos

```yaml
InvoiceStatus: enum [processing, issued, cancelled]
Invoice:
  required: [status, number, series, accessKey, issuedAt, cancelledAt]
  status: InvoiceStatus
  number: integer|null
  series: integer
  accessKey: string ^\d{44}$ | null
  issuedAt: date-time|null
  cancelledAt: date-time|null
Order.invoice: Invoice|null      # opcional; null sem pagamento aprovado
```

## Rotas novas

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET /orders/{id}/receipt` | `200 application/pdf` (`Content-Disposition` com nome do servidor) | 401, 403, `404 order_not_found`, `409 receipt_not_available` (sem pagamento aprovado) |
| `GET /orders/{id}/invoice` | `200 Invoice` | 401, 403, 404, `409 receipt_not_available` |
| `GET /orders/{id}/invoice/pdf` | `200 application/pdf` (DANFE NFC-e) | 401, 403, 404, `409 invoice_not_ready` (ainda processando) |
| `GET /orders/{id}/invoice/xml` | `200 application/xml` | idem |
| `GET /demo/nfce?chave={44 dígitos}` | `200 text/html` página "Documento de demonstração, sem valor fiscal" | `404` chave desconhecida |

## Regras para a bateria

1. Pedido aprovado → `invoice.status = issued`, `accessKey` com 44 dígitos e DV correto.
2. `receipt` e `invoice/pdf` começam com `%PDF-`; `invoice/xml` contém `<tpAmb>2</tpAmb>` e
   "SEM VALOR FISCAL".
3. Baixar duas vezes → mesmo número e mesma chave (FR-010).
4. Pedido recusado (Mocha Fusi) → `409 receipt_not_available`.
5. Pedido cancelado (017) depois da emissão → `invoice.status = cancelled`; o PDF da nota e o
   comprovante contêm "CANCELAD".
6. Nome de cliente com `<script>` e `&` → o XML continua bem formado (lido de volta pelo teste) e o
   texto aparece escapado.
7. Pedido de outra conta → `404 order_not_found` nas quatro rotas.

No simulador (`MockApiClient`) os arquivos são bytes mínimos válidos (`%PDF-` e um XML pequeno),
só para o app; o conteúdo completo é testado contra o servidor.
