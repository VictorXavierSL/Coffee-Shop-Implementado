# Data Model — 026 (migração `021_admin_people.sql`)

| Mudança | Detalhe |
|---|---|
| `users.status` | `TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended','under_review'))` |
| `users.status_reason`, `status_by`, `status_at` | motivo (≤ 250), ADM e data da última mudança |
| `users.last_login_at` | gravado no login |
| `product_reviews.featured`, `block_reason`, `moderated_by`, `moderated_at` | índice único parcial `(product_id) WHERE featured` |
| seed | (a conta `entregador` entra com a 028) |
