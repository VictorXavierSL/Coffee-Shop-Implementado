-- 017_profile — perfil e histórico (spec 010, onda 6). Ver specs/010-tela-usuario/data-model.md.
-- Nenhuma tabela nova: o perfil já está em users (005) e addresses (014). Só o índice do cursor.

CREATE INDEX orders_user_history_idx ON orders (user_id, created_at DESC, id DESC);
