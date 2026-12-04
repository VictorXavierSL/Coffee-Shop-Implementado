# Tasks: 026 — Painel de ADM, pessoas (onda 7, contrato 1.6.0)

**Input**: [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/adm-people-1.6.0.md](contracts/adm-people-1.6.0.md). Depende da 024.

- [ ] T001 Fatia 026 no `openapi.yaml`; bateria "adm pessoas 1.6.0" (regras 1–9)
- [ ] T002 Migração `021_admin_people.sql`
- [ ] T003 [P] `user_admin_routes.dart` (lista, ficha, recuperação, desbloquear, suspender, reativar, papéis, análise da 030) com auditoria
- [ ] T004 [P] `courier_admin_routes.dart` (lista e ficha com contadores)
- [ ] T005 [P] `rating_admin_routes.dart` e catálogo (média só com visíveis, destaque no topo)
- [ ] T006 Login: `account_suspended` depois das credenciais certas (login, external, remembered, resume); `last_login_at`
- [ ] T007 Core: modelos, `AdminPeopleRepository`, simulador com as mesmas regras
- [ ] T008 [P] DS: `UserRowTile`, `StatusBadge`, `RatingModerationTile`; teste e Sample App
- [ ] T009 [US1–US4] Cenas `admin_users` e `admin_user_detail` (suporte, suspensão com motivo, papéis; senha a cada ação)
- [ ] T010 [US6] Cenas `admin_couriers` e `admin_courier_detail`
- [ ] T011 [US5] Cena `admin_ratings` (filtros, bloquear com motivo, desbloquear, excluir, destacar; lembrete da política)
- [ ] T012 App do cliente: "Em destaque" no topo da lista de avaliações; "Oculta pela moderação" na própria avaliação
- [ ] T013 [P] Testes das ViewModels
- [ ] T014 Docs (API, API_CHANGELOG, DESIGN_SYSTEM, README) e suítes verdes
