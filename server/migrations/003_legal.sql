-- 003_legal — Termos, Política e Créditos (spec 021-A). Ver specs/021-termos-privacidade/data-model.md.

CREATE TABLE legal_documents (
  type             TEXT NOT NULL CHECK (type IN ('terms', 'privacy', 'credits')),
  version          TEXT NOT NULL CHECK (version ~ '^\d{1,3}\.\d{1,3}$'),
  title            TEXT NOT NULL CHECK (char_length(title) BETWEEN 1 AND 80),
  body             TEXT NOT NULL CHECK (char_length(body) <= 50000),
  changes_summary  TEXT NULL CHECK (changes_summary IS NULL OR char_length(changes_summary) BETWEEN 1 AND 500),
  effective_at     TIMESTAMPTZ NOT NULL,
  PRIMARY KEY (type, version)
);

-- Só acréscimo: cada aceite é uma linha nova.
CREATE TABLE legal_acceptances (
  id               TEXT PRIMARY KEY,
  user_id          TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  terms_version    TEXT NOT NULL,
  privacy_version  TEXT NOT NULL,
  accepted_at      TIMESTAMPTZ NOT NULL,
  origin           TEXT NOT NULL CHECK (origin IN ('register', 'google', 'apple', 'new_version'))
);
CREATE INDEX legal_acceptances_user_idx ON legal_acceptances (user_id, accepted_at DESC);
