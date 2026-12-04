-- 019_admin_base — Painel de ADM, base (spec 024, onda 7, contrato 1.6.0).
-- Ver specs/024-adm-base/data-model.md.

-- Registro de ações do ADM: só de acréscimo (R5). O nome de usuário é copiado no momento, para a
-- linha sobreviver à exclusão da conta.
CREATE TABLE audit_log (
  id              TEXT PRIMARY KEY,
  admin_id        TEXT NULL REFERENCES users (id) ON DELETE SET NULL,
  admin_username  TEXT NOT NULL,
  action          TEXT NOT NULL CHECK (action ~ '^[a-z_]+\.[a-z_]+$'),
  target_type     TEXT NOT NULL,
  target_id       TEXT NULL,
  before          JSONB NULL,
  after           JSONB NULL,
  created_at      TIMESTAMPTZ NOT NULL
);
CREATE INDEX audit_log_created_idx ON audit_log (created_at DESC, id DESC);

-- UPDATE e DELETE sempre falham. O ON DELETE SET NULL do admin_id é a única mudança aceita
-- (a conta do ADM pode ser excluída; a linha fica com o nome de usuário copiado).
CREATE FUNCTION audit_log_append_only() RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.admin_id IS NULL AND OLD.admin_id IS NOT NULL
     AND NEW.id = OLD.id AND NEW.admin_username = OLD.admin_username AND NEW.action = OLD.action
     AND NEW.target_type = OLD.target_type AND NEW.target_id IS NOT DISTINCT FROM OLD.target_id
     AND NEW.before IS NOT DISTINCT FROM OLD.before AND NEW.after IS NOT DISTINCT FROM OLD.after
     AND NEW.created_at = OLD.created_at THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'audit_log é só de acréscimo';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER audit_log_no_change
  BEFORE UPDATE OR DELETE ON audit_log
  FOR EACH ROW EXECUTE FUNCTION audit_log_append_only();

-- O TRUNCATE do reset de demonstração continua permitido (não dispara o trigger de linha).

-- Tentativas negadas em funções de ADM (FR-007): conta, papel, rota, data e hora.
CREATE TABLE access_denials (
  id          BIGSERIAL PRIMARY KEY,
  user_id     TEXT NULL,
  role        TEXT NULL,
  method      TEXT NOT NULL,
  path        TEXT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL
);

-- Índices do dia (R4).
CREATE INDEX orders_created_idx ON orders (created_at);
