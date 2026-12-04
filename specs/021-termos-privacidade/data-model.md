# Data model — 021-A (onda 2)

Migração: `server/migrations/003_legal.sql` (depois da `002_auth.sql` da 005).

## `legal_documents`

| Coluna | Tipo | Regra |
|---|---|---|
| `type` | `TEXT` | `terms`, `privacy` ou `credits` |
| `version` | `TEXT` | `^\d{1,3}\.\d{1,3}$` (ex.: `1.0`) |
| `title` | `TEXT NOT NULL` | 1–80 |
| `body` | `TEXT NOT NULL` | texto puro (convenção `## ` e `- `), até 50 000 |
| `changes_summary` | `TEXT NULL` | 1–500; `NULL` na primeira versão |
| `effective_at` | `TIMESTAMPTZ NOT NULL` | data de vigência |
| PK | `(type, version)` | a vigente é a de maior `effective_at` ≤ agora |

## `legal_acceptances` (só acréscimo)

| Coluna | Tipo | Regra |
|---|---|---|
| `id` | `TEXT PK` | |
| `user_id` | `TEXT NOT NULL` → `users` `ON DELETE CASCADE` | (a 021-B decide o que fica na exclusão) |
| `terms_version` | `TEXT NOT NULL` | versão aceita dos Termos |
| `privacy_version` | `TEXT NOT NULL` | versão aceita da Política |
| `accepted_at` | `TIMESTAMPTZ NOT NULL` | |
| `origin` | `TEXT NOT NULL` | `register`, `google`, `apple` ou `new_version` |

- `users.termsAccepted` (no JSON do `User`) = existe aceite com as versões vigentes dos Termos e da
  Política. Calculado na leitura, não guardado.

## Seed

- `terms` 1.0, `privacy` 1.0 e `credits` 1.0, vigentes desde 2026-12-02 (textos da research R1 e R4).
- Ana, Bia Google e Caio Apple com aceite `1.0`/`1.0`, origem `register`/`google`/`apple`.

## No app

- **`LegalDocument`** (`core`): `type`, `version`, `title`, `body`, `effectiveAt`, `changesSummary?`.
- **`LegalVersions`**: `termsVersion`, `privacyVersion`, `creditsVersion`.
- `User.termsAccepted` (bool, tolerante a ausência: ausente = `true` para não travar servidores
  antigos).

---

## Parte B (021-B, onda 6) — migração `018_account_deletion.sql`

| Mudança | Motivo |
|---|---|
| `orders.user_id` → `NULL` permitido, `ON DELETE SET NULL` | pedido e nota ficam, sem o dono ("Cliente removido") |
| `product_reviews.user_id` e `order_ratings.user_id` → `NULL` permitido, `ON DELETE SET NULL` | avaliações ficam como "Cliente" |
| `account_deletions (id TEXT PK, deleted_at TIMESTAMPTZ)` | registro mínimo, sem dados pessoais |
| `data_exports (user_id → users ON DELETE CASCADE, created_at)` | limite de 1 exportação por hora |

O restante já tem `ON DELETE CASCADE` desde as migrações anteriores (endereço, cartões, favoritos,
notificações, sessões, lembretes, cupons, carrinho, foto, aceites).
