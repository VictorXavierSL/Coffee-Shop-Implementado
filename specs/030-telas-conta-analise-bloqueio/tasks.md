# Tasks: 030 — Perfil em análise e bloqueado (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/account-state-1.6.0.md](contracts/account-state-1.6.0.md). Depende da 024 e da 026.

- [X] T001 Fatia 030 no `openapi.yaml`; bateria "conta em análise e bloqueada 1.6.0" (regras 1–6)
- [X] T002 Migração `025_account_review.sql` e seed (`cliente_analise`, `cliente_bloqueado`)
- [X] T003 Servidor: situação conferida em toda chamada e no login (após as credenciais); ações de análise do ADM com auditoria
- [X] T004 Core: códigos novos, modelos e simulador com as mesmas regras
- [X] T005 [P] DS: animações `account_review` e `account_blocked` (uma vez, quadro final, marcos); teste e Sample App; `docs/ASSETS.md`
- [X] T006 [US1–US2] App: duas linhas no `ErrorCatalog`, tela inteira com "Tentar de novo" e "Voltar ao login"; sessão e conta lembrada esquecidas
- [ ] T007 [US3] ADM: "Colocar em análise" e "Encerrar análise" na ficha da 026; filtro "Em análise"
  - Adiada para o bloco B, com a 026 (decisão do dono, 2026-12-04): os botões ficam na ficha do usuário da 026.
- [X] T008 [P] Testes das ViewModels e de widget
- [X] T009 Docs (API, ASSETS, INTER_TELAS, README com as duas contas) e suítes verdes
