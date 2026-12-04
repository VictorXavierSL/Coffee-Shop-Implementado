# Data Model: Mapa de Entrega (008, onda 5)

## Servidor — migração `011_map.sql`

```sql
-- Trajetos guardados (FR-008): um por par loja → destino arredondado.
CREATE TABLE map_routes (
  id               TEXT PRIMARY KEY,                 -- 'rt_' + aleatório
  dest_lat         NUMERIC(8,5) NOT NULL,
  dest_lng         NUMERIC(8,5) NOT NULL,
  geometry         JSONB NOT NULL,                   -- [[lat, lng], …], até 5.000 pontos
  distance_m       INTEGER NOT NULL CHECK (distance_m >= 0),
  duration_s       INTEGER NOT NULL CHECK (duration_s >= 0),
  source           TEXT NOT NULL CHECK (source IN ('osm')),   -- o plano B não é guardado (R4)
  fetched_at       TIMESTAMPTZ NOT NULL,
  expires_at       TIMESTAMPTZ NOT NULL,
  UNIQUE (dest_lat, dest_lng)
);

-- Pontos achados a partir do endereço (US2 / 014-B).
CREATE TABLE map_geocodes (
  address_key      TEXT PRIMARY KEY,                 -- cep|rua|quadra|lote normalizados
  found            BOOLEAN NOT NULL,
  latitude         DOUBLE PRECISION NULL,
  longitude        DOUBLE PRECISION NULL,
  fetched_at       TIMESTAMPTZ NOT NULL,
  expires_at       TIMESTAMPTZ NOT NULL
);

-- O pedido guarda o destino, a distância e quando saiu para entrega (posição simulada, R5).
ALTER TABLE orders
  ADD COLUMN dest_lat        DOUBLE PRECISION NULL,
  ADD COLUMN dest_lng        DOUBLE PRECISION NULL,
  ADD COLUMN route_id        TEXT NULL REFERENCES map_routes (id) ON DELETE SET NULL,
  ADD COLUMN distance_m      INTEGER NULL,
  ADD COLUMN out_for_delivery_at TIMESTAMPTZ NULL;
```

`settings` ganha (A-3, a confirmar): `delivery_fee_base` (5,00), `delivery_fee_base_km` (3),
`delivery_fee_per_km` (1,00), `delivery_fee_max` (15,00).

## Configuração (`.env`, `server/lib/src/config.dart`)

| Variável | Padrão | Uso |
|---|---|---|
| `MAP_PROVIDER` | `osm` | `osm` ou `simulated` (FR-005) |
| `MAP_ROUTE_URL` | `https://router.project-osrm.org` | trajeto (A-2) |
| `MAP_GEOCODE_URL` | `https://nominatim.openstreetmap.org` | endereço → ponto (A-2) |
| `MAP_TILE_URL` | `https://tile.openstreetmap.org/{z}/{x}/{y}.png` | imagens do mapa, repassadas ao app |
| `MAP_CONTACT` | vazio | contato opcional no `User-Agent` (política do Nominatim) |
| `MAP_TIMEOUT_MS` | `5000` | tempo limite do serviço (FR-011) |
| `MAP_CACHE_DAYS` | `30` | validade do cache (R4) |

## Contrato (1.4.0, fatia 008) — ver [contracts/map-1.4.0.md](contracts/map-1.4.0.md)

- `MapPoint { lat, lng }`.
- `DeliveryMap { orderId, deliveryType, store: MapPoint, destination: MapPoint?, route:
  { points: [MapPoint], distanceMeters, durationSeconds }?, courier: { name, position: MapPoint }?,
  stage, stageLabel, etaMinutes?, source: osm | cache | fallback, tileUrl, attribution }`.
- `RoutePreview { destination: MapPoint, route, distanceMeters, deliveryFee, source }` (014-B).

## Regras de estado

- Posição do entregador por etapa (R5); `etaMinutes` = duração restante arredondada para cima,
  `null` depois de "Estamos na porta".
- `source` = `osm` (consultou agora), `cache` (trajeto guardado), `fallback` (plano B).

## Core (`packages/core`)

- Modelos `MapPoint`, `DeliveryMap`, `RoutePreview` (leitura tolerante, como os demais).
- `MapRepository.orderMap(orderId)` e `previewRoute(lat, lng)`.
- Simulador (`MockApiClient`): sempre `source: fallback` com a geometria aproximada (os testes
  nunca chamam a rede).

## Design System

- `SimpleMap` (VM + Factory + Component): mapa simplificado em `CustomPainter` (plano B), com
  loja, destino, entregador e trajeto aproximado; aviso por cima.
- `MapSummary`: cartão com etapa, distância, tempo e entregador (prévia 04, grupo 4).
- O mapa real fica na **cena** (`order_map`), não no DS, porque usa o pacote de mapa (A-1); o DS
  continua sem dependência dele.
