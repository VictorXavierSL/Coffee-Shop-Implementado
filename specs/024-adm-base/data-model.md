# Data Model — 024 (migração `019_admin_base.sql`)

| Tabela / mudança | Campos | Regras |
|---|---|---|
| `audit_log` (nova) | `id TEXT PK`, `admin_id TEXT NULL → users ON DELETE SET NULL`, `admin_username TEXT`, `action TEXT`, `target_type TEXT`, `target_id TEXT`, `before JSONB NULL`, `after JSONB NULL`, `created_at TIMESTAMPTZ` | trigger impede `UPDATE`/`DELETE`; índice `(created_at DESC, id DESC)` |
| `access_denials` (nova) | `id`, `user_id NULL`, `role`, `method`, `path`, `created_at` | só acréscimo |
| `orders` | índice `orders_created_idx (created_at)` | índices do dia |
| seed | conta `u_admin` (`admin`, `admin@coffee.dev`, papel `adm`, senha demo, aceite 1.0/2.0, sem endereço exigido) e 3 pedidos do dia de outras contas | FR-009 |

Tipos de ação do registro (enum, crescem com 025/026/028/030): `product.*`, `promotion.*`,
`coupon.*`, `fee.update`, `review.decide`, `user.role`, `user.suspend`, `user.reactivate`,
`user.analysis`, `rating.edit`, `courier.assign`.

A conta ADM não precisa de endereço: `PostLoginRouter` pula o passo de endereço para ADM.
