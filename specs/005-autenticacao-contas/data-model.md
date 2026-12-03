# Data model — 005 Autenticação e contas (onda 2)

Migração nova: `server/migrations/002_auth.sql` (a `001_base.sql` não muda). Dinheiro não entra
aqui. Datas em `TIMESTAMPTZ` (UTC), como na onda 1.

## Tabelas alteradas

### `users`

| Coluna | Mudança | Regra |
|---|---|---|
| `password_hash` | passa a aceitar `NULL` | `NULL` só em conta criada por Google/Apple (`provider <> 'password'`) |
| `provider` | **nova** `TEXT NOT NULL DEFAULT 'password'` | `password`, `google` ou `apple` (provedor de origem) |
| `email_confirmed_at` | **nova** `TIMESTAMPTZ NULL` | preenchida na hora pelo `AutoApproveConfirmer` (simulação, FR-005) |
| `avatar_id` | **nova** `TEXT NULL` → `user_avatars.id` | substitui o uso de `avatar_url` (que vira derivado: `/v1/avatars/{avatar_id}`) |
| `username` | índice único novo em `lower(username)` | 3–20 `[a-z0-9._]`, começa por letra |

- `CHECK (password_hash IS NOT NULL OR provider <> 'password')`.
- A regra de senha forte (8–72, letra e número) vale **para senhas novas** (cadastro e
  recuperação). A senha de demonstração `123456` da Ana continua valendo para o login (o login só
  confere 1–72 caracteres), e o README avisa.

### `login_attempts` (onda 1)

- A coluna `identifier` passa a guardar a **chave do contador**: `user:<id>` quando a conta existe,
  `id:<identificador normalizado>` quando não existe (research R3). Os dados antigos (e-mails
  puros) são apagados na migração — é só contador temporário.

## Tabelas novas

### `remembered_devices` (research R1)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT PK` | aleatório |
| `user_id` | `TEXT NOT NULL` → `users` `ON DELETE CASCADE` | |
| `token_hash` | `TEXT NOT NULL UNIQUE` | SHA-256 do lembrete atual |
| `previous_hash` | `TEXT NULL` | SHA-256 do lembrete anterior (para pegar reuso) |
| `session_token_hash` | `TEXT NULL` → `sessions.token_hash` | sessão de 24 h ligada a este aparelho |
| `login_hint` | `TEXT NOT NULL` | identificador usado para entrar (e-mail ou usuário), mostrado na tela de senha |
| `created_at`, `last_used_at` | `TIMESTAMPTZ NOT NULL` | |
| `expires_at` | `TIMESTAMPTZ NOT NULL` | `created_at + 30 dias`, renovado a cada login |
| `revoked_at` | `TIMESTAMPTZ NULL` | logout, troca de conta, troca de senha ou reuso detectado |

Estados: **ativo** (sessão válida) → **sessão vencida** (lembrete vale, sessão não: tela de senha)
→ **esquecido** (`revoked_at` ou `expires_at` passou: login completo). Um usuário pode ter vários
aparelhos; cada aparelho lembra uma conta só (o app guarda um lembrete só, FR-019).

### `ip_attempts` (research R2)

| Coluna | Tipo | Regra |
|---|---|---|
| `ip` | `TEXT` | endereço da conexão |
| `scope` | `TEXT` | `login`, `recovery` ou `register` |
| `failures` | `INT NOT NULL ≥ 0` | |
| `window_start` | `TIMESTAMPTZ NOT NULL` | janela de 15 min (`register`: 1 h) |
| `locked_until` | `TIMESTAMPTZ NULL` | |
| PK | `(ip, scope)` | UPSERT atômico, como o `login_attempts` |

Limites: `login` 20 falhas / 15 min → 15 min; `recovery` 10 pedidos / 15 min; `register` 10 contas
/ 1 h.

### `external_identities` (research R6)

| Coluna | Tipo | Regra |
|---|---|---|
| `provider` | `TEXT` | `google` ou `apple` |
| `subject` | `TEXT` | id da pessoa no provedor (até 255) |
| `user_id` | `TEXT NOT NULL` → `users` `ON DELETE CASCADE` | |
| `created_at` | `TIMESTAMPTZ NOT NULL` | |
| PK | `(provider, subject)` | |

### `password_resets` (research R7)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT PK` | |
| `user_id` | `TEXT NOT NULL` → `users` | |
| `code_hash` | `TEXT NOT NULL` | SHA-256(sal + código) |
| `salt` | `TEXT NOT NULL` | 16 bytes aleatórios |
| `attempts` | `INT NOT NULL DEFAULT 0` | no máximo 5 |
| `requested_at`, `expires_at` | `TIMESTAMPTZ NOT NULL` | `expires_at = requested_at + 15 min` |
| `used_at` | `TIMESTAMPTZ NULL` | uso único |

Pedir um código novo marca os anteriores da conta como usados. Só vale o mais novo, e só se
`requested_at` tiver mais de 60 s do anterior (senão o pedido é ignorado, com a mesma resposta).

### `demo_inbox` (research R7, só modo de demonstração)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT PK` | |
| `user_id` | `TEXT NOT NULL` → `users` | |
| `to_address` | `TEXT NOT NULL` | e-mail da conta |
| `subject`, `body` | `TEXT NOT NULL` | texto puro; o código vai no corpo |
| `created_at` | `TIMESTAMPTZ NOT NULL` | |

Apagada pelo `POST /demo/reset`. Com `MAILER=smtp`, nada é gravado aqui.

### `user_avatars` (research R5)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT PK` | aleatório (24 caracteres) |
| `user_id` | `TEXT NOT NULL` → `users` `ON DELETE CASCADE` | |
| `content_type` | `TEXT NOT NULL` | `image/jpeg` ou `image/png` (pelos bytes) |
| `data` | `BYTEA NOT NULL` | até 5 MB |
| `created_at` | `TIMESTAMPTZ NOT NULL` | |

Trocar a foto apaga a anterior.

## Seed (002, fatia da onda 2)

| Conta | Entra por | Dados |
|---|---|---|
| Ana Souza (já existe) | e-mail `ana@coffee.dev` **ou** usuário `ana` · senha `123456` | provedor `password` |
| Bia Google | botão "Continuar com Google" | `bia.google@coffee.dev`, usuário `bia`, sem senha |
| Caio Apple | botão "Continuar com Apple" | `caio.apple@coffee.dev`, usuário `caio`, sem senha |

As três ficam no README (FR-002, constitution: toda conta de demonstração documentada).

## No app

- **`RememberedAccount`** (modelo do `core`): `name`, `avatarUrl?`, `initials`, `loginHint`,
  `provider`, `sessionActive`. Vem da rota `remembered`; nunca guarda senha nem token.
- **`RememberVault`** (interface no `core`): `read()`, `write(token)`, `clear()`.
  - Web: `CookieVault` (não guarda nada: o navegador manda o cookie).
  - Android/iOS: `SecureStorageVault` (no app, com `flutter_secure_storage`).
- **`SessionStore`**: continua em memória (token de acesso).
- **`LoginStep`** do `PostLoginRouter` (research R8): `next(User) → Widget?`; a 005 só tem a Home.
