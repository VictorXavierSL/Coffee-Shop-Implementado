# Contrato 1.4.0 — fatia da 008 (mapa de entrega)

Primeira fatia da **onda 5** (contrato 1.3.0 → **1.4.0**, MINOR). As fatias da 014-B, 016, 017,
018, 019 e 020 entram na mesma versão. Vira YAML em `packages/api_contract/openapi.yaml`, com
`docs/API.md` e `docs/API_CHANGELOG.md` na mesma entrega (constitution VI). Todas as rotas exigem
token e a barreira de termos.

## Schemas novos

```yaml
MapPoint:
  required: [lat, lng]
  lat: number -90..90
  lng: number -180..180
MapRoute:
  required: [points, distanceMeters, durationSeconds]
  points: MapPoint[] (2..5000)       # geometria pelas ruas (ou aproximada no plano B)
  distanceMeters: integer >= 0
  durationSeconds: integer >= 0
MapSource: enum [osm, cache, fallback]
DeliveryMap:
  required: [orderId, deliveryType, store, destination, route, courier, stage, stageLabel,
             etaMinutes, source, tileUrl, attribution]
  orderId: Id
  deliveryType: DeliveryType
  store: MapPoint                    # Praça dos Girassóis
  destination: MapPoint|null         # null na retirada ("Retire aqui", US1 cenário 5)
  route: MapRoute|null               # null na retirada
  courier: { name: string, position: MapPoint }|null
  stage: OrderStatus
  stageLabel: string                 # nome da etapa da 016 ("Saiu para entrega")
  etaMinutes: integer|null
  source: MapSource
  tileUrl: string|null               # modelo {z}/{x}/{y}; null = o app usa só o mapa simplificado
  attribution: string|null           # "© colaboradores do OpenStreetMap"
```

## Rotas novas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `GET /orders/{id}/map` | — | `200 DeliveryMap` | 401, 403, `404 order_not_found` (inexistente ou de outra conta) |

`GET` sem efeito colateral, a não ser guardar o trajeto no cache (R4). Falha do serviço de mapa
**não** é erro: `200` com `source: fallback` (FR-011).

## Regras para a bateria (contra o simulador e o servidor, `MAP_PROVIDER=simulated`)

1. Pedido com entrega: `route.points` tem ao menos 2 pontos, o primeiro é a loja e o último o
   destino; `distanceMeters > 0`.
2. Pedido para retirada: `destination`, `route` e `courier` são `null`; `stageLabel` presente.
3. `courier.position` está sobre a geometria (distância até a linha < 1 m) em toda etapa.
4. Antes de "Saiu para entrega", `courier.position` = loja; em "Estamos na porta" (016) ou
   entregue, = destino.
5. Pedido de outra conta → `404 order_not_found`.
6. Duas leituras seguidas do mesmo pedido devolvem a mesma geometria (cache, SC-005; no simulador,
   determinística).
7. Com `MAP_PROVIDER=simulated`, `source = fallback` e `tileUrl = null`.
