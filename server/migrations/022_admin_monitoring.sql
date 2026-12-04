-- 022 (onda 7, contrato 1.6.0): Painel de ADM, monitoramento (027).
-- Ver specs/027-adm-monitoramento/data-model.md.

-- Bairro do momento da compra (R2) e a etapa em que o pedido foi cancelado (pedido cancelado antes
-- do preparo fica fora do custo e do "mais pedidos", FR-002).
ALTER TABLE orders ADD COLUMN IF NOT EXISTS address_district TEXT NULL;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS cancelled_stage TEXT NULL;

UPDATE orders o SET address_district = a.district
  FROM addresses a
 WHERE a.user_id = o.user_id AND o.delivery_type = 'deliver' AND o.address_district IS NULL;

-- Itens antigos sem custo (pedidos de antes da 025): o custo do tamanho de hoje.
UPDATE order_items i SET unit_cost = s.cost
  FROM product_sizes s
 WHERE s.product_id = i.product_id AND s.code = i.size AND i.unit_cost = 0 AND s.cost IS NOT NULL;

-- Centro de cada bairro (R3): o mapa recebe só o centro e as contagens, nunca o ponto de um endereço.
CREATE TABLE IF NOT EXISTS district_centers (
  district    TEXT PRIMARY KEY,
  lat         DOUBLE PRECISION NOT NULL,
  lng         DOUBLE PRECISION NOT NULL,
  source      TEXT NOT NULL CHECK (source IN ('seed', 'geocode')),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO district_centers (district, lat, lng, source) VALUES
  ('plano diretor norte', -10.1789, -48.3276, 'seed'),
  ('plano diretor sul', -10.1948, -48.3360, 'seed'),
  ('centro (taquaralto)', -10.3345, -48.2926, 'seed'),
  ('taquaralto', -10.3345, -48.2926, 'seed')
ON CONFLICT (district) DO NOTHING;

-- Erros por código (R5): sem conta, rota com id nem corpo. Apagados depois de 24 h.
CREATE TABLE IF NOT EXISTS error_events (
  id          BIGSERIAL PRIMARY KEY,
  code        TEXT NOT NULL CHECK (char_length(code) BETWEEN 1 AND 60),
  status      INT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS error_events_at_idx ON error_events (created_at);

-- Saúde dos serviços a cada 30 s (R4). Apagadas depois de 24 h.
CREATE TABLE IF NOT EXISTS health_samples (
  id          BIGSERIAL PRIMARY KEY,
  service     TEXT NOT NULL,
  state       TEXT NOT NULL CHECK (state IN ('ok', 'slow', 'fallback', 'down')),
  latency_ms  INT NULL,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS health_samples_at_idx ON health_samples (service, created_at DESC);
