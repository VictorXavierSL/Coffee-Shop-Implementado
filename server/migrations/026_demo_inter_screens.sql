-- 024 (onda 7, contrato 1.6.0, decisão do dono de 2026-12-04): o ADM força uma inter tela de
-- erro da 004 para todas as contas de cliente e entregador, nunca para ele mesmo. Cada conta vê
-- cada envio uma vez, em até 2 minutos, na consulta do contador de notificações.
CREATE TABLE IF NOT EXISTS demo_inter_screens (
  id TEXT PRIMARY KEY,
  screen TEXT NOT NULL CHECK (screen IN
    ('no_internet', 'server_down', 'unexpected_error', 'product_unavailable', 'order_not_found', 'not_found')),
  created_by TEXT NULL REFERENCES users (id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS demo_inter_screen_seen (
  screen_id TEXT NOT NULL REFERENCES demo_inter_screens (id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  seen_at TIMESTAMPTZ NOT NULL,
  PRIMARY KEY (screen_id, user_id)
);
