-- 009_customization — onda 4 (spec 023): personalização da bebida (açúcar, leite, adicionais e
-- observação). Ver specs/023-personalizar-bebida/data-model.md.

CREATE TABLE customization_options (
  id             TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  group_code     TEXT NOT NULL CHECK (group_code IN ('sugar', 'milk')),
  label          TEXT NOT NULL,
  summary_label  TEXT NOT NULL,
  price          NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  is_default     BOOLEAN NOT NULL DEFAULT false,
  is_available   BOOLEAN NOT NULL DEFAULT true,
  position       INT NOT NULL,
  CHECK (group_code <> 'sugar' OR price = 0)
);
CREATE UNIQUE INDEX customization_options_default_idx ON customization_options (group_code) WHERE is_default;

CREATE TABLE extras (
  id              TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  name            TEXT NOT NULL,
  short_singular  TEXT NOT NULL,
  short_plural    TEXT NOT NULL,
  price           NUMERIC(10,2) NOT NULL CHECK (price > 0),
  max_quantity    INT NOT NULL CHECK (max_quantity BETWEEN 1 AND 5),
  is_available    BOOLEAN NOT NULL DEFAULT true,
  position        INT NOT NULL
);

CREATE TABLE product_extras (
  product_id      TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  extra_id        TEXT NOT NULL REFERENCES extras (id) ON DELETE CASCADE,
  price_override  NUMERIC(10,2) NULL CHECK (price_override IS NULL OR price_override > 0),
  max_override    INT NULL CHECK (max_override IS NULL OR max_override BETWEEN 1 AND 5),
  PRIMARY KEY (product_id, extra_id)
);

ALTER TABLE products ADD COLUMN has_milk BOOLEAN NOT NULL DEFAULT false;

-- Forma canônica (research R3); o hash dela compõe o merge_key.
ALTER TABLE cart_lines ADD COLUMN customization JSONB NOT NULL DEFAULT '{}';

-- Preços do momento do pagamento; exibidos na onda 5 (016, 018).
ALTER TABLE order_items ADD COLUMN customization JSONB NULL;
ALTER TABLE order_items ADD COLUMN customization_summary TEXT NULL;
ALTER TABLE order_items ADD COLUMN extras_total NUMERIC(10,2) NOT NULL DEFAULT 0;
