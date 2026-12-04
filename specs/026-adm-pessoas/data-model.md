# Data Model — 026 (migração `021_admin_people.sql`)

> **Nota (2026-12-04, decisão do dono):** a 030 foi feita no bloco A, antes da 026. As colunas
> `users.status`, `status_reason`, `status_by`, `status_at` (e `review_note`) já existem pela
> migração `025_account_review.sql`; a `021_admin_people.sql` não deve recriá-las. Os botões
> "Colocar em análise" e "Encerrar análise" da 030 (T007) entram aqui, na ficha do usuário.

| Mudança | Detalhe |
|---|---|
| `users.status` | `TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended','under_review'))` |
| `users.status_reason`, `status_by`, `status_at` | motivo (≤ 250), ADM e data da última mudança |
| `users.last_login_at` | gravado no login |
| `product_reviews.featured`, `block_reason`, `moderated_by`, `moderated_at` | índice único parcial `(product_id) WHERE featured` |
| seed | (a conta `entregador` entra com a 028) |
