# Data Model — 030 (migração `025_account_review.sql`)

| Mudança | Detalhe |
|---|---|
| `users.review_note` | `TEXT NULL CHECK (review_note IS NULL OR char_length(review_note) <= 500)`; só para o ADM |
| `users.status` | criado na 026 (`active`, `suspended`, `under_review`) |
| seed | `u_cliente_analise` (`cliente_analise`, em análise) e `u_cliente_bloqueado` (`cliente_bloqueado`, suspenso, motivo "Uso indevido de cupons"), senha `123456`, aceite dos termos |
