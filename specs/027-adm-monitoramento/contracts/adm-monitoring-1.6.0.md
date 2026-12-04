# Contrato 1.6.0 — fatia da 027 (Painel de ADM, monitoramento)

Todas exigem papel ADM (024).

| Método e caminho | Resposta | Erros |
|---|---|---|
| `GET /admin/dashboard/summary?period=today\|7d\|30d\|custom&from&to` | `DashboardSummary { revenue, discounts, refunds, retainedFees, cost, profit, orders, averageTicket, missingCostProducts, series: [{ at, revenue, profit }] }` | 400 |
| `GET /admin/dashboard/rankings?period…` | `{ mostOrdered: [{ productId, name, units, revenue }], bestRated: [{ productId, name, average, count }] }` | 400 |
| `GET /admin/dashboard/regions?period…` | `{ districts: [{ name, orders, customers, revenue, center: { lat, lng } }], pickUp: { orders, customers, revenue } }` | 400 |
| `GET /admin/status` | `ServerStatus { services: [{ id, label, state, latencyMs, simulated, checkedAt }], averageResponseMs, ordersPerMinute, upSince, serverVersion, contractVersion, reviewQueue, errors24h: [{ code, count }] }` | — |

## Regras da bateria

1. `summary` do seed bate com a soma direta dos pedidos (faturamento, descontos, reembolsos, custo,
   lucro) para Hoje, 7 e 30 dias.
2. Pedido cancelado antes do preparo: fora do custo e do "mais pedidos"; reembolso entra.
3. `bestRated` só com ≥ 3 avaliações visíveis; avaliação bloqueada não conta.
4. `regions` nunca traz endereço nem ponto de pedido; só bairro, contagens e o centro do bairro.
5. `from` inválido, `to < from` ou intervalo > 366 dias → `400`.
6. `status` traz servidor, banco, mapa, CEP e os simulados; `errors24h` só com código e contagem.
7. Cliente em qualquer rota desta fatia → `403`.
