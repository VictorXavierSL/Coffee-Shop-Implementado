-- 030 (onda 7, contrato 1.6.0): situação da conta conferida no login e em toda chamada.
-- A 026 usa as mesmas colunas de situação (status, motivo, quem e quando); por isso elas nascem
-- aqui com IF NOT EXISTS, e a migração da 026 não deve recriá-las (decisão do dono, 2026-12-04).
ALTER TABLE users ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'active'
  CHECK (status IN ('active', 'suspended', 'under_review'));
-- Motivo da suspensão: o cliente vê na tela de bloqueio (até 250).
ALTER TABLE users ADD COLUMN IF NOT EXISTS status_reason TEXT NULL
  CHECK (status_reason IS NULL OR char_length(status_reason) <= 250);
ALTER TABLE users ADD COLUMN IF NOT EXISTS status_by TEXT NULL REFERENCES users (id) ON DELETE SET NULL;
ALTER TABLE users ADD COLUMN IF NOT EXISTS status_at TIMESTAMPTZ NULL;
-- Nota interna da análise: só o ADM vê (até 500); nunca divide coluna com o motivo.
ALTER TABLE users ADD COLUMN IF NOT EXISTS review_note TEXT NULL
  CHECK (review_note IS NULL OR char_length(review_note) <= 500);
