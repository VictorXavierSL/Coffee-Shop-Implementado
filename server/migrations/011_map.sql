-- 011_map — mapa de entrega (spec 008). Ver specs/008-mapa-entrega/data-model.md.

-- Trajetos guardados (FR-008): um por destino arredondado (a loja é uma só). O plano B não entra.
CREATE TABLE map_routes (
  id          TEXT PRIMARY KEY,
  dest_lat    NUMERIC(8,5) NOT NULL,
  dest_lng    NUMERIC(8,5) NOT NULL,
  geometry    JSONB NOT NULL,
  distance_m  INTEGER NOT NULL CHECK (distance_m >= 0),
  duration_s  INTEGER NOT NULL CHECK (duration_s >= 0),
  source      TEXT NOT NULL CHECK (source IN ('osm')),
  fetched_at  TIMESTAMPTZ NOT NULL,
  expires_at  TIMESTAMPTZ NOT NULL,
  UNIQUE (dest_lat, dest_lng)
);

-- Pontos achados a partir do endereço (014-B): achado vale MAP_CACHE_DAYS; não achado, 1 dia.
CREATE TABLE map_geocodes (
  address_key TEXT PRIMARY KEY,
  found       BOOLEAN NOT NULL,
  latitude    DOUBLE PRECISION NULL,
  longitude   DOUBLE PRECISION NULL,
  fetched_at  TIMESTAMPTZ NOT NULL,
  expires_at  TIMESTAMPTZ NOT NULL
);

-- O pedido guarda o destino, a distância e quando saiu para entrega (posição simulada, R5).
ALTER TABLE orders
  ADD COLUMN dest_lat            DOUBLE PRECISION NULL,
  ADD COLUMN dest_lng            DOUBLE PRECISION NULL,
  ADD COLUMN route_id            TEXT NULL REFERENCES map_routes (id) ON DELETE SET NULL,
  ADD COLUMN distance_m          INTEGER NULL,
  ADD COLUMN out_for_delivery_at TIMESTAMPTZ NULL;
