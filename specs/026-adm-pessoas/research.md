# Research — 026 (Painel de ADM, pessoas)

- **R1 — Situação da conta.** `users.status` (`active`, `suspended`, `under_review`) + motivo, ADM e
  data. "Bloqueada por tentativas" continua derivada do limitador da 005 (não é coluna).
- **R2 — Suspender.** Transação: confere pedido em andamento (mesma regra da 021-B) e papel ≠ ADM;
  grava status e motivo; apaga `sessions` e `remembered_devices` da conta; auditoria.
- **R3 — Login de conta suspensa.** Depois da senha certa: `403 account_suspended` com
  `details.reason`; senha errada continua `401 invalid_credentials` (não revela a suspensão).
  `external`, `remembered` e `resume` seguem a mesma regra.
- **R4 — Papéis.** `PUT /admin/users/{id}/role` `{ role }` com senha; recusa o último ADM ativo
  (`409 last_admin`), entregador com entregas em andamento (`409 courier_busy`) e conta com pedido
  em andamento ao virar ADM ou entregador. Sem senha → dispara o código da 005 (024 FR-002b).
- **R5 — Busca.** `ILIKE @q ESCAPE '\'` com `%`, `_`, `\` escapados; ordenação por nome e id;
  cursor da 010.
- **R6 — Moderação.** `product_reviews.status` já tem `visible | hidden` (019; `hidden` = bloqueada,
  "Oculta pela moderação"); ganha `featured`, `block_reason`, `moderated_by`, `moderated_at`. Média e total do
  produto contam só `visible` (já é assim). Índice único parcial `(product_id) WHERE featured` garante 1 por
  café; bloquear ou excluir tira o destaque. Edição do autor numa bloqueada mantém `hidden`.
- **R7 — Ficha mínima.** Último acesso = `max(sessions.created_at)` ou coluna `last_login_at`
  gravada no login (mais simples; escolhida).
