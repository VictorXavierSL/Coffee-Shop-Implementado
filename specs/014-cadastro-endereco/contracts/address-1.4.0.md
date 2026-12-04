# Contrato 1.4.0 — fatia da 014-B (ponto do endereço no mapa)

Segunda fatia da **onda 5** (mesma versão 1.4.0 aberta pela 008). Usa `MapPoint`, `MapRoute` e
`MapSource` da [fatia da 008](../../008-mapa-entrega/contracts/map-1.4.0.md). Rotas com token e
barreira de termos; limite por IP do endereço (30/min, `429 too_many_attempts`).

## Schemas novos e alterados

```yaml
AddressRequest:            # alterado
  point: MapPoint          # opcional; sem ponto → pointStatus = pending
DeliveryAddress:           # alterado
  point: MapPoint|null     # opcional na leitura
AddressLocation:
  required: [point, found, source, tileUrl, attribution]
  point: MapPoint          # achado, ou centro do setor / loja
  found: boolean
  source: MapSource
  tileUrl: string|null
  attribution: string|null
RoutePreview:
  required: [destination, route, distanceMeters, deliveryFee, source]
  destination: MapPoint
  route: MapRoute
  distanceMeters: integer
  deliveryFee: Money       # taxa calculada pela distância (A-3 da 008)
  source: MapSource
```

## Rotas novas

| Método e caminho | Corpo | Resposta | Erros |
|---|---|---|---|
| `POST /me/address/locate` | `AddressRequest` (sem `point`) | `200 AddressLocation` | 400, 401, 403, 404 `cep_not_found`, 422 `invalid_address`/`outside_service_area`, 429 |
| `POST /me/address/preview` | `{ point: MapPoint }` | `200 RoutePreview` | 400, 401, 403, `422 outside_service_area`, `422 no_route`, 429 |

`PUT /me/address` (existente) aceita `point`: fora de Palmas → `422 outside_service_area`; sem
trajeto → `422 no_route`; válido → `pointStatus: confirmed` e `point` na resposta.

Nenhuma rota grava nada além do `PUT`. Serviço de mapa fora → `200` com `source: fallback` (nunca
5xx).

## Regras para a bateria

1. `locate` de um endereço do seed devolve um ponto dentro de Palmas.
2. `preview` com ponto em Palmas → `route.points[0]` = loja, último = o ponto, `deliveryFee > 0`.
3. `preview` com ponto em Paraíso (-10,1757, -48,8823) → `422 outside_service_area`.
4. `PUT` com ponto válido → `pointStatus = confirmed` e `GET /me` traz o mesmo `point`.
5. `PUT` sem ponto → `pointStatus = pending` (comportamento da 014-A).
