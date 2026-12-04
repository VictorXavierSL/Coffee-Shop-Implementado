-- 019 (onda 5, contrato 1.4.0): avaliações dos cafés por quem recebeu e avaliação do pedido.

-- Pedido de origem (o mais recente) e moderação (026, onda 7: 'hidden' = "Oculta pela moderação").
ALTER TABLE product_reviews
  ADD COLUMN order_id TEXT NULL REFERENCES orders (id) ON DELETE SET NULL,
  ADD COLUMN status   TEXT NOT NULL DEFAULT 'visible' CHECK (status IN ('visible', 'hidden'));

-- O limite que vale são os 250 caracteres como o cliente vê (graphemes, no servidor); o banco
-- guarda um limite folgado em pontos de código, porque um emoji pode ter vários.
ALTER TABLE product_reviews DROP CONSTRAINT IF EXISTS product_reviews_comment_check;
ALTER TABLE product_reviews ADD CONSTRAINT product_reviews_comment_check
  CHECK (comment IS NULL OR (char_length(comment) BETWEEN 1 AND 1000 AND btrim(comment) <> ''));

CREATE SEQUENCE product_review_seq START 1000;

CREATE TABLE order_ratings (
  order_id    TEXT PRIMARY KEY REFERENCES orders (id) ON DELETE CASCADE,
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  rating      SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment     TEXT NULL CHECK (comment IS NULL OR (char_length(comment) BETWEEN 1 AND 1000 AND btrim(comment) <> '')),
  created_at  TIMESTAMPTZ NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX order_ratings_user_idx ON order_ratings (user_id);
