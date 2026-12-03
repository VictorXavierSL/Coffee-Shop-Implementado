-- 005_catalog — onda 3 (spec 006): grão, índices, ml, favoritos e avaliações.
-- Ver specs/006-catalogo-detalhes-produto/data-model.md. Nota e total passam a ser calculados.

CREATE TABLE beans (
  id            TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  name          TEXT NOT NULL CHECK (char_length(name) BETWEEN 2 AND 60),
  origin        TEXT NOT NULL CHECK (char_length(origin) BETWEEN 2 AND 60),
  roast         TEXT NOT NULL CHECK (roast IN ('light', 'medium', 'dark')),
  illustration  TEXT NOT NULL CHECK (illustration ~ '^[a-z0-9_]{1,40}$')
);

ALTER TABLE products ADD COLUMN bean_id TEXT NULL REFERENCES beans (id);
ALTER TABLE products ADD COLUMN bitterness NUMERIC(2,1) NULL
  CHECK (bitterness BETWEEN 0 AND 5 AND bitterness * 2 = trunc(bitterness * 2));
ALTER TABLE products ADD COLUMN sweetness NUMERIC(2,1) NULL
  CHECK (sweetness BETWEEN 0 AND 5 AND sweetness * 2 = trunc(sweetness * 2));
ALTER TABLE products ADD COLUMN acidity NUMERIC(2,1) NULL
  CHECK (acidity BETWEEN 0 AND 5 AND acidity * 2 = trunc(acidity * 2));
ALTER TABLE products ADD COLUMN body NUMERIC(2,1) NULL
  CHECK (body BETWEEN 0 AND 5 AND body * 2 = trunc(body * 2));
ALTER TABLE products DROP COLUMN rating;
ALTER TABLE products DROP COLUMN review_count;

ALTER TABLE product_sizes ADD COLUMN ml INT NOT NULL DEFAULT 250 CHECK (ml BETWEEN 30 AND 1000);
UPDATE product_sizes SET ml = CASE code WHEN 'S' THEN 150 WHEN 'M' THEN 250 ELSE 350 END;

-- seq desempata favoritos gravados no mesmo instante (a lista vai do mais recente ao mais antigo).
CREATE TABLE favorites (
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  product_id  TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL,
  seq         BIGINT GENERATED ALWAYS AS IDENTITY,
  PRIMARY KEY (user_id, product_id)
);
CREATE INDEX favorites_user_idx ON favorites (user_id, created_at DESC, seq DESC);

-- Avaliações: a 019 grava (onda 5) e a 026 modera (onda 7); aqui só leitura.
CREATE TABLE product_reviews (
  id          TEXT PRIMARY KEY CHECK (id ~ '^[a-z0-9_]{1,40}$'),
  product_id  TEXT NOT NULL REFERENCES products (id) ON DELETE CASCADE,
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  rating      SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     TEXT NULL CHECK (comment IS NULL OR (char_length(comment) BETWEEN 1 AND 250 AND btrim(comment) <> '')),
  created_at  TIMESTAMPTZ NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL,
  UNIQUE (product_id, user_id)
);
CREATE INDEX product_reviews_list_idx ON product_reviews (product_id, created_at DESC, id);
