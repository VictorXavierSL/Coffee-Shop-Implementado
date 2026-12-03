-- 004_address — endereço de entrega e cache de CEP (spec 014-A). Ver specs/014-cadastro-endereco/data-model.md.

CREATE TABLE addresses (
  user_id       TEXT PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
  cep           TEXT NOT NULL CHECK (cep ~ '^\d{8}$'),
  street        TEXT NOT NULL CHECK (char_length(street) BETWEEN 2 AND 120),
  district      TEXT NOT NULL CHECK (char_length(district) BETWEEN 2 AND 80),
  block         TEXT NOT NULL CHECK (char_length(block) BETWEEN 1 AND 30),
  lot           TEXT NOT NULL CHECK (char_length(lot) BETWEEN 1 AND 10),
  complement    TEXT NULL CHECK (complement IS NULL OR char_length(complement) <= 80),
  reference     TEXT NULL CHECK (reference IS NULL OR char_length(reference) <= 120),
  city          TEXT NOT NULL CHECK (city = 'Palmas'),
  state         TEXT NOT NULL CHECK (state = 'TO'),
  latitude      DOUBLE PRECISION NULL,
  longitude     DOUBLE PRECISION NULL,
  point_status  TEXT NOT NULL DEFAULT 'pending' CHECK (point_status IN ('pending', 'confirmed')),
  cep_source    TEXT NOT NULL CHECK (cep_source IN ('viacep', 'fallback')),
  updated_at    TIMESTAMPTZ NOT NULL
);

-- Cache do ViaCEP (FR-010): encontrado vale 30 dias; não encontrado, 1 dia. O plano B não entra aqui.
CREATE TABLE cep_lookups (
  cep         TEXT PRIMARY KEY CHECK (cep ~ '^\d{8}$'),
  found       BOOLEAN NOT NULL,
  street      TEXT NULL,
  district    TEXT NULL,
  city        TEXT NULL,
  state       TEXT NULL,
  fetched_at  TIMESTAMPTZ NOT NULL,
  expires_at  TIMESTAMPTZ NOT NULL
);
