# Research — 030 (perfil em análise e bloqueado)

- **R1 — Onde conferir.** No `requireAuth` (toda chamada): uma consulta pega `role` e `status` do
  usuário (a mesma da 024). `suspended` → apaga as sessões e responde `403 account_suspended`;
  `under_review` → `403 account_under_review`. O app trata os dois em qualquer tela (como o `401`).
- **R2 — Login.** Só depois de conferir a senha (ou o provedor): assim credenciais erradas seguem o
  `401` genérico (FR-004). Bloqueado vence análise.
- **R3 — Nota interna × motivo.** Colunas separadas: `status_reason` (≤ 250, vai ao cliente) e
  `review_note` (≤ 500, só no ADM). Evita que a nota vaze no `details`.
- **R4 — Animações.** Uma vez e paradas no quadro final: `account_review` (0 ms café entra; 400 ms
  chave encosta; 400–1600 ms duas voltas; 1800 ms chave para dentro da xícara) e `account_blocked`
  (0 ms café; 300 ms rosto triste; 500–1300 ms grades descem; 1400 ms batida final). "Tentar de
  novo" sem sucesso repete só a volta da chave. Marcos em `docs/ASSETS.md` para a 012.
- **R5 — Bloqueio por tentativas (005)** continua com a mensagem da 005, sem estas telas.
