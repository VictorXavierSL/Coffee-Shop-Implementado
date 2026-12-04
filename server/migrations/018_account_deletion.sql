-- 021-B (onda 6): excluir conta. Pedidos, notas e avaliações ficam, sem o dono.
ALTER TABLE orders ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_user_id_fkey;
ALTER TABLE orders ADD CONSTRAINT orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL;

ALTER TABLE product_reviews ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE product_reviews DROP CONSTRAINT IF EXISTS product_reviews_user_id_fkey;
ALTER TABLE product_reviews ADD CONSTRAINT product_reviews_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL;

ALTER TABLE order_ratings ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE order_ratings DROP CONSTRAINT IF EXISTS order_ratings_user_id_fkey;
ALTER TABLE order_ratings ADD CONSTRAINT order_ratings_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL;

-- Registro mínimo, sem dados pessoais.
CREATE TABLE account_deletions (
  id          TEXT PRIMARY KEY,
  deleted_at  TIMESTAMPTZ NOT NULL
);

-- Limite de 1 exportação por hora.
CREATE TABLE data_exports (
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX data_exports_user_idx ON data_exports (user_id, created_at DESC);
