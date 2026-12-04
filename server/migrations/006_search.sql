-- 006_search — onda 3 (spec 031): colunas de busca normalizadas (minúsculas, sem acento),
-- preenchidas pelo servidor em Dart (SearchText.normalize), sem a extensão unaccent.
-- Ver specs/031-busca-catalogo/data-model.md.

ALTER TABLE products ADD COLUMN search_name TEXT NOT NULL DEFAULT '';
ALTER TABLE products ADD COLUMN search_text TEXT NOT NULL DEFAULT '';
CREATE INDEX products_catalog_idx ON products (category_id, position, id);
