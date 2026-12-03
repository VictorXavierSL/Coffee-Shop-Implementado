-- 002_auth — contas e login da onda 2 (spec 005). Ver specs/005-autenticacao-contas/data-model.md.
-- Datas em TIMESTAMPTZ (UTC). Nenhum segredo puro: lembretes, códigos e sessões só como SHA-256.

-- users: provedor de origem, confirmação de e-mail (simulada), foto e usuário sem diferenciar maiúsculas.
ALTER TABLE users ALTER COLUMN password_hash DROP NOT NULL;
ALTER TABLE users ADD COLUMN provider TEXT NOT NULL DEFAULT 'password'
  CHECK (provider IN ('password', 'google', 'apple'));
ALTER TABLE users ADD COLUMN email_confirmed_at TIMESTAMPTZ NULL;
ALTER TABLE users ADD COLUMN avatar_id TEXT NULL;
ALTER TABLE users ADD CONSTRAINT users_password_or_provider
  CHECK (password_hash IS NOT NULL OR provider <> 'password');
ALTER TABLE users ADD CONSTRAINT users_username_format
  CHECK (username ~ '^[a-z][a-z0-9._]{2,19}$');
CREATE UNIQUE INDEX users_username_lower_idx ON users (lower(username));

-- login_attempts: a chave passa a ser user:<id> ou id:<identificador> (research R3). Contador temporário.
DELETE FROM login_attempts;

-- Lembrete do aparelho ("conta lembrada", research R1).
CREATE TABLE remembered_devices (
  id                  TEXT PRIMARY KEY,
  user_id             TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  token_hash          TEXT NOT NULL UNIQUE,
  previous_hash       TEXT NULL,
  session_token_hash  TEXT NULL,
  login_hint          TEXT NOT NULL CHECK (char_length(login_hint) BETWEEN 1 AND 254),
  created_at          TIMESTAMPTZ NOT NULL,
  last_used_at        TIMESTAMPTZ NOT NULL,
  expires_at          TIMESTAMPTZ NOT NULL,
  revoked_at          TIMESTAMPTZ NULL
);
CREATE INDEX remembered_devices_user_idx ON remembered_devices (user_id);
CREATE INDEX remembered_devices_previous_idx ON remembered_devices (previous_hash);

-- Limite por IP (research R2): login 20/15 min, recovery 10/15 min, register 10/1 h, cep 30/1 min.
CREATE TABLE ip_attempts (
  ip            TEXT NOT NULL CHECK (char_length(ip) <= 64),
  scope         TEXT NOT NULL CHECK (scope IN ('login', 'recovery', 'register', 'cep')),
  failures      INT NOT NULL DEFAULT 0 CHECK (failures >= 0),
  window_start  TIMESTAMPTZ NOT NULL,
  locked_until  TIMESTAMPTZ NULL,
  PRIMARY KEY (ip, scope)
);

-- Google/Apple (research R6).
CREATE TABLE external_identities (
  provider    TEXT NOT NULL CHECK (provider IN ('google', 'apple')),
  subject     TEXT NOT NULL CHECK (char_length(subject) BETWEEN 1 AND 255),
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL,
  PRIMARY KEY (provider, subject)
);

-- Recuperação de senha (research R7): código de 6 dígitos com sal, 15 min, uso único, 5 tentativas.
CREATE TABLE password_resets (
  id            TEXT PRIMARY KEY,
  user_id       TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  code_hash     TEXT NOT NULL,
  salt          TEXT NOT NULL,
  attempts      INT NOT NULL DEFAULT 0 CHECK (attempts BETWEEN 0 AND 5),
  requested_at  TIMESTAMPTZ NOT NULL,
  expires_at    TIMESTAMPTZ NOT NULL,
  used_at       TIMESTAMPTZ NULL
);
CREATE INDEX password_resets_user_idx ON password_resets (user_id, requested_at DESC);

-- Caixa de demonstração (só DEMO_MODE; MAILER=smtp não grava aqui).
CREATE TABLE demo_inbox (
  id          TEXT PRIMARY KEY,
  user_id     TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  to_address  TEXT NOT NULL,
  subject     TEXT NOT NULL,
  body        TEXT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX demo_inbox_user_idx ON demo_inbox (user_id, created_at DESC);

-- Foto de perfil (research R5): JPEG/PNG pelos bytes, até 5 MB.
CREATE TABLE user_avatars (
  id            TEXT PRIMARY KEY CHECK (id ~ '^[A-Za-z0-9_-]{16,64}$'),
  user_id       TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  content_type  TEXT NOT NULL CHECK (content_type IN ('image/jpeg', 'image/png')),
  data          BYTEA NOT NULL CHECK (octet_length(data) <= 5242880),
  created_at    TIMESTAMPTZ NOT NULL
);
ALTER TABLE users ADD CONSTRAINT users_avatar_fk
  FOREIGN KEY (avatar_id) REFERENCES user_avatars (id) ON DELETE SET NULL DEFERRABLE INITIALLY DEFERRED;
