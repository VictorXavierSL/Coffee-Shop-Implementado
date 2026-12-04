-- 021_admin_people — onda 7 (spec 026): pessoas e moderação. Ver specs/026-adm-pessoas/data-model.md.
-- As colunas de situação (status, status_reason, status_by, status_at, review_note) nasceram na
-- 025_account_review (030) e não são recriadas aqui (decisão do dono, 2026-12-04).

-- Último acesso, gravado no login (research R7).
ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ NULL;

-- Moderação das avaliações de café (R6): status já tem visible | hidden (019; hidden = bloqueada).
ALTER TABLE product_reviews ADD COLUMN IF NOT EXISTS featured BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE product_reviews ADD COLUMN IF NOT EXISTS block_reason TEXT NULL
  CHECK (block_reason IS NULL OR char_length(block_reason) BETWEEN 1 AND 250);
ALTER TABLE product_reviews ADD COLUMN IF NOT EXISTS moderated_by TEXT NULL REFERENCES users (id) ON DELETE SET NULL;
ALTER TABLE product_reviews ADD COLUMN IF NOT EXISTS moderated_at TIMESTAMPTZ NULL;

-- No máximo uma avaliação em destaque por café.
CREATE UNIQUE INDEX IF NOT EXISTS product_reviews_featured_idx ON product_reviews (product_id) WHERE featured;
